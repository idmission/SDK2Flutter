package com.idmission.newsdkflutter.flutter_plugin_identity_sdk;

import android.content.Context;
import android.os.Parcel;
import android.util.Log;

import com.idmission.sdk2.client.model.AdditionalCustomerFlagData;
import com.idmission.sdk2.client.model.SDKCustomizationOptions;
import com.idmission.sdk2.identityproofing.IdentityProofingSDK;

import org.json.JSONArray;
import org.json.JSONObject;

import java.lang.reflect.Constructor;
import java.lang.reflect.Method;
import java.lang.reflect.ParameterizedType;
import java.lang.reflect.Type;
import java.util.ArrayList;
import java.util.HashMap;
import java.util.Iterator;
import java.util.List;
import java.util.Locale;
import java.util.Map;

/**
 * Turns the per-request options sent from Dart into the SDK's
 * {@link AdditionalCustomerFlagData} and {@link SDKCustomizationOptions}.
 *
 * Each key is applied by calling the SDK setter of the same name
 * (case-insensitive), so every flag and customization property the SDK
 * exposes is supported without listing them here. Nested option objects are
 * filled the same way. Keys the SDK does not have are logged and skipped.
 */
final class IdmOptionsMapper {
    private static final String TAG = "IdmOptionsMapper";
    /** Settings skipped or not set in the last build calls; read by tests. */
    static final List<String> problems = new ArrayList<>();

    private static final String[] RESOURCE_TYPES = {"drawable", "mipmap", "font", "color", "raw", "dimen"};

    private IdmOptionsMapper() {
    }

    /** Request flags from their JSON form, or null when none were sent. */
    static AdditionalCustomerFlagData buildFlags(Context context, String json) {
        JSONObject values = parse(json);
        if (values == null) return null;
        AdditionalCustomerFlagData flags = new AdditionalCustomerFlagData();
        apply(context, flags, values, "additionalFlags");
        return flags;
    }

    /**
     * SDK customization for one call, or null when none was sent. It starts from
     * a copy of the options set at initialization, so only the keys sent change
     * and the SDK's own settings are never modified.
     */
    static SDKCustomizationOptions buildCustomization(Context context, String json) {
        JSONObject values = parse(json);
        if (values == null) return null;
        SDKCustomizationOptions initialized = null;
        try {
            initialized = IdentityProofingSDK.getSDKCustomizationOptions();
        } catch (Exception e) {
            // Not initialized yet: the service call reports that itself.
        }
        SDKCustomizationOptions options = copyOf(initialized);
        apply(context, options, values, "sdkCustomization");
        return options;
    }

    private static JSONObject parse(String json) {
        if (json == null || json.isEmpty()) return null;
        try {
            JSONObject values = new JSONObject(json);
            return values.length() == 0 ? null : values;
        } catch (Exception e) {
            Log.w(TAG, "Ignoring unreadable options: " + e.getMessage());
            return null;
        }
    }

    private static SDKCustomizationOptions copyOf(SDKCustomizationOptions source) {
        if (source == null) return new SDKCustomizationOptions();
        Parcel parcel = Parcel.obtain();
        if (parcel == null) return new SDKCustomizationOptions(); // JVM unit tests
        try {
            parcel.writeParcelable(source, 0);
            parcel.setDataPosition(0);
            SDKCustomizationOptions copy =
                    parcel.readParcelable(SDKCustomizationOptions.class.getClassLoader());
            return copy != null ? copy : new SDKCustomizationOptions();
        } catch (Exception e) {
            Log.w(TAG, "Could not copy the initialization options; starting from defaults: " + e.getMessage());
            return new SDKCustomizationOptions();
        } finally {
            parcel.recycle();
        }
    }

    /** Calls target's setter for each key in values. */
    private static void apply(Context context, Object target, JSONObject values, String path) {
        Map<String, Method> setters = new HashMap<>();
        Map<String, Method> getters = new HashMap<>();
        for (Method m : target.getClass().getMethods()) {
            String name = m.getName().toLowerCase(Locale.ROOT);
            if (name.startsWith("set") && m.getParameterTypes().length == 1) {
                setters.put(name.substring(3), m);
            } else if (name.startsWith("get") && m.getParameterTypes().length == 0) {
                getters.put(name.substring(3), m);
            }
        }
        Iterator<String> keys = values.keys();
        while (keys.hasNext()) {
            String key = keys.next();
            String keyPath = path + "." + key;
            Method setter = setters.get(key.toLowerCase(Locale.ROOT));
            if (setter == null) {
                Log.w(TAG, "Not supported by this SDK version, skipped: " + keyPath);
                problems.add("unknown " + keyPath);
                continue;
            }
            try {
                Object current = null;
                Method getter = getters.get(key.toLowerCase(Locale.ROOT));
                if (getter != null) current = getter.invoke(target);
                Object value = convert(context, values.get(key), setter.getParameterTypes()[0],
                        setter.getGenericParameterTypes()[0], current, keyPath);
                setter.invoke(target, value);
            } catch (Exception e) {
                Log.w(TAG, "Could not set " + keyPath + ": " + e);
                problems.add("could not set " + keyPath + ": " + e);
            }
        }
    }

