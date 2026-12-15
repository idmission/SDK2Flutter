/// Per-request options for the identity services.
///
/// Pass an [IdmAdditionalFlags] and/or an [IdmSdkCustomization] to any
/// service method, for example:
///
/// ```dart
/// FlutterPluginIdentitySdk.idm_sdk_serviceID50(
///   uniqueCustomerNumber,
///   additionalFlags: const IdmAdditionalFlags(
///     deDuplicationRequired: true,
///     deduplicationSynchronous: true,
///     deDupDataRequiredInResponse: true,
///   ),
/// );
/// ```
///
/// Anything left null is not sent, so the SDK and account defaults apply.
library;

/// Value of the `manualReviewRequired` flag.
enum IdmManualReview {
  yes('Y'),
  no('N'),

  /// Always send the request to manual review.
  forced('F');

  const IdmManualReview(this.code);

  /// The value the IDmission API expects.
  final String code;
}

/// Request flags sent with a service call. They map to the SDK's
/// `AdditionalCustomerFlagData` on Android and to the request options
/// (`AdditionalCustomerWFlagCommonData` and related types) on iOS.
///
/// Each flag is applied on the platforms and services whose SDK request
/// supports it, and ignored elsewhere. Flags marked "Android only" or
/// "iOS only" exist in only one SDK. Yes/no flags are sent as `'Y'` / `'N'`.
class IdmAdditionalFlags {
  const IdmAdditionalFlags({
    this.manualReviewRequired,
    this.bypassAgeValidation,
    this.bypassNameMatching,
    this.deDuplicationRequired,
    this.deduplicationSynchronous,
    this.deDupDataRequiredInResponse,
    this.deDupManualReviewRequired,
    this.needImmediateResponse,
    this.verifyDataWithHost,
    this.idBackImageRequired,
    this.idImageResolutionCheck,
    this.stripSpecialCharacters,
    this.detectLiveness,
    this.advancedTamperDetection,
    this.detectLabel,
    this.detectClosedEyes,
    this.estimateAge,
    this.predictGender,
    this.realIdCheckRequired,
    this.postDataAPIRequired,
    this.postDataAPIURL,
    this.postDataOnReviewRequired,
    this.postDataOnReviewAPIURL,
    this.sendMetaDataInPost,
    this.sendInputImagesInPost,
    this.sendProcessedImagesInPost,
    this.sendInputImagesInResponse,
    this.sendProcessedImagesInResponse,
    this.sendSignatureFromIdInResponse,
    this.sendDocumentIdInResponse,
    this.clientTraceId,
    this.clientRequestID,
    this.uniqueRequestId,
    this.idToken,
    this.verificationApprovalCode,
    this.paymentGateway,
    this.gpsCoordinates,
    this.piiExclusion,
    this.metadata,
    this.ocrMetadata,
    this.agentCountry,
    this.posTransactionDateTime,
    this.subDocType,
    this.transactionType,
    this.channel,
    this.requestSource,
    this.customerDataMatchConfig,
    this.extra,
  });

  final IdmManualReview? manualReviewRequired;
  final bool? bypassAgeValidation;
  final bool? bypassNameMatching;

  /// Run deduplication against already enrolled customers.
  final bool? deDuplicationRequired;

  /// Run deduplication synchronously, so its result is in the same response.
  final bool? deduplicationSynchronous;

  /// Include `deDuplicationData` in the response.
  final bool? deDupDataRequiredInResponse;
  final bool? deDupManualReviewRequired;
  final bool? needImmediateResponse;
  final bool? verifyDataWithHost;
  final bool? idBackImageRequired;
  final bool? idImageResolutionCheck;
  final bool? stripSpecialCharacters;
  final bool? detectLiveness;
  final bool? advancedTamperDetection;
  final bool? detectLabel;
  final bool? detectClosedEyes;

  /// Service 660 on iOS; all services on Android.
  final bool? estimateAge;

