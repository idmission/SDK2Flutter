#!/usr/bin/env python3
"""Generates IdmSdkSettings: one settings format for both SDKs.

The format follows the IDentity 2.0 app's SDK customization screens: General,
ID capture, Selfie capture and NFC capture, each split into capture options,
strings, colours, fonts, images and layout, with the Android SDK's setting
names. Every Android setting of those screens is included, plus the iOS
settings Android does not have. Where the two SDKs name a setting
differently, IOS_RENAMES below links them.

Every name is checked against the real SDKs, so a wrong mapping fails here
instead of being skipped at run time.

Inputs:
  - the Android SDK AAR (from the Gradle cache),
  - ios/Classes/IdmGeneratedOptions.swift (made by generate_ios_options.py
    from the iOS SDK; regenerate that first after an iOS SDK update).

Writes:
  - lib/idm_sdk_settings.dart
  - android/src/test/java/.../IdmSdkSettingsAndroidTest.java

Usage, from the plugin folder:
  python3 tool/generate_sdk_settings.py [path/to/idmission-mediumsdk.aar]
"""

import glob
import json
import os
import re
import subprocess
import sys
import tempfile
import zipfile

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SWIFT = os.path.join(ROOT, "ios/Classes/IdmGeneratedOptions.swift")
DART_OUT = os.path.join(ROOT, "lib/idm_sdk_settings.dart")
TEST_OUT = os.path.join(
    ROOT,
    "android/src/test/java/com/idmission/newsdkflutter/flutter_plugin_identity_sdk/IdmSdkSettingsAndroidTest.java",
)
MODEL = "com.idmission.sdk2.client.model."

# Common group -> (Android class, Android path, default iOS struct).
# The order is the order of the settings screen.
GROUPS = [
    ("general", "SDKCustomizationOptions", [], None),
    ("idCapture", "IDCaptureCustomizationOptions", ["idCaptureCustomizationOptions"], "idCapture.options"),
    ("idCapture.captureOptions", "IDCaptureOptions", ["idCaptureCustomizationOptions", "captureOptions"], "idCapture.options"),
    ("idCapture.stringOptions", "IDStringOptions", ["idCaptureCustomizationOptions", "stringOptions"], "idCapture.strings"),
    ("idCapture.colorOptions", "IDColorOptions", ["idCaptureCustomizationOptions", "colorOptions"], "idCapture.colors"),
    ("idCapture.fontOptions", "IDFontOptions", ["idCaptureCustomizationOptions", "fontOptions"], "idCapture.fonts"),
    ("idCapture.imageOptions", "IDImageOptions", ["idCaptureCustomizationOptions", "imageOptions"], "idCapture.images"),
    ("idCapture.layoutOptions", "IDLayoutOptions", ["idCaptureCustomizationOptions", "layoutOptions"], "idCapture.layout"),
    ("selfieCapture", "SelfieCaptureCustomizationOptions", ["selfieCaptureCustomizationOptions"], "selfieCapture.options"),
    ("selfieCapture.captureOptions", "SelfieCaptureOptions", ["selfieCaptureCustomizationOptions", "captureOptions"], "selfieCapture.options"),
    ("selfieCapture.stringOptions", "SelfieStringOptions", ["selfieCaptureCustomizationOptions", "stringOptions"], "selfieCapture.strings"),
    ("selfieCapture.colorOptions", "SelfieColorOptions", ["selfieCaptureCustomizationOptions", "colorOptions"], "selfieCapture.colors"),
    ("selfieCapture.fontOptions", "SelfieFontOptions", ["selfieCaptureCustomizationOptions", "fontOptions"], "selfieCapture.fonts"),
    ("selfieCapture.imageOptions", "SelfieImageOptions", ["selfieCaptureCustomizationOptions", "imageOptions"], "selfieCapture.images"),
    ("selfieCapture.layoutOptions", "SelfieLayoutOptions", ["selfieCaptureCustomizationOptions", "layoutOptions"], "selfieCapture.layout"),
    ("nfcCapture.stringOptions", "NfcStringOptions", ["nfcCaptureCustomizationOptions", "stringOptions"], "idCapture.strings"),
    ("nfcCapture.colorOptions", "NfcColorOptions", ["nfcCaptureCustomizationOptions", "colorOptions"], "idCapture.colors"),
    ("nfcCapture.fontOptions", "NfcFontOptions", ["nfcCaptureCustomizationOptions", "fontOptions"], "idCapture.fonts"),
    ("nfcCapture.imageOptions", "NfcImageOptions", ["nfcCaptureCustomizationOptions", "imageOptions"], "idCapture.images"),
    ("nfcCapture.layoutOptions", "NfcLayoutOptions", ["nfcCaptureCustomizationOptions", "layoutOptions"], None),
]

# Android settings that are not plain values (nested option objects).
NESTED = {
    "SelfieCaptureCustomizationOptions", "IdCaptureCustomizationOptions", "DocumentCaptureCustomizationOptions",
    "SignatureCaptureCustomizationOptions", "VideoIdCaptureCustomizationOptions", "VoiceCaptureCustomizationOptions",
    "AutoFillCaptureCustomizationOptions", "NfcCaptureCustomizationOptions", "CaptureOptions", "StringOptions",
    "ColorOptions", "FontOptions", "ImageOptions", "LayoutOptions",
}

