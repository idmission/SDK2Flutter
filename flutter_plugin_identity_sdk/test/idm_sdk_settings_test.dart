import 'package:flutter_plugin_identity_sdk/flutter_plugin_identity_sdk.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('no settings means no customization', () {
    expect(const IdmSdkSettings().toSdkCustomization(), isNull);
    expect(
      const IdmSdkSettings(
        selfieCapture: IdmSelfieCaptureSettings(
          stringOptions: IdmSelfieStringOptions(moveCloser: ''),
        ),
      ).toSdkCustomization(),
      isNull,
    );
  });

  test('settings use each platform\'s own names', () {
    const s = IdmSdkSettings(
      debugMode: true,
      defaultLiveFaceCamera: IdmCameraFacing.back,
      idCapture: IdmIdCaptureSettings(
        enableIdInstructionScreen: true,
        captureOptions: IdmIdCaptureOptions(
          glareDetectionThreshold: 0.3,
          idCaptureOrientationMode: IdmIdCaptureOrientation.vertical,
          wrongDocumentTypeHandlingMode:
              IdmWrongDocumentTypeHandlingMode.manualCapture,
          allowOverrideWrongDocumentTypeAfterMs: 5000,
        ),
        stringOptions: IdmIdStringOptions(idInstructionText: 'Scan your ID'),
        colorOptions: IdmIdColorOptions(captureScreenBgColor: '#000000'),
      ),
      selfieCapture: IdmSelfieCaptureSettings(
        captureOptions: IdmSelfieCaptureOptions(
          selfieCapturePreviewEnabled: true,
        ),
        fontOptions: IdmSelfieFontOptions(
          instructionScreenLabelFont: IdmFont(name: 'roboto', size: 18),
        ),
        layoutOptions: IdmSelfieLayoutOptions(
          captureLabelGravity: IdmLabelGravity.center,
        ),
      ),
      nfcCapture: IdmNfcCaptureSettings(
        stringOptions: IdmNfcStringOptions(nfcScreenLoadingText: 'Reading'),
      ),
    );
    final c = s.toSdkCustomization()!;
    expect(c.android, {
      'debugMode': true,
      'defaultLiveFaceCamera': 'BACK',
      'idCaptureCustomizationOptions': {
        'enableIdInstructionScreen': true,
        'captureOptions': {
          'glareDetectionThreshold': 0.3,
          'allowOverrideWrongDocumentTypeAfterMs': 5000,
          'wrongDocumentTypeHandlingMode': 'MANUAL_CAPTURE',
          'idCaptureOrientationMode': 'VERTICAL',
        },
        'stringOptions': {'idInstructionText': 'Scan your ID'},
        'colorOptions': {'captureScreenBgColor': '#000000'},
      },
      'selfieCaptureCustomizationOptions': {
        'captureOptions': {'selfieCapturePreviewEnabled': true},
        'fontOptions': {
          'instructionScreenLabelFont': 'roboto',
          'instructionScreenLabelFontSize': 18,
        },
        'layoutOptions': {'captureLabelGravity': 'CENTER'},
      },
      'nfcCaptureCustomizationOptions': {
        'stringOptions': {'nfcScreenLoadingText': 'Reading'},
      },
    });
    expect(c.ios, {
      'idCapture': {
        'options': {
          'isDebugMode': true,
          'enableInstructionScreen': true,
          'glareThreshold': 0.3,
          'allowOverrideWrongDocumentTypeAfterSec': 5.0,
          'wrongDocumentTypeHandlingMode': 'manualcapture',
          'idCaptureOrientationMode': 'vertical',
        },
        'strings': {
          'instructionScreenText': 'Scan your ID',
          'nfcScreenLoadingText': 'Reading',
        },
        'colors': {'backgroundColor': '#000000'},
      },
      'selfieCapture': {
        'options': {
          'isDebugMode': true,
          'cameraPosition': 'back',
          'isSelfieCapturePreviewEnabled': true,
        },
        'fonts': {
          'instructionScreenLabelFont': {'name': 'roboto', 'size': 18.0},
        },
        'layout': {'captureLabelPosition': 'center'},
      },
      'documentCapture': {
        'options': {'isDebugMode': true},
      },
    });
  });

  test('a value one platform lacks is sent only to the other', () {
    const s = IdmSdkSettings(
      screenRecordingEnabled: true, // Android only
      selfieCapture: IdmSelfieCaptureSettings(
        captureOptions: IdmSelfieCaptureOptions(
          cameraScreenBackButtonIsHidden: true, // iOS only
        ),
        layoutOptions: IdmSelfieLayoutOptions(
          captureLabelGravity: IdmLabelGravity.bottom, // iOS has no bottom
        ),
      ),
    );
    expect(s.toAndroid(), {
      'screenRecordingEnabled': true,
      'selfieCaptureCustomizationOptions': {
        'layoutOptions': {'captureLabelGravity': 'BOTTOM'},
      },
    });
    expect(s.toIos(), {
      'selfieCapture': {
        'options': {'cameraScreenBackButtonIsHidden': true},
      },
    });
  });

  test('extra platform settings are merged and win', () {
    const s = IdmSdkSettings(
      selfieCapture: IdmSelfieCaptureSettings(
        enableSelfieInstructionScreen: true,
      ),
    );
    final c = s.toSdkCustomization(
      extra: const IdmSdkCustomization(
        android: {
          'selfieCaptureCustomizationOptions': {
            'enableSelfieInstructionScreen': false,
          },
        },
      ),
    )!;
    expect(c.android, {
      'selfieCaptureCustomizationOptions': {
        'enableSelfieInstructionScreen': false,
      },
    });
    expect(c.ios, {
      'selfieCapture': {
        'options': {'enableInstructionScreen': true},
      },
    });
  });

  test('settings survive a JSON round trip', () {
    const s = IdmSdkSettings(
      language: IdmLanguage.es,
      idCapture: IdmIdCaptureSettings(
        imageOptions: IdmIdImageOptions(
          idCaptureInstructionAnimationImages: ['a_1', 'a_2'],
        ),
        fontOptions: IdmIdFontOptions(labelFont: IdmFont(size: 14)),
      ),
    );
    final back = IdmSdkSettings.fromJson(s.toJson());
    expect(back.toJson(), s.toJson());
    expect(back.language, IdmLanguage.es);
  });

  test('every setting is described once, with a platform', () {
    final paths = IdmSdkSettings.fields.map((f) => f.path.join('.')).toList();
    expect(paths.toSet().length, paths.length);
    expect(IdmSdkSettings.fields.length, greaterThan(300));
    for (final f in IdmSdkSettings.fields) {
      expect(f.onAndroid || f.onIos, isTrue, reason: f.path.join('.'));
      expect(f.label, isNotEmpty);
    }
    final preview = IdmSdkSettings.fields.firstWhere(
      (f) => f.key == 'selfieCapturePreviewEnabled',
    );
    expect(preview.label, 'Selfie capture preview enabled');
  });
}