  /// Service 660 on iOS; all services on Android.
  final bool? predictGender;

  /// Android only.
  final bool? realIdCheckRequired;
  final bool? postDataAPIRequired;

  /// iOS only.
  final String? postDataAPIURL;
  final bool? postDataOnReviewRequired;
  final String? postDataOnReviewAPIURL;

  /// iOS only.
  final bool? sendMetaDataInPost;
  final bool? sendInputImagesInPost;
  final bool? sendProcessedImagesInPost;
  final bool? sendInputImagesInResponse;
  final bool? sendProcessedImagesInResponse;
  final bool? sendSignatureFromIdInResponse;
  final bool? sendDocumentIdInResponse;
  final String? clientTraceId;

  /// iOS only.
  final String? clientRequestID;

  /// iOS only. The SDK generates one when not set.
  final String? uniqueRequestId;

  /// iOS only.
  final String? idToken;

  /// iOS only (services 105, 175, 185).
  final String? verificationApprovalCode;
  final String? paymentGateway;
  final String? gpsCoordinates;
  final String? piiExclusion;

  /// Android only. On iOS the SDK fills in capture metadata itself.
  final String? metadata;
  final String? ocrMetadata;

  /// iOS only.
  final String? agentCountry;

  /// iOS only.
  final String? posTransactionDateTime;

  /// iOS only.
  final String? subDocType;

  /// iOS only.
  final String? transactionType;

  /// iOS only.
  final String? channel;

  /// iOS only.
  final String? requestSource;

  /// Customer data matching settings, keyed by the SDK's property names, for
  /// example `{'nameMatch': 'Y', 'nameMatchAlgorithm': 'JW',
  /// 'nameMatchThreshold': '70'}`. Services 20, 10 and 50.
  final Map<String, String>? customerDataMatchConfig;

  /// Any other SDK flag, keyed by its SDK property name. Values are sent as
  /// given; use `'Y'` / `'N'` for yes/no flags. Use this for flags added to the
  /// SDK after this plugin version.
  final Map<String, Object>? extra;