# "group.androidKey" -> iOS path(s), where the iOS name differs from the
# Android one or the setting lives in another iOS group. None: no iOS
# equivalent even though the name matches.
IOS_RENAMES = {
    "general.debugMode": ["idCapture.options.isDebugMode", "selfieCapture.options.isDebugMode", "documentCapture.options.isDebugMode"],
    "general.defaultLiveFaceCamera": ["selfieCapture.options.cameraPosition"],
    "general.liveFaceCameraToggle": ["selfieCapture.options.showToggleCamera"],
    # ID capture
    "idCapture.enableIdInstructionScreen": ["idCapture.options.enableInstructionScreen"],
    "idCapture.enableRealIDDetection": ["idCapture.options.enableRealId"],
    "idCapture.enableUploadIDData": ["idCapture.options.uploadIdData"],
    "idCapture.enableIDCapture4K": ["idCapture.options.capture4K"],
    "idCapture.enablePassportNfc": ["idCapture.options.enablePassportNFC"],
    "idCapture.captureOptions.glareDetectionThreshold": ["idCapture.options.glareThreshold"],
    "idCapture.captureOptions.fingerDetectionThreshold": ["idCapture.options.fingerThreshold"],
    "idCapture.captureOptions.allowOverrideWrongDocumentTypeAfterMs": ["idCapture.options.allowOverrideWrongDocumentTypeAfterSec"],
    "idCapture.captureOptions.idCapturePreviewEnabled": ["idCapture.options.isIDCapturePreviewEnabled"],
    "idCapture.captureOptions.idInstructionAnimationEnabled": ["idCapture.options.isIdInstructionAnimationEnabled"],
    "idCapture.captureOptions.barcodeRecoveryEnabled": ["idCapture.options.isBarcodeRecoveryEnabled"],
    "idCapture.stringOptions.idInstructionText": ["idCapture.strings.instructionScreenText"],
    "idCapture.stringOptions.idInstructionScreenButtonText": ["idCapture.strings.instructionScreenButtonText"],
    "idCapture.stringOptions.captureScreenFrontIDLabel": ["idCapture.strings.captureFront"],
    "idCapture.stringOptions.captureScreenBackIDLabel": ["idCapture.strings.captureBack"],
    "idCapture.stringOptions.captureScreenCancelBtnText": ["idCapture.strings.closeButtonText"],
    "idCapture.stringOptions.documentDetectedIdHoldText": ["idCapture.strings.documentDetectedHoldStill"],
    "idCapture.stringOptions.documentDetectedIdBackHoldText": ["idCapture.strings.idCardBackDetectedHoldStill"],
    "idCapture.stringOptions.glareDetectedOnIdText": ["idCapture.strings.glareDetected"],
    "idCapture.stringOptions.fingerDetectedOnIdText": ["idCapture.strings.removeFinger"],
    "idCapture.stringOptions.tooBlurry": ["idCapture.strings.notInFocus"],
    "idCapture.stringOptions.autofillInstructionsText": ["idCapture.strings.autofillPrompt"],
    "idCapture.stringOptions.retryScreenLabelText": ["idCapture.strings.retryScreenText"],
    "idCapture.stringOptions.retryScreenCancelButtonText": ["idCapture.strings.cancelButtonText"],
    "idCapture.colorOptions.captureScreenBgColor": ["idCapture.colors.backgroundColor"],
    "idCapture.colorOptions.captureScreenTopBarBgColor": ["idCapture.colors.overlayTopViewColor"],
    "idCapture.colorOptions.captureScreenCancelBtnTintColor": ["idCapture.colors.closeButtonImageTintColor"],
    "idCapture.colorOptions.topBarCancelBtnTextColor": ["idCapture.colors.closeButtonTextColor"],
    "idCapture.colorOptions.captureScreenFrontIDLabelColor": ["idCapture.colors.captureLabelTextColor"],
    "idCapture.colorOptions.captureScreenErrorTextBgColor": ["idCapture.colors.errorLabelBackgroundColor"],
    "idCapture.colorOptions.captureScreenErrorTextColor": ["idCapture.colors.errorLabelTextColor"],
    "idCapture.colorOptions.captureScreenSuccessTextBgColor": ["idCapture.colors.successLabelBackgroundColor"],
    "idCapture.colorOptions.captureScreenSuccessTextColor": ["idCapture.colors.successLabelTextColor"],
    "idCapture.colorOptions.captureScreenInfoTextBgColor": ["idCapture.colors.infoLabelBackgroundColor"],
    "idCapture.colorOptions.captureScreenInfoTextColor": ["idCapture.colors.infoLabelTextColor"],
    "idCapture.colorOptions.instructionScreenLabelTextBgColor": ["idCapture.colors.instructionScreenTextBackgroundColor"],
    "idCapture.colorOptions.instructionScreenBackButtonTintColor": ["idCapture.colors.instructionScreenBackButtonImageTintColor"],
    "idCapture.colorOptions.retryScreenRetryButtonBgColor": ["idCapture.colors.retryScreenRetryButtonBackgroundColor"],
    "idCapture.colorOptions.retryScreenDoneButtonTextColor": ["idCapture.colors.retryScreenCancelButtonTextColor"],
    "idCapture.colorOptions.retryScreenDoneButtonBgColor": ["idCapture.colors.retryScreenCancelButtonBackgroundColor"],
    "idCapture.colorOptions.progressBarColor": ["idCapture.colors.idCaptureProgressBarColor"],
    "idCapture.colorOptions.previewScreenTopViewBgColor": ["idCapture.colors.previewScreenTopViewColor"],
    "idCapture.colorOptions.previewScreenTitleLabelTextColor": ["idCapture.colors.previewScreenTitleTextColor"],
    "idCapture.fontOptions.labelPromptFont": ["idCapture.fonts.captureLabelFont"],
    "idCapture.fontOptions.previewScreenTitleFont": ["idCapture.fonts.previewScreenTitleLabelFont"],
    "idCapture.fontOptions.retryScreenLabelTextFont": ["idCapture.fonts.retryScreenLabelFont"],
    "idCapture.fontOptions.retryScreenDoneButtonFont": ["idCapture.fonts.retryScreenCancelButtonFont"],
    "idCapture.imageOptions.captureScreenIdFrontOverlayImage": ["idCapture.images.frontSilhouetteImage"],
    "idCapture.imageOptions.captureScreenIdBackOverlayImage": ["idCapture.images.backSilhouetteImage"],
    "idCapture.imageOptions.idInstructionImageResId": ["idCapture.images.instructionScreenImage"],
    "idCapture.imageOptions.idInstructionBackImageResId": ["idCapture.images.instructionBackButtonImage"],
    "idCapture.imageOptions.captureBottomBarImage": ["idCapture.images.bottomInfoImage"],
    "idCapture.imageOptions.captureScreenCancelBtnImage": ["idCapture.images.closeButtonImage"],
    "idCapture.imageOptions.idCaptureInstructionAnimationImages": ["idCapture.options.idCaptureInstructionAnimationImages"],
    "idCapture.layoutOptions.captureLabelGravity": ["idCapture.layout.captureLabelPosition"],
    "idCapture.layoutOptions.instructionBackBtnHide": ["idCapture.options.instructionScreenBackButtonIsHidden"],
    "idCapture.layoutOptions.idCaptureProgressBarEnabled": ["idCapture.options.isIdCaptureProgressBarEnabled"],
    "idCapture.layoutOptions.idCaptureProgressBarLineWidth": ["idCapture.options.idCaptureProgressBarLineWidth"],
    # Selfie capture
    "selfieCapture.enableSelfieInstructionScreen": ["selfieCapture.options.enableInstructionScreen"],
    "selfieCapture.captureOptions.focusFaceThreshold": ["selfieCapture.options.focusThreshold"],
    "selfieCapture.captureOptions.selfieCapturePreviewEnabled": ["selfieCapture.options.isSelfieCapturePreviewEnabled"],
    "selfieCapture.stringOptions.selfieInstructionText": ["selfieCapture.strings.instructionScreenText"],
    "selfieCapture.stringOptions.selfieInstructionScreenButtonText": ["selfieCapture.strings.instructionScreenButtonText"],
    "selfieCapture.stringOptions.captureScreenLabel": ["selfieCapture.strings.captureSelfie"],
    "selfieCapture.stringOptions.captureScreenCancelBtnText": ["selfieCapture.strings.closeButtonText"],
    "selfieCapture.stringOptions.multipleFaces": ["selfieCapture.strings.multipleFacesDetected"],
    "selfieCapture.stringOptions.alignInsideOval": ["selfieCapture.strings.alignOval"],
    "selfieCapture.stringOptions.faceNotInFocus": ["selfieCapture.strings.notInFocus"],
    "selfieCapture.stringOptions.glassesDetected": ["selfieCapture.strings.sunglassesDetected"],
    "selfieCapture.stringOptions.hatDetected": ["selfieCapture.strings.removeHat"],
    "selfieCapture.stringOptions.handDetected": ["selfieCapture.strings.removeHand"],
    "selfieCapture.stringOptions.scarfDetected": ["selfieCapture.strings.removeScarf"],
    "selfieCapture.stringOptions.retryScreenLabelText": ["selfieCapture.strings.retryScreenText"],
    "selfieCapture.stringOptions.retryCancelButtonText": ["selfieCapture.strings.cancelButtonText"],
    "selfieCapture.colorOptions.captureScreenBgColor": ["selfieCapture.colors.backgroundColor"],
    "selfieCapture.colorOptions.captureScreenTopBarBgColor": ["selfieCapture.colors.overlayTopViewColor"],
    "selfieCapture.colorOptions.captureScreenCancelBtnTintColor": ["selfieCapture.colors.closeButtonImageTintColor"],
    "selfieCapture.colorOptions.captureScreenToolbarTitleTextColor": ["selfieCapture.colors.captureLabelTextColor"],
    "selfieCapture.colorOptions.captureScreenErrorTextBgColor": ["selfieCapture.colors.errorLabelBackgroundColor"],
    "selfieCapture.colorOptions.captureScreenErrorTextColor": ["selfieCapture.colors.errorLabelTextColor"],
    "selfieCapture.colorOptions.captureScreenSuccessTextBgColor": ["selfieCapture.colors.successLabelBackgroundColor"],
    "selfieCapture.colorOptions.captureScreenSuccessTextColor": ["selfieCapture.colors.successLabelTextColor"],
    "selfieCapture.colorOptions.instructionScreenLabelTextBgColor": ["selfieCapture.colors.instructionScreenTextBackgroundColor"],
    "selfieCapture.colorOptions.instructionScreenBackButtonTintColor": ["selfieCapture.colors.instructionScreenBackButtonImageTintColor"],
    "selfieCapture.colorOptions.retryScreenRetryButtonBgColor": ["selfieCapture.colors.retryScreenRetryButtonBackgroundColor"],
    "selfieCapture.colorOptions.retryScreenDoneButtonTextColor": ["selfieCapture.colors.retryScreenCancelButtonTextColor"],
    "selfieCapture.colorOptions.retryScreenDoneButtonBgColor": ["selfieCapture.colors.retryScreenCancelButtonBackgroundColor"],
    "selfieCapture.colorOptions.previewScreenTopViewBgColor": ["selfieCapture.colors.previewScreenTopViewColor"],
    "selfieCapture.colorOptions.previewScreenTitleLabelTextColor": ["selfieCapture.colors.previewScreenTitleTextColor"],
    "selfieCapture.fontOptions.labelPromptFont": ["selfieCapture.fonts.captureLabelFont"],
    "selfieCapture.fontOptions.captureScreenCancelBtnTextFont": ["selfieCapture.fonts.closeButtonTextFont"],
    "selfieCapture.fontOptions.previewScreenTitleFont": ["selfieCapture.fonts.previewScreenTitleLabelFont"],
    "selfieCapture.fontOptions.retryScreenLabelTextFont": ["selfieCapture.fonts.retryScreenLabelFont"],
    "selfieCapture.fontOptions.retryScreenDoneButtonFont": ["selfieCapture.fonts.retryScreenCancelButtonFont"],
    "selfieCapture.imageOptions.captureSilhouetteImage": ["selfieCapture.images.silhouetteImage"],
    "selfieCapture.imageOptions.selfieInstructionImageResId": ["selfieCapture.images.instructionScreenImage"],
    "selfieCapture.imageOptions.selfieInstructionBackImageResId": ["selfieCapture.images.instructionBackButtonImage"],
    "selfieCapture.imageOptions.captureBottomBarImage": ["selfieCapture.images.bottomInfoImage"],
    "selfieCapture.imageOptions.captureScreenCancelBtnImage": ["selfieCapture.images.closeButtonImage"],
    "selfieCapture.layoutOptions.captureLabelGravity": ["selfieCapture.layout.captureLabelPosition"],
    "selfieCapture.layoutOptions.instructionBackBtnHide": ["selfieCapture.options.instructionScreenBackButtonIsHidden"],
}