    @SuppressWarnings({"unchecked", "rawtypes"})
    private static Object convert(Context context, Object value, Class<?> type, Type genericType,
                                  Object current, String path) throws Exception {
        if (value == JSONObject.NULL) return null;
        if (type == String.class) return String.valueOf(value);
        if (type == boolean.class || type == Boolean.class) return toBoolean(value);
        if (type == int.class || type == Integer.class) return toInt(context, value);
        if (type == long.class || type == Long.class) return ((Number) value).longValue();
        if (type == float.class || type == Float.class) return ((Number) value).floatValue();
        if (type == double.class || type == Double.class) return ((Number) value).doubleValue();
        if (type.isEnum()) return toEnum((Class<? extends Enum>) type, value);
        if (List.class.isAssignableFrom(type) && value instanceof JSONArray) {
            return toList(context, (JSONArray) value, genericType);
        }
        if (value instanceof JSONObject) {
            Object nested = current;
            if (nested == null) {
                Constructor<?> constructor = type.getConstructor();
                nested = constructor.newInstance();
            }
            apply(context, nested, (JSONObject) value, path);
            return nested;
        }
        throw new IllegalArgumentException("unsupported value " + value + " for " + type.getSimpleName());
    }

    private static Boolean toBoolean(Object value) {
        if (value instanceof Boolean) return (Boolean) value;
        String s = String.valueOf(value).trim();
        return s.equalsIgnoreCase("Y") || s.equalsIgnoreCase("yes") || s.equalsIgnoreCase("true");
    }

    /** A number, or the name of a resource in the app (images, fonts, backgrounds). */
    private static Integer toInt(Context context, Object value) {
        if (value instanceof Number) return ((Number) value).intValue();
        String name = String.valueOf(value).trim();
        try {
            return Integer.parseInt(name);
        } catch (NumberFormatException ignored) {
        }
        for (String resourceType : RESOURCE_TYPES) {
            int id = context.getResources().getIdentifier(name, resourceType, context.getPackageName());
            if (id != 0) return id;
        }
        throw new IllegalArgumentException("no Android resource named '" + name + "'");
    }

    @SuppressWarnings({"unchecked", "rawtypes"})
    private static Object toEnum(Class<? extends Enum> type, Object value) {
        String s = value instanceof Boolean ? ((Boolean) value ? "Y" : "N") : String.valueOf(value).trim();
        for (Enum constant : type.getEnumConstants()) {
            if (constant.name().equalsIgnoreCase(s)) return constant;
        }
        // Allow "yes"/"no"/"forced" for Y/N/F flags.
        if (!s.isEmpty()) {
            String initial = s.substring(0, 1);
            for (Enum constant : type.getEnumConstants()) {
                if (constant.name().equalsIgnoreCase(initial)) return constant;
            }
        }
        throw new IllegalArgumentException("'" + s + "' is not one of " + java.util.Arrays.toString(type.getEnumConstants()));
    }

    private static List<Object> toList(Context context, JSONArray array, Type genericType) throws Exception {
        Class<?> itemType = Object.class;
        if (genericType instanceof ParameterizedType) {
            Type arg = ((ParameterizedType) genericType).getActualTypeArguments()[0];
            if (arg instanceof Class) itemType = (Class<?>) arg;
        }
        List<Object> list = new ArrayList<>();
        for (int i = 0; i < array.length(); i++) {
            Object item = array.get(i);
            list.add(itemType == Object.class ? item : convert(context, item, itemType, itemType, null, "item"));
        }
        return list;
    }

    /** Options from a method-call argument map, as a JSON string for an Intent extra. */
    static String toJson(Object options) {
        if (!(options instanceof Map)) return null;
        return new JSONObject((Map<?, ?>) options).toString();
    }
}