  /// Reads flags back from [toMap]'s format (for example after saving them).
  /// Keys that are not flags of this class go to [extra].
  factory IdmAdditionalFlags.fromMap(Map<String, dynamic> map) {
    final extra = {
      for (final e in map.entries)
        if (!_known.contains(e.key) && e.value != null)
          e.key: e.value as Object,
    };
    return IdmAdditionalFlags(
      manualReviewRequired: IdmManualReview.values
          .where((v) => v.code == map['manualReviewRequired'])
          .firstOrNull,
      bypassAgeValidation: _bool(map['bypassAgeValidation']),
      bypassNameMatching: _bool(map['bypassNameMatching']),
      deDuplicationRequired: _bool(map['deDuplicationRequired']),
      deduplicationSynchronous: _bool(map['deduplicationSynchronous']),
      deDupDataRequiredInResponse: _bool(map['deDupDataRequiredInResponse']),
      deDupManualReviewRequired: _bool(map['deDupManualReviewRequired']),
      needImmediateResponse: _bool(map['needImmediateResponse']),
      verifyDataWithHost: _bool(map['verifyDataWithHost']),
      idBackImageRequired: _bool(map['idBackImageRequired']),
      idImageResolutionCheck: _bool(map['idImageResolutionCheck']),
      stripSpecialCharacters: _bool(map['stripSpecialCharacters']),
      detectLiveness: _bool(map['detectLiveness']),
      advancedTamperDetection: _bool(map['advancedTamperDetection']),
      detectLabel: _bool(map['detectLabel']),
      detectClosedEyes: _bool(map['detectClosedEyes']),
      estimateAge: _bool(map['estimateAge']),
      predictGender: _bool(map['predictGender']),
      realIdCheckRequired: _bool(map['realIdCheckRequired']),
      postDataAPIRequired: _bool(map['postDataAPIRequired']),
      postDataAPIURL: map['postDataAPIURL'] as String?,
      postDataOnReviewRequired: _bool(map['postDataOnReviewRequired']),
      postDataOnReviewAPIURL: map['postDataOnReviewAPIURL'] as String?,
      sendMetaDataInPost: _bool(map['sendMetaDataInPost']),
      sendInputImagesInPost: _bool(map['sendInputImagesInPost']),
      sendProcessedImagesInPost: _bool(map['sendProcessedImagesInPost']),
      sendInputImagesInResponse: _bool(map['sendInputImagesInResponse']),
      sendProcessedImagesInResponse: _bool(
        map['sendProcessedImagesInResponse'],
      ),
      sendSignatureFromIdInResponse: _bool(
        map['sendSignatureFromIdInResponse'],
      ),
      sendDocumentIdInResponse: _bool(map['sendDocumentIdInResponse']),
      clientTraceId: map['clientTraceId'] as String?,
      clientRequestID: map['clientRequestID'] as String?,
      uniqueRequestId: map['uniqueRequestId'] as String?,
      idToken: map['idToken'] as String?,
      verificationApprovalCode: map['verificationApprovalCode'] as String?,
      paymentGateway: map['paymentGateway'] as String?,
      gpsCoordinates: map['gpsCoordinates'] as String?,
      piiExclusion: map['piiExclusion'] as String?,
      metadata: map['metadata'] as String?,
      ocrMetadata: map['ocrMetadata'] as String?,
      agentCountry: map['agentCountry'] as String?,
      posTransactionDateTime: map['posTransactionDateTime'] as String?,
      subDocType: map['subDocType'] as String?,
      transactionType: map['transactionType'] as String?,
      channel: map['channel'] as String?,
      requestSource: map['requestSource'] as String?,
      customerDataMatchConfig: map['customerDataMatchConfig'] is Map
          ? Map<String, String>.from(map['customerDataMatchConfig'] as Map)
          : null,
      extra: extra.isEmpty ? null : extra,
    );
  }

  static const _known = {
    'manualReviewRequired',
    'bypassAgeValidation',
    'bypassNameMatching',
    'deDuplicationRequired',
    'deduplicationSynchronous',
    'deDupDataRequiredInResponse',
    'deDupManualReviewRequired',
    'needImmediateResponse',
    'verifyDataWithHost',
    'idBackImageRequired',
    'idImageResolutionCheck',
    'stripSpecialCharacters',
    'detectLiveness',
    'advancedTamperDetection',
    'detectLabel',
    'detectClosedEyes',
    'estimateAge',
    'predictGender',
    'realIdCheckRequired',
    'postDataAPIRequired',
    'postDataAPIURL',
    'postDataOnReviewRequired',
    'postDataOnReviewAPIURL',
    'sendMetaDataInPost',
    'sendInputImagesInPost',
    'sendProcessedImagesInPost',
    'sendInputImagesInResponse',
    'sendProcessedImagesInResponse',
    'sendSignatureFromIdInResponse',
    'sendDocumentIdInResponse',
    'clientTraceId',
    'clientRequestID',
    'uniqueRequestId',
    'idToken',
    'verificationApprovalCode',
    'paymentGateway',
    'gpsCoordinates',
    'piiExclusion',
    'metadata',
    'ocrMetadata',
    'agentCountry',
    'posTransactionDateTime',
    'subDocType',
    'transactionType',
    'channel',
    'requestSource',
    'customerDataMatchConfig',
  };

  static bool? _bool(Object? v) => v == null
      ? null
      : (v == true ||
            (v is String && ['y', 'yes', 'true'].contains(v.toLowerCase())));