# Unit conversions on the way to iOS.
IOS_SCALE = {
    # Android takes milliseconds, iOS seconds.
    "idCapture.captureOptions.allowOverrideWrongDocumentTypeAfterMs": 0.001,
}

# iOS-only settings are added to the common group of the same screen; NFC
# ones (in iOS's IDCapture) go to the NFC group.
IOS_ONLY_GROUP = {
    "idCapture.options": "idCapture.captureOptions",
    "idCapture.strings": "idCapture.stringOptions",
    "idCapture.colors": "idCapture.colorOptions",
    "idCapture.fonts": "idCapture.fontOptions",
    "idCapture.images": "idCapture.imageOptions",
    "idCapture.layout": "idCapture.layoutOptions",
    "selfieCapture.options": "selfieCapture.captureOptions",
    "selfieCapture.strings": "selfieCapture.stringOptions",
    "selfieCapture.colors": "selfieCapture.colorOptions",
    "selfieCapture.fonts": "selfieCapture.fontOptions",
    "selfieCapture.images": "selfieCapture.imageOptions",
    "selfieCapture.layout": "selfieCapture.layoutOptions",
}
IOS_STRUCT = {
    "idCapture": "IDCapture", "selfieCapture": "SelfieCapture", "documentCapture": "DocumentCapture",
    "options": "Options", "strings": "Strings", "colors": "Colors", "fonts": "Fonts", "images": "Images",
    "layout": "Layout",
}

