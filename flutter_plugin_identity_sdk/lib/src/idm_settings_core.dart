/// Shared pieces of [IdmSdkSettings]: the font type, the description of each
/// setting, and the conversion of the settings to the Android and iOS SDKs'
/// own names.
library;

/// The kind of value a setting holds.
enum IdmSettingType {
  /// true or false.
  boolean,

  /// A whole number.
  integer,

  /// A number with decimals.
  decimal,

  /// Free text.
  text,

  /// A colour: `#RRGGBB` or `#AARRGGBB`.
  color,

  /// An image name: an Android drawable name, an iOS asset name or a Flutter
  /// asset path (iOS only).
  image,

  /// Several image names.
  imageList,

  /// An [IdmFont].
  font,

  /// One of a fixed set of values, see [IdmSettingField.choices].
  choice,
}

/// A font: [name] is an Android font resource name and an iOS font name,
/// [size] the point size. Either can be left out.
class IdmFont {
  const IdmFont({this.name, this.size});

  final String? name;
  final double? size;

  bool get isEmpty => (name == null || name!.isEmpty) && size == null;

  Map<String, Object> toJson() => {
    if (name != null && name!.isNotEmpty) 'name': name!,
    if (size != null) 'size': size!,
  };

  static IdmFont? fromJson(Object? json) {
    if (json is! Map) return null;
    final size = json['size'];
    return IdmFont(
      name: json['name'] as String?,
      size: size is num ? size.toDouble() : null,
    );
  }
}

/// Describes one setting of [IdmSdkSettings]: where it is in the settings
/// JSON and which Android and iOS SDK setting it becomes.
class IdmSettingField {
  const IdmSettingField({
    required this.path,
    required this.type,
    this.android,
    this.androidSize,
    this.ios = const [],
    this.choices = const [],
    this.androidChoices = const {},
    this.iosChoices = const {},
    this.iosScale,
  });

  /// Path in [IdmSdkSettings.toJson], e.g. `['idCapture', 'colorOptions',
  /// 'captureScreenBgColor']`.
  final List<String> path;

  final IdmSettingType type;

  /// Path in the Android `SDKCustomizationOptions`; null when Android has no
  /// such setting. For a font, the font resource setting.
  final List<String>? android;

  /// For a font: the Android font size setting.
  final List<String>? androidSize;

  /// Paths in the iOS capture settings; empty when iOS has no such setting.
  final List<List<String>> ios;

  /// For [IdmSettingType.choice]: the allowed values.
  final List<String> choices;

  /// For [IdmSettingType.choice]: each value as the Android SDK names it.
  final Map<String, String> androidChoices;

  /// For [IdmSettingType.choice]: each value as the iOS SDK names it. A value
  /// missing here is not available on iOS.
  final Map<String, String> iosChoices;

  /// Multiplies a number before it goes to iOS (unit conversion).
  final double? iosScale;

  bool get onAndroid => android != null || androidSize != null;
  bool get onIos => ios.isNotEmpty;

  /// The setting's key, the last part of [path].
  String get key => path.last;

  /// A readable name made from [key], e.g. "Capture screen bg color".
  String get label {
    final words = key
        .replaceAllMapped(
          RegExp(r'([a-z0-9])([A-Z])|([A-Z])([A-Z][a-z])'),
          (m) => m[1] != null ? '${m[1]} ${m[2]}' : '${m[3]} ${m[4]}',
        )
        .replaceAllMapped(RegExp(r'([a-zA-Z])(\d)'), (m) => '${m[1]} ${m[2]}');
    return words[0].toUpperCase() + words.substring(1).toLowerCase();
  }
}

/// Reads the value at [path] in [json].
Object? idmReadPath(Map<String, Object?> json, List<String> path) {
  Object? cur = json;
  for (final p in path) {
    if (cur is! Map) return null;
    cur = cur[p];
  }
  return cur;
}

void _write(Map<String, Object> out, List<String> path, Object value) {
  var cur = out;
  for (final p in path.take(path.length - 1)) {
    cur = (cur[p] ??= <String, Object>{}) as Map<String, Object>;
  }
  cur[path.last] = value;
}

/// Converts settings JSON (as [IdmSdkSettings.toJson] makes it) to the
/// Android SDK's `SDKCustomizationOptions` map, using [fields].
Map<String, Object> idmToAndroid(
  Map<String, Object?> json,
  List<IdmSettingField> fields,
) {
  final out = <String, Object>{};
  for (final f in fields) {
    if (!f.onAndroid) continue;
    final v = idmReadPath(json, f.path);
    if (v == null) continue;
    switch (f.type) {
      case IdmSettingType.font:
        final font = IdmFont.fromJson(v);
        if (font == null) continue;
        if (f.android != null && font.name != null && font.name!.isNotEmpty) {
          _write(out, f.android!, font.name!);
        }
        if (f.androidSize != null && font.size != null) {
          _write(out, f.androidSize!, font.size!.round());
        }
      case IdmSettingType.choice:
        final c = f.androidChoices[v];
        if (c != null) _write(out, f.android!, c);
      default:
        _write(out, f.android!, v);
    }
  }
  return out;
}

/// Converts settings JSON to the iOS capture-settings map, using [fields].
Map<String, Object> idmToIos(
  Map<String, Object?> json,
  List<IdmSettingField> fields,
) {
  final out = <String, Object>{};
  for (final f in fields) {
    if (!f.onIos) continue;
    var v = idmReadPath(json, f.path);
    if (v == null) continue;
    switch (f.type) {
      case IdmSettingType.font:
        final font = IdmFont.fromJson(v);
        if (font == null || font.isEmpty) continue;
        v = font.toJson();
      case IdmSettingType.choice:
        v = f.iosChoices[v];
        if (v == null) continue;
      default:
        if (f.iosScale != null && v is num) v = v * f.iosScale!;
    }
    for (final p in f.ios) {
      _write(out, p, v);
    }
  }
  return out;
}

/// Drops null values, empty strings, empty lists and empty maps.
Map<String, Object> idmCompact(Map<String, Object?> m) => {
  for (final e in m.entries)
    if (e.value != null &&
        !(e.value is String && (e.value as String).isEmpty) &&
        !(e.value is List && (e.value as List).isEmpty) &&
        !(e.value is Map && (e.value as Map).isEmpty))
      e.key: e.value!,
};

/// Deep-merges [b] into [a]; values in [b] win.
Map<String, Object> idmMerge(Map<String, Object> a, Map<String, Object>? b) {
  if (b == null) return a;
  final out = Map<String, Object>.from(a);
  b.forEach((k, v) {
    final cur = out[k];
    out[k] = cur is Map && v is Map
        ? idmMerge(Map<String, Object>.from(cur), Map<String, Object>.from(v))
        : v;
  });
  return out;
}
