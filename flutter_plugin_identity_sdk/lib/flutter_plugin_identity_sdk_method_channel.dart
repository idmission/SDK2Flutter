import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'flutter_plugin_identity_sdk_platform_interface.dart';
import 'idm_options.dart';

/// An implementation of [FlutterPluginIdentitySdkPlatform] that uses method channels.
class MethodChannelFlutterPluginIdentitySdk extends FlutterPluginIdentitySdkPlatform {
  /// The method channel used to interact with the native platform.
  @visibleForTesting
  final methodChannel = const MethodChannel('flutter_plugin_identity_sdk');

  @override
  Future<String?> getPlatformVersion() async {
    final version = await methodChannel.invokeMethod<String>('getPlatformVersion');
    return version;
  }

  @override
  Future<String?> idm_sdk_init(String apiBaseUrl, String accessToken,
      {String language = 'en',
      bool enableGPS = true,
      bool geolocationRequired = false,
      bool isUpdateModelsData = true,
      bool enableScreenRecording = false,
      bool enableDebugMode = false}) async {
    final String? resultData = await methodChannel.invokeMethod('idm_sdk_init', {
      "apiBaseUrl": apiBaseUrl,
      "accessToken": accessToken,
      "language": language,
      "enableGPS": enableGPS,
      "geolocationRequired": geolocationRequired,
      "isUpdateModelsData": isUpdateModelsData,
      "enableScreenRecording": enableScreenRecording,
      "enableDebugMode": enableDebugMode,
    });
    return resultData;
  }

  @override
  Future<String?> idm_sdk_serviceID20(String captureBack, int clientTraceId, 
      {IdmAdditionalFlags? additionalFlags, IdmSdkCustomization? sdkCustomization}) {
    return methodChannel.invokeMethod<String>('idm_sdk_serviceID20',
        _withOptions({"captureBack": captureBack, "clientTraceId": clientTraceId}, additionalFlags, sdkCustomization));
  }

  @override
  Future<String?> idm_sdk_serviceID10(String captureBack, int clientTraceId, 
      {IdmAdditionalFlags? additionalFlags, IdmSdkCustomization? sdkCustomization}) {
    return methodChannel.invokeMethod<String>('idm_sdk_serviceID10',
        _withOptions({"captureBack": captureBack, "clientTraceId": clientTraceId}, additionalFlags, sdkCustomization));
  }

  @override
  Future<String?> idm_sdk_serviceID50(int uniqueCustomerNumber, 
      {IdmAdditionalFlags? additionalFlags, IdmSdkCustomization? sdkCustomization}) {
    return methodChannel.invokeMethod<String>('idm_sdk_serviceID50',
        _withOptions({"uniqueCustomerNumber": uniqueCustomerNumber}, additionalFlags, sdkCustomization));
  }

  @override
  Future<String?> idm_sdk_serviceID175(int uniqueCustomerNumber, 
      {IdmAdditionalFlags? additionalFlags, IdmSdkCustomization? sdkCustomization}) {
    return methodChannel.invokeMethod<String>('idm_sdk_serviceID175',
        _withOptions({"uniqueCustomerNumber": uniqueCustomerNumber}, additionalFlags, sdkCustomization));
  }

  @override
  Future<String?> idm_sdk_serviceID105(int uniqueCustomerNumber, 
      {IdmAdditionalFlags? additionalFlags, IdmSdkCustomization? sdkCustomization}) {
    return methodChannel.invokeMethod<String>('idm_sdk_serviceID105',
        _withOptions({"uniqueCustomerNumber": uniqueCustomerNumber}, additionalFlags, sdkCustomization));
  }

  @override
  Future<String?> idm_sdk_serviceID185(
      {IdmAdditionalFlags? additionalFlags, IdmSdkCustomization? sdkCustomization}) {
    return methodChannel.invokeMethod<String>('idm_sdk_serviceID185',
        _withOptions(null, additionalFlags, sdkCustomization));
  }

  @override
  Future<String?> idm_sdk_serviceID660(
      {IdmAdditionalFlags? additionalFlags, IdmSdkCustomization? sdkCustomization}) {
    return methodChannel.invokeMethod<String>('idm_sdk_serviceID660',
        _withOptions(null, additionalFlags, sdkCustomization));
  }

  /// Adds the per-request options to a service's arguments. With no options
  /// the arguments are unchanged (null for services that take none).
  static Map<String, Object?>? _withOptions(Map<String, Object?>? base,
      IdmAdditionalFlags? flags, IdmSdkCustomization? customization) {
    final flagMap = flags?.toMap();
    final customizationMap = customization?.toMap();
    final hasFlags = flagMap != null && flagMap.isNotEmpty;
    final hasCustomization = customizationMap != null && customizationMap.isNotEmpty;
    if (!hasFlags && !hasCustomization) return base;
    return {
      ...?base,
      if (hasFlags) 'additionalFlags': flagMap,
      if (hasCustomization) 'sdkCustomization': customizationMap,
    };
  }

  @override
  Future<String?> submit_result() async {
    final String? resultData = await methodChannel.invokeMethod('submit_result');
    return resultData;
  } 


  @override
  Future<Map<String, dynamic>> getSDKInfo() async {
    final Map<dynamic, dynamic>? info = await methodChannel.invokeMapMethod<dynamic, dynamic>('getSDKInfo');
    return Map<String, dynamic>.from(info ?? const {});
  }

}