# Group -> Dart class name and title.
CLASSES = {
    "general": ("IdmSdkSettings", "General"),
    "idCapture": ("IdmIdCaptureSettings", "ID capture"),
    "idCapture.captureOptions": ("IdmIdCaptureOptions", "Capture options"),
    "idCapture.stringOptions": ("IdmIdStringOptions", "Texts"),
    "idCapture.colorOptions": ("IdmIdColorOptions", "Colours"),
    "idCapture.fontOptions": ("IdmIdFontOptions", "Fonts"),
    "idCapture.imageOptions": ("IdmIdImageOptions", "Images"),
    "idCapture.layoutOptions": ("IdmIdLayoutOptions", "Layout"),
    "selfieCapture": ("IdmSelfieCaptureSettings", "Selfie capture"),
    "selfieCapture.captureOptions": ("IdmSelfieCaptureOptions", "Capture options"),
    "selfieCapture.stringOptions": ("IdmSelfieStringOptions", "Texts"),
    "selfieCapture.colorOptions": ("IdmSelfieColorOptions", "Colours"),
    "selfieCapture.fontOptions": ("IdmSelfieFontOptions", "Fonts"),
    "selfieCapture.imageOptions": ("IdmSelfieImageOptions", "Images"),
    "selfieCapture.layoutOptions": ("IdmSelfieLayoutOptions", "Layout"),
    "nfcCapture": ("IdmNfcCaptureSettings", "NFC capture"),
    "nfcCapture.stringOptions": ("IdmNfcStringOptions", "Texts"),
    "nfcCapture.colorOptions": ("IdmNfcColorOptions", "Colours"),
    "nfcCapture.fontOptions": ("IdmNfcFontOptions", "Fonts"),
    "nfcCapture.imageOptions": ("IdmNfcImageOptions", "Images"),
    "nfcCapture.layoutOptions": ("IdmNfcLayoutOptions", "Layout"),
}
SUBGROUPS = ["captureOptions", "stringOptions", "colorOptions", "fontOptions", "imageOptions", "layoutOptions"]


