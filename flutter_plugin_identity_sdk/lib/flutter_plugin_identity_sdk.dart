
import 'flutter_plugin_identity_sdk_platform_interface.dart';
import 'idm_options.dart';

export 'idm_options.dart';
export 'idm_sdk_settings.dart';

class FlutterPluginIdentitySdk {
  /// Returns the host OS version. This comes from the Flutter plugin template
  /// and is not part of the IDmission API.
  @Deprecated('Not part of the IDmission API; will be removed in a future release.')
  Future<String?> getPlatformVersion() {
    return FlutterPluginIdentitySdkPlatform.instance.getPlatformVersion();
  }

  /// Initializes the SDK. Call once before any service.
  ///
  /// [debug] is `'y'` to enable verbose SDK logging and debug overlays, or
  /// `'n'` to disable it; use `'n'` in production. The positional parameters
  /// are the same as in earlier releases, so existing calls keep working.
  ///
  /// Optional named parameters (defaults in brackets):
  /// - [language] SDK user-interface language, `'en'` or `'es'` (Android also
  ///   `'my'` and `'ar'`) ['en']
  /// - [enableGPS] capture the GPS location with submissions [true]
  /// - [geolocationRequired] block the flow if location access is denied [false]
  /// - [isUpdateModelsData] download the latest SDK models after credential
  ///   verification [true]
  /// - [enableScreenRecording] allow screen recording / screenshots during
  ///   capture [false]
  static Future<String?> idm_sdk_init(
      String apiBaseUrl, String debug, String accessToken,
      {String language = 'en',
      bool enableGPS = true,
      bool geolocationRequired = false,
      bool isUpdateModelsData = true,
      bool enableScreenRecording = false}) async {
      return FlutterPluginIdentitySdkPlatform.instance.idm_sdk_init(apiBaseUrl, accessToken,
          language: language,
          enableGPS: enableGPS,
          geolocationRequired: geolocationRequired,
          isUpdateModelsData: isUpdateModelsData,
          enableScreenRecording: enableScreenRecording,
          // Same check as the earlier releases: any value containing 'y'.
          enableDebugMode: debug.contains('y'));
  }

  // Every service accepts two optional named parameters:
  // - additionalFlags: request flags such as deduplication, manual review or
  //   client trace ID (see IdmAdditionalFlags).
  // - sdkCustomization: SDK settings and capture-screen customization for this
  //   call (see IdmSdkCustomization).
  // Leave them out to keep the SDK and account defaults.

  /// Service 20 - ID Validation.
  static Future<String?> idm_sdk_serviceID20(String captureBack, int clientTraceId,
      {IdmAdditionalFlags? additionalFlags, IdmSdkCustomization? sdkCustomization}) async {
    return FlutterPluginIdentitySdkPlatform.instance.idm_sdk_serviceID20(captureBack, clientTraceId,
        additionalFlags: additionalFlags, sdkCustomization: sdkCustomization);
  }

  /// Service 10 - ID Validation + Face Match.
  static Future<String?> idm_sdk_serviceID10(String captureBack, int clientTraceId,
      {IdmAdditionalFlags? additionalFlags, IdmSdkCustomization? sdkCustomization}) async {
    return FlutterPluginIdentitySdkPlatform.instance.idm_sdk_serviceID10(captureBack, clientTraceId,
        additionalFlags: additionalFlags, sdkCustomization: sdkCustomization);
  }

  /// Service 50 - ID Validation + Customer Enroll.
  static Future<String?> idm_sdk_serviceID50(int uniqueCustomerNumber,
      {IdmAdditionalFlags? additionalFlags, IdmSdkCustomization? sdkCustomization}) async {
    return FlutterPluginIdentitySdkPlatform.instance.idm_sdk_serviceID50(uniqueCustomerNumber,
        additionalFlags: additionalFlags, sdkCustomization: sdkCustomization);
  }

  /// Service 175 - Customer Enroll Biometrics.
  static Future<String?> idm_sdk_serviceID175(int uniqueCustomerNumber,
      {IdmAdditionalFlags? additionalFlags, IdmSdkCustomization? sdkCustomization}) async {
    return FlutterPluginIdentitySdkPlatform.instance.idm_sdk_serviceID175(uniqueCustomerNumber,
        additionalFlags: additionalFlags, sdkCustomization: sdkCustomization);
  }

  /// Service 105 - Customer Verification.
  static Future<String?> idm_sdk_serviceID105(int uniqueCustomerNumber,
      {IdmAdditionalFlags? additionalFlags, IdmSdkCustomization? sdkCustomization}) async {
    return FlutterPluginIdentitySdkPlatform.instance.idm_sdk_serviceID105(uniqueCustomerNumber,
        additionalFlags: additionalFlags, sdkCustomization: sdkCustomization);
  }

  /// Service 185 - Identify Customer.
  static Future<String?> idm_sdk_serviceID185(
      {IdmAdditionalFlags? additionalFlags, IdmSdkCustomization? sdkCustomization}) async {
    return FlutterPluginIdentitySdkPlatform.instance.idm_sdk_serviceID185(
        additionalFlags: additionalFlags, sdkCustomization: sdkCustomization);
  }

  /// Service 660 - Live Face Check.
  static Future<String?> idm_sdk_serviceID660(
      {IdmAdditionalFlags? additionalFlags, IdmSdkCustomization? sdkCustomization}) async {
    return FlutterPluginIdentitySdkPlatform.instance.idm_sdk_serviceID660(
        additionalFlags: additionalFlags, sdkCustomization: sdkCustomization);
  }

  static Future<String?> submit_result() async {
    return FlutterPluginIdentitySdkPlatform.instance.submit_result();
  }


  /// Returns `{version: String, models: [{name, value}, ...]}`. The `models`
  /// list is empty until the SDK has been initialized.
  static Future<Map<String, dynamic>> getSDKInfo() {
    return FlutterPluginIdentitySdkPlatform.instance.getSDKInfo();
  }

}