  /// Every flag, with its type and where each SDK supports it.
  static const List<IdmFlagField> fields = [
    IdmFlagField(
      'deDuplicationRequired',
      IdmFlagType.yesNo,
      'Deduplication',
      android: true,
      iosServices: [20, 10, 50, 175],
    ),
    IdmFlagField(
      'deduplicationSynchronous',
      IdmFlagType.yesNo,
      'Deduplication',
      android: true,
      iosServices: [20, 10, 50, 175],
    ),
    IdmFlagField(
      'deDupDataRequiredInResponse',
      IdmFlagType.yesNo,
      'Deduplication',
      android: true,
      iosServices: [20, 10, 50, 175],
    ),
    IdmFlagField(
      'deDupManualReviewRequired',
      IdmFlagType.yesNo,
      'Deduplication',
      android: true,
      iosServices: [20, 10, 50, 175],
    ),
    IdmFlagField(
      'manualReviewRequired',
      IdmFlagType.manualReview,
      'Review and validation',
      android: true,
      iosServices: [20, 10, 50, 175],
    ),
    IdmFlagField(
      'bypassAgeValidation',
      IdmFlagType.yesNo,
      'Review and validation',
      android: true,
      iosServices: [20, 10, 50, 175],
    ),
    IdmFlagField(
      'bypassNameMatching',
      IdmFlagType.yesNo,
      'Review and validation',
      android: true,
      iosServices: [20, 10, 50],
    ),
    IdmFlagField(
      'needImmediateResponse',
      IdmFlagType.yesNo,
      'Review and validation',
      android: true,
      iosServices: [20, 10, 50, 175],
    ),
    IdmFlagField(
      'verifyDataWithHost',
      IdmFlagType.yesNo,
      'Review and validation',
      android: true,
      iosServices: [20, 10, 50, 175],
    ),
    IdmFlagField(
      'idBackImageRequired',
      IdmFlagType.yesNo,
      'Review and validation',
      android: true,
      iosServices: [20, 10, 50, 175],
    ),
    IdmFlagField(
      'idImageResolutionCheck',
      IdmFlagType.yesNo,
      'Review and validation',
      android: true,
      iosServices: [20, 10, 50, 175],
    ),
    IdmFlagField(
      'stripSpecialCharacters',
      IdmFlagType.yesNo,
      'Review and validation',
      android: true,
      iosServices: [20, 10, 50, 175, 105, 185, 660],
    ),
    IdmFlagField(
      'realIdCheckRequired',
      IdmFlagType.yesNo,
      'Review and validation',
      android: true,
      iosServices: [],
    ),
    IdmFlagField(
      'customerDataMatchConfig',
      IdmFlagType.map,
      'Review and validation',
      android: true,
      iosServices: [20, 10, 50],
    ),
    IdmFlagField(
      'detectLiveness',
      IdmFlagType.yesNo,
      'Detection',
      android: true,
      iosServices: [20, 10, 50, 175],
    ),
    IdmFlagField(
      'advancedTamperDetection',
      IdmFlagType.yesNo,
      'Detection',
      android: true,
      iosServices: [20, 10, 50],
    ),
    IdmFlagField(
      'detectLabel',
      IdmFlagType.yesNo,
      'Detection',
      android: true,
      iosServices: [20, 10, 50, 175, 105, 185, 660],
    ),
    IdmFlagField(
      'detectClosedEyes',
      IdmFlagType.yesNo,
      'Detection',
      android: true,
      iosServices: [20, 10, 50, 175, 105, 185, 660],
    ),
    IdmFlagField(
      'estimateAge',
      IdmFlagType.yesNo,
      'Detection',
      android: true,
      iosServices: [660],
    ),
    IdmFlagField(
      'predictGender',
      IdmFlagType.yesNo,
      'Detection',
      android: true,
      iosServices: [660],
    ),
    IdmFlagField(
      'postDataAPIRequired',
      IdmFlagType.yesNo,
      'Post data',
      android: true,
      iosServices: [20, 10, 50, 175, 105, 185],
    ),
    IdmFlagField(
      'postDataAPIURL',
      IdmFlagType.text,
      'Post data',
      android: false,
      iosServices: [20, 10, 50, 175, 105, 185],
    ),
    IdmFlagField(
      'postDataOnReviewRequired',
      IdmFlagType.yesNo,
      'Post data',
      android: true,
      iosServices: [20, 10, 50, 175],
    ),
    IdmFlagField(
      'postDataOnReviewAPIURL',
      IdmFlagType.text,
      'Post data',
      android: true,
      iosServices: [20, 10, 50, 175],
    ),
    IdmFlagField(
      'sendMetaDataInPost',
      IdmFlagType.yesNo,
      'Post data',
      android: false,
      iosServices: [20, 10, 50, 175, 105, 185],
    ),
    IdmFlagField(
      'sendInputImagesInPost',
      IdmFlagType.yesNo,
      'Post data',
      android: true,
      iosServices: [20, 10, 50, 175],
    ),
    IdmFlagField(
      'sendProcessedImagesInPost',
      IdmFlagType.yesNo,
      'Post data',
      android: true,
      iosServices: [20, 10, 50, 175],
    ),
    IdmFlagField(
      'sendInputImagesInResponse',
      IdmFlagType.yesNo,
      'Response content',
      android: true,
      iosServices: [20, 10, 50],
    ),
    IdmFlagField(
      'sendProcessedImagesInResponse',
      IdmFlagType.yesNo,
      'Response content',
      android: true,
      iosServices: [20, 10, 50],
    ),
    IdmFlagField(
      'sendSignatureFromIdInResponse',
      IdmFlagType.yesNo,
      'Response content',
      android: true,
      iosServices: [20, 10, 50],
    ),
    IdmFlagField(
      'sendDocumentIdInResponse',
      IdmFlagType.yesNo,
      'Response content',
      android: true,
      iosServices: [20, 10, 50, 175, 105, 185, 660],
    ),
    IdmFlagField(
      'piiExclusion',
      IdmFlagType.text,
      'Response content',
      android: true,
      iosServices: [20, 10, 50, 175, 105, 185],
    ),
    IdmFlagField(
      'clientTraceId',
      IdmFlagType.text,
      'Identifiers',
      android: true,
      iosServices: [20, 10, 50],
    ),
    IdmFlagField(
      'clientRequestID',
      IdmFlagType.text,
      'Identifiers',
      android: false,
      iosServices: [20, 10, 50, 175, 105, 185, 660],
    ),
    IdmFlagField(
      'uniqueRequestId',
      IdmFlagType.text,
      'Identifiers',
      android: false,
      iosServices: [20, 10, 50, 175, 105, 185, 660],
    ),
    IdmFlagField(
      'idToken',
      IdmFlagType.text,
      'Identifiers',
      android: false,
      iosServices: [20, 10, 50, 175, 105, 185, 660],
    ),
    IdmFlagField(
      'verificationApprovalCode',
      IdmFlagType.text,
      'Identifiers',
      android: false,
      iosServices: [175, 105, 185],
    ),
    IdmFlagField(
      'paymentGateway',
      IdmFlagType.text,
      'Transaction',
      android: true,
      iosServices: [20, 10, 50, 175],
    ),
    IdmFlagField(
      'gpsCoordinates',
      IdmFlagType.text,
      'Transaction',
      android: true,
      iosServices: [20, 10, 50, 175, 105, 185, 660],
    ),
    IdmFlagField(
      'metadata',
      IdmFlagType.text,
      'Transaction',
      android: true,
      iosServices: [],
    ),
    IdmFlagField(
      'ocrMetadata',
      IdmFlagType.text,
      'Transaction',
      android: true,
      iosServices: [20, 10, 50, 175, 105, 185, 660],
    ),
    IdmFlagField(
      'agentCountry',
      IdmFlagType.text,
      'Transaction',
      android: false,
      iosServices: [20, 10, 50],
    ),
    IdmFlagField(
      'posTransactionDateTime',
      IdmFlagType.text,
      'Transaction',
      android: false,
      iosServices: [20, 10, 50],
    ),
    IdmFlagField(
      'subDocType',
      IdmFlagType.text,
      'Transaction',
      android: false,
      iosServices: [20, 10, 50],
    ),
    IdmFlagField(
      'transactionType',
      IdmFlagType.text,
      'Transaction',
      android: false,
      iosServices: [20, 10, 50],
    ),
    IdmFlagField(
      'channel',
      IdmFlagType.text,
      'Transaction',
      android: false,
      iosServices: [20, 10, 50],
    ),
    IdmFlagField(
      'requestSource',
      IdmFlagType.text,
      'Transaction',
      android: false,
      iosServices: [20, 10, 50],
    ),
  ];