def lower_first(name):
    """IDCapturePreviewEnabled -> idCapturePreviewEnabled, Language -> language."""
    m = re.match(r"^([A-Z]+)(?=[A-Z][a-z]|\d|$)", name)
    if m and len(m.group(1)) > 1:
        return m.group(1).lower() + name[len(m.group(1)):]
    return name[0].lower() + name[1:]


def camel_to_snake_upper(name):
    return re.sub(r"(?<!^)(?=[A-Z])", "_", name).upper()


def snake_upper_to_camel(name):
    parts = name.lower().split("_")
    return parts[0] + "".join(p.title() for p in parts[1:])


# --- Android -----------------------------------------------------------------

def find_aar():
    hits = sorted(glob.glob(os.path.expanduser(
        "~/.gradle/caches/modules-2/files-2.1/com.idmission.sdk2/idmission-mediumsdk/*/*/idmission-mediumsdk-*.aar")))
    gradle = open(os.path.join(ROOT, "android/build.gradle")).read()
    version = re.search(r"idmission-mediumsdk:([0-9.]+)", gradle).group(1)
    for h in hits:
        if f"/{version}/" in h:
            return h, version
    sys.exit(f"Android SDK {version} AAR not found in the Gradle cache; build the example app once, "
             "or pass the AAR path.")


class Android:
    def __init__(self, aar):
        self.dir = tempfile.mkdtemp()
        with zipfile.ZipFile(aar) as z:
            z.extract("classes.jar", self.dir)
        self.jar = os.path.join(self.dir, "classes.jar")
        self._cache = {}

    def javap(self, fqn):
        if fqn not in self._cache:
            self._cache[fqn] = subprocess.run(["javap", "-cp", self.jar, fqn], capture_output=True, text=True).stdout
        return self._cache[fqn]

    def setters(self, cls):
        out = []
        for m in re.finditer(r"public final void set(\w+)\(([^)]*)\);", self.javap(MODEL + cls)):
            out.append((m.group(1), m.group(2)))
        return out

    def enum_constants(self, fqn):
        text = self.javap(fqn)
        if " extends java.lang.Enum<" not in text:
            return None
        short = fqn.split(".")[-1]
        return re.findall(r"public static final [\w.]*\b" + short + r" (\w+);", text)


# --- iOS ---------------------------------------------------------------------

def load_ios():
    """Struct ('IDCapture.Options') -> {key: (kind, cases)} from the generated Swift."""
    text = open(SWIFT).read()
    structs = {}
    for m in re.finditer(r"static func apply\(_ d: \[String: Any\], to o: inout ([\w.]+)\) \{(.*?)\n    \}", text, re.S):
        body = m.group(2)
        keys = {}
        known = re.search(r"known: \[([^\]]*)\]", body)
        for k in re.findall(r'"(\w+)"', known.group(1)) if known else []:
            keys[k] = ("text", [])
        for k, kind in [(k, kind) for kind, k in re.findall(r'IdmConvert\.(\w+)\(d\["(\w+)"\]', body)]:
            keys[k] = (kind, [])
        for k, cases in re.findall(r'd\["(\w+)"\]\) \{ switch s\.lowercased\(\) \{ (.*?) default:', body):
            keys[k] = ("switch", re.findall(r'case "(\w+)"', cases))
        structs[m.group(1)] = keys
    return structs


IOS_KIND = {
    "bool": "boolean", "int": "integer", "float": "decimal", "double": "decimal", "cgFloat": "decimal",
    "string": "text", "color": "color", "font": "font", "image": "image", "images": "imageList",
    "switch": "choice", "rawEnum": "text", "intEnum": "integer", "text": "text",
}


def ios_struct(path):
    a, b = path.split(".")[:2]
    return f"{IOS_STRUCT[a]}.{IOS_STRUCT[b]}"


# --- Build the field list --------------------------------------------------------

def android_type(group, name, param, android):
    p = param.replace("java.lang.", "").replace("java.util.", "")
    sub = group.split(".")[-1]
    if p in ("boolean", "Boolean"):
        return "boolean", None
    if p in ("float", "Float", "double", "Double"):
        return "decimal", None
    if p.startswith("ArrayList<") or p.startswith("List<"):
        return "imageList", None
    if p == "String":
        if sub == "colorOptions" or name.endswith("Color"):
            return "color", None
        return "text", None
    if p in ("int", "Integer", "long", "Long"):
        if sub == "imageOptions" or (sub == "layoutOptions" and not name.endswith("Elevation")):
            return "image", None
        return "integer", None
    constants = android.enum_constants(param)
    if constants:
        return "choice", constants
    raise SystemExit(f"Unknown Android type {param} for {group}.{name}")


def build(android, ios):
    fields = []  # dicts
    claimed_ios = set()

    def ios_ok(path, kind):
        parts = path.split(".")
        struct = ios.get(ios_struct(path))
        if struct is None or parts[2] not in struct:
            raise SystemExit(f"iOS has no setting {path}")
        return struct[parts[2]]

    for group, cls, apath, ios_default in GROUPS:
        setters = [(n, p) for n, p in android.setters(cls) if n not in NESTED]
        names = {n for n, _ in setters}
        fonts = {}
        for name, param in setters:
            if group.endswith("fontOptions") and (name.endswith("FontSize") or name.endswith("Font")):
                base = name[:-4] if name.endswith("FontSize") else name
                fonts.setdefault(base, {})["size" if name.endswith("FontSize") else "name"] = name
                continue
            key = lower_first(name)
            kind, constants = android_type(group, name, param, android)
            fields.append(dict(group=group, key=key, type=kind, android=apath + [key], android_size=None,
                               constants=constants))
        for base, parts in fonts.items():
            key = lower_first(base)
            fields.append(dict(group=group, key=key, type="font",
                               android=apath + [lower_first(parts["name"])] if "name" in parts else None,
                               android_size=apath + [lower_first(parts["size"])] if "size" in parts else None,
                               constants=None))

    # iOS side of each Android setting.
    for f in fields:
        ref = f"{f['group']}.{f['key']}"
        default = next(g[3] for g in GROUPS if g[0] == f["group"])
        if ref in IOS_RENAMES:
            targets = IOS_RENAMES[ref] or []
        elif default and f["key"] in ios.get(ios_struct(default), {}):
            targets = [f"{default}.{f['key']}"]
        else:
            targets = []
        f["ios"] = []
        f["ios_cases"] = None
        for t in targets:
            kind, cases = ios_ok(t, f["type"])
            claimed_ios.add(t)
            f["ios"].append(t)
            if f["type"] == "choice":
                f["ios_cases"] = cases
        f["ios_scale"] = IOS_SCALE.get(ref)

    # iOS-only settings.
    existing = {(f["group"], f["key"]) for f in fields}
    for ios_group, group in IOS_ONLY_GROUP.items():
        for key, (kind, cases) in ios[ios_struct(ios_group)].items():
            path = f"{ios_group}.{key}"
            if path in claimed_ios:
                continue
            g = group
            if ios_group.startswith("idCapture.") and (key.startswith("nfc") or key == "faceDoesNotMatch"):
                g = "nfcCapture." + group.split(".")[1]
            if (g, key) in existing:
                raise SystemExit(f"iOS-only {path} clashes with the Android setting {g}.{key}; add it to IOS_RENAMES")
            fields.append(dict(group=g, key=key, type=IOS_KIND[kind], android=None, android_size=None,
                               constants=None, ios=[path], ios_cases=cases if kind == "switch" else None,
                               ios_scale=None, ios_only=True))
            existing.add((g, key))
    return fields


# --- Dart ----------------------------------------------------------------------

DART_TYPES = {
    "boolean": "bool", "integer": "int", "decimal": "double", "text": "String", "color": "String",
    "image": "String", "imageList": "List<String>", "font": "IdmFont",
}


def enum_name(f):
    return "Idm" + f["key"][0].upper() + f["key"][1:] if f["type"] == "choice" else None


def choice_values(f):
    if f["constants"]:
        return [snake_upper_to_camel(c) for c in f["constants"]]
    return f["ios_cases"]


def dart_type(f, enums):
    if f["type"] == "choice":
        return enums[tuple(choice_values(f))]
    return DART_TYPES[f["type"]]