  static String? _yn(bool? v) => v == null ? null : (v ? 'Y' : 'N');

  /// The flags as sent over the platform channel: only the ones that are set.
  Map<String, Object> toMap() {
    final values = <String, Object?>{
      'manualReviewRequired': manualReviewRequired?.code,
      'bypassAgeValidation': _yn(bypassAgeValidation),
      'bypassNameMatching': _yn(bypassNameMatching),
      'deDuplicationRequired': _yn(deDuplicationRequired),
      'deduplicationSynchronous': _yn(deduplicationSynchronous),
      'deDupDataRequiredInResponse': _yn(deDupDataRequiredInResponse),
      'deDupManualReviewRequired': _yn(deDupManualReviewRequired),
      'needImmediateResponse': _yn(needImmediateResponse),
      'verifyDataWithHost': _yn(verifyDataWithHost),
      'idBackImageRequired': _yn(idBackImageRequired),
      'idImageResolutionCheck': _yn(idImageResolutionCheck),
      'stripSpecialCharacters': _yn(stripSpecialCharacters),
      'detectLiveness': _yn(detectLiveness),
      'advancedTamperDetection': _yn(advancedTamperDetection),
      'detectLabel': _yn(detectLabel),
      'detectClosedEyes': _yn(detectClosedEyes),
      'estimateAge': _yn(estimateAge),
      'predictGender': _yn(predictGender),
      'realIdCheckRequired': _yn(realIdCheckRequired),
      'postDataAPIRequired': _yn(postDataAPIRequired),
      'postDataAPIURL': postDataAPIURL,
      'postDataOnReviewRequired': _yn(postDataOnReviewRequired),
      'postDataOnReviewAPIURL': postDataOnReviewAPIURL,
      'sendMetaDataInPost': _yn(sendMetaDataInPost),
      'sendInputImagesInPost': _yn(sendInputImagesInPost),
      'sendProcessedImagesInPost': _yn(sendProcessedImagesInPost),
      'sendInputImagesInResponse': _yn(sendInputImagesInResponse),
      'sendProcessedImagesInResponse': _yn(sendProcessedImagesInResponse),
      'sendSignatureFromIdInResponse': _yn(sendSignatureFromIdInResponse),
      'sendDocumentIdInResponse': _yn(sendDocumentIdInResponse),
      'clientTraceId': clientTraceId,
      'clientRequestID': clientRequestID,
      'uniqueRequestId': uniqueRequestId,
      'idToken': idToken,
      'verificationApprovalCode': verificationApprovalCode,
      'paymentGateway': paymentGateway,
      'gpsCoordinates': gpsCoordinates,
      'piiExclusion': piiExclusion,
      'metadata': metadata,
      'ocrMetadata': ocrMetadata,
      'agentCountry': agentCountry,
      'posTransactionDateTime': posTransactionDateTime,
      'subDocType': subDocType,
      'transactionType': transactionType,
      'channel': channel,
      'requestSource': requestSource,
      'customerDataMatchConfig': customerDataMatchConfig,
    };
    return {
      for (final e in values.entries)
        if (e.value != null) e.key: e.value!,
      ...?extra,
    };
  }
}