def write_dart(fields, version_android, version_ios):
    # One Dart enum per distinct set of values.
    enums = {}
    enum_defs = []
    preferred = {
        ("en", "es", "my", "ar"): "IdmLanguage", ("front", "back"): "IdmCameraFacing",
        ("landscape", "portrait"): "IdmCameraOrientation", ("vertical", "horizontal", "dynamic"): "IdmIdCaptureOrientation",
        ("manualCapture", "autoCapture", "exit"): "IdmWrongDocumentTypeHandlingMode",
        ("top", "bottom", "center"): "IdmLabelGravity", ("start", "end"): "IdmCancelButtonGravity",
    }
    for f in fields:
        if f["type"] != "choice":
            continue
        vals = tuple(choice_values(f))
        if vals not in enums:
            name = preferred.get(vals) or enum_name(f)
            enums[vals] = name
            enum_defs.append((name, vals))

    out = []
    w = out.append
    w("// GENERATED by tool/generate_sdk_settings.py from the Android SDK "
      f"{version_android} and the iOS SDK {version_ios}.")
    w("// Do not edit by hand: change the script and run it again.")
    w("")
    w("// ignore_for_file: constant_identifier_names")
    w("")
    w("import 'idm_options.dart';")
    w("import 'src/idm_settings_core.dart';")
    w("")
    w("export 'src/idm_settings_core.dart' show IdmFont, IdmSettingField, IdmSettingType;")
    w("")
    for name, vals in enum_defs:
        w(f"enum {name} {{ {', '.join(vals)} }}")
        w("")

    groups = ["general", "idCapture", *[f"idCapture.{s}" for s in SUBGROUPS],
              "selfieCapture", *[f"selfieCapture.{s}" for s in SUBGROUPS],
              "nfcCapture", *[f"nfcCapture.{s}" for s in SUBGROUPS if s != "captureOptions"]]
    children = {
        "general": [("idCapture", "idCapture"), ("selfieCapture", "selfieCapture"), ("nfcCapture", "nfcCapture")],
        "idCapture": [(s, f"idCapture.{s}") for s in SUBGROUPS],
        "selfieCapture": [(s, f"selfieCapture.{s}") for s in SUBGROUPS],
        "nfcCapture": [(s, f"nfcCapture.{s}") for s in SUBGROUPS if s != "captureOptions"],
    }
    by_group = {g: [f for f in fields if f["group"] == g] for g in groups}

    for g in groups:
        cls, title = CLASSES[g]
        own = by_group[g]
        kids = children.get(g, [])
        doc = {
            "general": "SDK settings for both platforms, in the format of the IDentity 2.0 app's\n"
                       "/// SDK customization screens. Every field is optional: a null field keeps the\n"
                       "/// SDK default (or the value given at initialization).\n///\n"
                       "/// Pass [toSdkCustomization] as a service call's `sdkCustomization`. The plugin\n"
                       "/// turns each setting into the Android or iOS SDK's own setting; a setting one\n"
                       "/// platform does not have is ignored there (see [fields]).",
        }.get(g, f"{title} settings, see [IdmSdkSettings].")
        w(f"/// {doc}")
        w(f"class {cls} {{")
        params = [f"this.{f['key']}" for f in own] + [f"this.{k}" for k, _ in kids]
        w(f"  const {cls}({{{', '.join(params)}}});" if params else f"  const {cls}();")
        w("")
        for f in own:
            plat = "Android and iOS" if f["android"] or f["android_size"] else "iOS only"
            if not f["ios"]:
                plat = "Android only"
            w(f"  /// {plat}.")
            w(f"  final {dart_type(f, enums)}? {f['key']};")
        for k, sub in kids:
            w(f"  final {CLASSES[sub][0]}? {k};")
        w("")
        # toJson
        w("  Map<String, Object> toJson() => idmCompact({")
        for f in own:
            if f["type"] == "choice":
                w(f"        '{f['key']}': {f['key']}?.name,")
            elif f["type"] == "font":
                w(f"        '{f['key']}': {f['key']}?.toJson(),")
            else:
                w(f"        '{f['key']}': {f['key']},")
        for k, sub in kids:
            w(f"        '{k}': {k}?.toJson(),")
        w("      });")
        w("")
        # fromJson
        w(f"  factory {cls}.fromJson(Map<String, dynamic> json) => {cls}(")
        for f in own:
            k = f["key"]
            t = f["type"]
            if t == "choice":
                en = dart_type(f, enums)
                w(f"        {k}: _choice({en}.values, json['{k}']),")
            elif t == "font":
                w(f"        {k}: IdmFont.fromJson(json['{k}']),")
            elif t == "decimal":
                w(f"        {k}: (json['{k}'] as num?)?.toDouble(),")
            elif t == "integer":
                w(f"        {k}: (json['{k}'] as num?)?.toInt(),")
            elif t == "imageList":
                w(f"        {k}: (json['{k}'] as List?)?.cast<String>(),")
            elif t == "boolean":
                w(f"        {k}: json['{k}'] as bool?,")
            else:
                w(f"        {k}: json['{k}'] as String?,")
        for k, sub in kids:
            w(f"        {k}: _group(json['{k}'], {CLASSES[sub][0]}.fromJson),")
        w("      );")
        if g == "general":
            w("")
            w("  /// Every setting, with its Android and iOS names, in screen order.")
            w("  static const List<IdmSettingField> fields = idmSdkSettingFields;")
            w("")
            w("  /// True when no setting is given.")
            w("  bool get isEmpty => toJson().isEmpty;")
            w("")
            w("  /// The Android SDK's `SDKCustomizationOptions` for these settings.")
            w("  Map<String, Object> toAndroid() => idmToAndroid(toJson(), fields);")
            w("")
            w("  /// The iOS SDK's capture settings for these settings.")
            w("  Map<String, Object> toIos() => idmToIos(toJson(), fields);")
            w("")
            w("  /// These settings for a service call's `sdkCustomization`, or null when")
            w("  /// nothing is set. Platform settings in [extra] are merged in and win.")
            w("  IdmSdkCustomization? toSdkCustomization({IdmSdkCustomization? extra}) {")
            w("    final android = idmMerge(toAndroid(), extra?.android);")
            w("    final ios = idmMerge(toIos(), extra?.ios);")
            w("    if (android.isEmpty && ios.isEmpty) return null;")
            w("    return IdmSdkCustomization(")
            w("      android: android.isEmpty ? null : android,")
            w("      ios: ios.isEmpty ? null : ios,")
            w("    );")
            w("  }")
        w("}")
        w("")

    w("T? _choice<T extends Enum>(List<T> values, Object? name) =>")
    w("    values.where((v) => v.name == name).firstOrNull;")
    w("")
    w("T? _group<T>(Object? json, T Function(Map<String, dynamic>) fromJson) =>")
    w("    json is Map ? fromJson(Map<String, dynamic>.from(json)) : null;")
    w("")

    def q(lst):
        return "[" + ", ".join(f"'{x}'" for x in lst) + "]"

    w("/// Every setting of [IdmSdkSettings], with its Android and iOS names.")
    w("const List<IdmSettingField> idmSdkSettingFields = [")
    for g in groups:
        for f in by_group[g]:
            path = g.split(".") if g != "general" else []
            args = [f"path: {q(path + [f['key']])}", f"type: IdmSettingType.{f['type']}"]
            if f["android"]:
                args.append(f"android: {q(f['android'])}")
            if f["android_size"]:
                args.append(f"androidSize: {q(f['android_size'])}")
            if f["ios"]:
                args.append("ios: [" + ", ".join(q(t.split(".")) for t in f["ios"]) + "]")
            if f["type"] == "choice":
                vals = choice_values(f)
                args.append(f"choices: {q(vals)}")
                if f["constants"]:
                    args.append("androidChoices: {" + ", ".join(
                        f"'{snake_upper_to_camel(c)}': '{c}'" for c in f["constants"]) + "}")
                if f["ios"]:
                    cases = f["ios_cases"] or []
                    pairs = [(v, v.lower()) for v in vals if v.lower() in cases]
                    args.append("iosChoices: {" + ", ".join(f"'{a}': '{b}'" for a, b in pairs) + "}")
            if f.get("ios_scale"):
                args.append(f"iosScale: {f['ios_scale']}")
            w(f"  IdmSettingField({', '.join(args)}),")
    w("];")
    open(DART_OUT, "w").write("\n".join(out) + "\n")
    return enums


# --- Android test ----------------------------------------------------------------

def write_android_test(fields):
    """A JVM test that applies every Android setting and fails on any skipped."""
    data = {}

    def put(path, value):
        cur = data
        for p in path[:-1]:
            cur = cur.setdefault(p, {})
        cur[path[-1]] = value

    sample = {"boolean": True, "integer": 1, "decimal": 0.5, "text": "x", "color": "#123456",
              "image": 1, "imageList": [1]}
    for f in fields:
        if f["android"] and f["type"] == "choice":
            put(f["android"], f["constants"][-1])
        elif f["type"] == "font":
            if f["android"]:
                put(f["android"], 1)
            if f["android_size"]:
                put(f["android_size"], 12)
        elif f["android"]:
            put(f["android"], sample[f["type"]])
    count = sum(1 for f in fields if f["android"] or f["android_size"])
    payload = json.dumps(data, separators=(",", ":"))
    # Split before escaping, so no escape sequence is cut in two.
    chunks = [payload[i:i + 100] for i in range(0, len(payload), 100)]
    body = "\n                + ".join(
        '"' + c.replace("\\", "\\\\").replace('"', '\\"') + '"' for c in chunks)
    open(TEST_OUT, "w").write(f"""// GENERATED by tool/generate_sdk_settings.py. Do not edit by hand.
package com.idmission.newsdkflutter.flutter_plugin_identity_sdk;

import static org.junit.Assert.assertEquals;
import static org.junit.Assert.assertNotNull;

import com.idmission.sdk2.client.model.SDKCustomizationOptions;

import org.junit.Test;

import java.util.ArrayList;

/**
 * Applies every Android setting of the Dart IdmSdkSettings class ({count}
 * settings) to the real SDK classes and fails if any name is unknown or any
 * value cannot be set.
 */
public class IdmSdkSettingsAndroidTest {{
    private static final String ALL_SETTINGS =
                {body};

    @Test
    public void everySettingReachesTheSdk() {{
        IdmOptionsMapper.problems.clear();
        SDKCustomizationOptions options = IdmOptionsMapper.buildCustomization(null, ALL_SETTINGS);
        assertNotNull(options);
        assertEquals(new ArrayList<String>(), IdmOptionsMapper.problems);
    }}
}}
""")
    return count


def main():
    aar, version = (sys.argv[1], "custom") if len(sys.argv) > 1 else find_aar()
    android = Android(aar)
    ios = load_ios()
    ios_version = re.search(r"from IDentityMediumSDK2.0 ([0-9.]+)", open(SWIFT).read())
    fields = build(android, ios)
    write_dart(fields, version, ios_version.group(1) if ios_version else "?")
    tested = write_android_test(fields)
    both = sum(1 for f in fields if (f["android"] or f["android_size"]) and f["ios"])
    a_only = sum(1 for f in fields if (f["android"] or f["android_size"]) and not f["ios"])
    i_only = sum(1 for f in fields if not (f["android"] or f["android_size"]))
    print(f"{len(fields)} settings: {both} on both platforms, {a_only} Android only, {i_only} iOS only")
    print(f"Wrote {os.path.relpath(DART_OUT, ROOT)} and {os.path.relpath(TEST_OUT, ROOT)} ({tested} Android settings tested)")


if __name__ == "__main__":
    main()