/// SDK settings and capture-screen customization for one service call.
///
/// The two SDKs structure these settings differently, so each platform takes
/// its own map, keyed by the property names in that SDK's documentation. Only
/// the keys you set change; everything else keeps the values from
/// initialization. Unknown keys are ignored and logged.
///
/// Value formats:
/// - colours: `'#RRGGBB'` or `'#AARRGGBB'` (iOS also accepts an ARGB int such
///   as `Colors.blue.value`)
/// - Android images and fonts: the resource name in your Android app, such as
///   `'ic_close'` (looked up in drawable, mipmap, font, color and raw)
/// - iOS images: an asset-catalog name in your iOS app, or a Flutter asset
///   path such as `'assets/close.png'`
/// - iOS fonts: a size (`18`), a font name (`'Avenir-Heavy'`), or
///   `{'name': 'Avenir-Heavy', 'size': 18}`
/// - enums: the value name, such as `'PORTRAIT'` (Android) or `'center'` (iOS)
class IdmSdkCustomization {
  const IdmSdkCustomization({this.android, this.ios});

  /// Android `SDKCustomizationOptions`, for example:
  ///
  /// ```dart
  /// {
  ///   'language': 'ES',
  ///   'defaultDocumentCamera': 'BACK',
  ///   'selfieCaptureCustomizationOptions': {
  ///     'enableSelfieInstructionScreen': false,
  ///     'colorOptions': {'captureScreenBgColor': '#FFFFFF'},
  ///   },
  ///   'idCaptureCustomizationOptions': {
  ///     'captureOptions': {'capture4K': true},
  ///   },
  /// }
  /// ```
  final Map<String, Object>? android;

  /// iOS capture settings, grouped by capture screen (`idCapture`,
  /// `selfieCapture`, `documentCapture`, `signatureCapture`, `voiceCapture`)
  /// and then by `options`, `strings`, `colors`, `fonts`, `images`, `layout`
  /// or `style`, for example:
  ///
  /// ```dart
  /// {
  ///   'selfieCapture': {
  ///     'options': {'enableInstructionScreen': true},
  ///     'colors': {'backgroundColor': '#FFFFFF'},
  ///     'strings': {'captureSelfie': 'Take a selfie'},
  ///   },
  /// }
  /// ```
  final Map<String, Object>? ios;

  Map<String, Object> toMap() => {
    if (android != null) 'android': android!,
    if (ios != null) 'ios': ios!,
  };
}

/// The kind of value a request flag takes.
enum IdmFlagType {
  /// Yes or no, sent as `'Y'` / `'N'`.
  yesNo,

  /// [IdmManualReview]: yes, no or forced.
  manualReview,

  /// Free text.
  text,

  /// A map of names to values.
  map,
}

/// Describes one request flag of [IdmAdditionalFlags].
class IdmFlagField {
  const IdmFlagField(
    this.key,
    this.type,
    this.group, {
    required this.android,
    required this.iosServices,
  });

  /// The flag's name, as in [IdmAdditionalFlags.toMap].
  final String key;
  final IdmFlagType type;

  /// A heading the flag belongs under, such as "Deduplication".
  final String group;

  /// Whether the Android SDK has this flag (it then applies to every service).
  final bool android;

  /// The service IDs whose iOS request has this flag; empty when iOS has
  /// none.
  final List<int> iosServices;

  /// A readable name, e.g. "De duplication required".
  String get label {
    final words = key
        .replaceAllMapped(
          RegExp(r'([a-z0-9])([A-Z])'),
          (m) => '${m[1]} ${m[2]}',
        )
        .replaceAllMapped(
          RegExp(r'([A-Z]+)([A-Z][a-z])'),
          (m) => '${m[1]} ${m[2]}',
        );
    return words[0].toUpperCase() + words.substring(1);
  }
}
