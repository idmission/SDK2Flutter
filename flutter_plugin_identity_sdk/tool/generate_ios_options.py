#!/usr/bin/env python3
"""Generates ios/Classes/IdmGeneratedOptions.swift from the iOS SDK interface.

The generated code applies the per-request options sent from Dart:
- request flags to AdditionalCustomerWFlagCommonData and the other request
  option types, and
- capture-screen customization to IDCapture, SelfieCapture, DocumentCapture,
  SignatureCapture and VoiceCapture (options, strings, colors, fonts, images,
  layout, style).

Swift cannot set a property from its name at runtime, so this code is
generated from the SDK's public interface instead of written by hand. Rerun it
after updating the IDentityMediumSDK2.0 pod:

    cd example/ios && pod install
    python3 tool/generate_ios_options.py \\
        example/ios/Pods/IDentityMediumSDK2.0/IDentityMediumSDK.xcframework/ios-arm64/IDentityMediumSDK.framework/Modules/IDentityMediumSDK.swiftmodule/arm64-apple-ios.swiftinterface

Run from the flutter_plugin_identity_sdk folder.
"""
import os
import re
import sys

MODULES = r"\b(?:AVFoundation|IDentityMediumSDK|IDCaptureMedium|SelfieCaptureMedium|Swift|UIKit|CoreFoundation|CoreGraphics|Foundation)\."

FLAG_TYPES = [
    "AdditionalCustomerWFlagCommonData",
    "AdditionalCustomerCommonData",
    "AdditionalCustomerEnrollBiometricRequestData",
    "AdditionalCustomerLiveCheckData",
]
NESTED_FLAG_TYPES = ["CustomerDataMatchConfig"]
# Filled in by the SDK during capture, not by the app.
SKIPPED_FIELDS = {"metadata"}
CAPTURES = ["IDCapture", "SelfieCapture", "DocumentCapture", "SignatureCapture", "VoiceCapture"]
GROUPS = ["options", "strings", "colors", "fonts", "images", "layout", "style"]
SIMPLE = {
    "String": "string", "Bool": "bool", "Int": "int", "Float": "float",
    "Double": "double", "CGFloat": "cgFloat", "TimeInterval": "double",
    "UIColor": "color", "UIImage": "image", "[UIImage]": "images",
}
KNOWN_ENUMS = {"AVCaptureDevice.Position": ["front", "back", "unspecified"]}


def clean(text):
    return re.sub(MODULES, "", text).strip()


def parse(path):
    """Collects public structs (stored vars, inits) and enums (cases, raw type)."""
    structs, enums, statics = {}, {}, {}
    stack, depth = [], 0
    for raw in open(path, encoding="utf-8").read().split("\n"):
        line = raw.strip()
        if line.startswith("#"):
            continue
        opened, closed = line.count("{"), line.count("}")
        decl = re.match(r"(?:@\S+\s+)*(?:public\s+|final\s+|open\s+)*(class|struct|enum|extension)\s+([\w.]+)\s*(?::\s*([^{]*))?\{", line)
        if decl:
            kind, name, inherits = decl.group(1), clean(decl.group(2)), clean(decl.group(3) or "")
            if kind == "extension" or not stack:
                qualified = name
            else:
                qualified = stack[-1][1] + "." + name
            stack.append((kind, qualified, depth))
            if kind == "struct":
                structs.setdefault(qualified, {"fields": [], "inits": []})
            elif kind == "enum":
                raw_type = inherits.split(",")[0].strip()
                enums.setdefault(qualified, {"cases": [], "raw": raw_type if raw_type in ("String", "Int") else None})
            depth += opened - closed
            continue
        if stack:
            kind, qualified, level = stack[-1]
            if depth == level + 1:
                field = re.match(r"public var (\w+): (.+?)$", line)
                static = re.match(r"public static var (\w+): (.+?)$", line)
                if kind == "struct" and field and "{" not in line:
                    structs[qualified]["fields"].append((field.group(1), clean(field.group(2))))
                if line.startswith("public init(") and qualified in structs:
                    structs[qualified]["inits"].append(clean(line))
                if kind in ("class", "extension") and static and "{" not in line:
                    statics.setdefault(qualified, []).append((static.group(1), clean(static.group(2))))
                if kind == "enum":
                    case = re.match(r"case (.+)$", line)
                    if case:
                        for c in case.group(1).split(","):
                            enums[qualified]["cases"].append(c.strip().split("(")[0].split("=")[0].strip())
        depth += opened - closed
        while stack and depth <= stack[-1][2]:
            stack.pop()
    return structs, enums, statics


def lower_first(name):
    """IDCapture -> idCapture, SelfieCapture -> selfieCapture."""
    return re.sub(r"^[A-Z]+(?=[A-Z][a-z])|^[A-Z]", lambda m: m.group(0).lower(), name)


def has_default_init(struct):
    for init in struct["inits"]:
        params = init[len("public init("):init.rindex(")")]
        if not params.strip():
            return True
        if all("=" in p for p in re.split(r",\s*(?=\w+:)", params)):
            return True
    return False


class Generator:
    def __init__(self, structs, enums, statics):
        self.structs, self.enums, self.statics = structs, enums, statics
        self.functions, self.done, self.skipped = [], set(), []

    def resolve(self, type_name, owner):
        """Finds a nested type such as `Colors` used inside `IDCapture.Options`."""
        if type_name in self.structs or type_name in self.enums or type_name in KNOWN_ENUMS:
            return type_name
        parts = owner.split(".")
        for i in range(len(parts), 0, -1):
            candidate = ".".join(parts[:i]) + "." + type_name
            if candidate in self.structs or candidate in self.enums:
                return candidate
        return type_name

    def field_code(self, owner, name, type_name):
        optional = type_name.endswith("?")
        base = self.resolve(type_name.rstrip("?"), owner)
        key = f'd["{name}"]'
        if base in SIMPLE:
            return f"if let v = IdmConvert.{SIMPLE[base]}({key}) {{ o.{name} = v }}"
        if base == "UIFont":
            return f"if let v = IdmConvert.font({key}, current: o.{name}) {{ o.{name} = v }}"
        if base in self.enums and self.enums[base]["raw"] == "String":
            return f"if let v: {base} = IdmConvert.rawEnum({key}) {{ o.{name} = v }}"
        if base in self.enums and self.enums[base]["raw"] == "Int":
            return f"if let v: {base} = IdmConvert.intEnum({key}) {{ o.{name} = v }}"
        cases = KNOWN_ENUMS.get(base) or (self.enums[base]["cases"] if base in self.enums else None)
        if cases:
            arms = " ".join(f'case "{c.lower()}": o.{name} = .{c};' for c in cases)
            return (f"if let s = IdmConvert.string({key}) {{ switch s.lowercased() {{ {arms} "
                    f'default: IdmConvert.invalid(s, key: "{name}") }} }}')
        if base in self.structs:
            self.add_struct(base)
            if optional:
                if not has_default_init(self.structs[base]):
                    self.skipped.append(f"{owner}.{name} ({type_name}): no default initializer")
                    return None
                return (f"if let m = {key} as? [String: Any] {{ var c = o.{name} ?? {base}(); "
                        f"apply(m, to: &c); o.{name} = c }}")
            return f"if let m = {key} as? [String: Any] {{ apply(m, to: &o.{name}) }}"
        self.skipped.append(f"{owner}.{name} ({type_name})")
        return None

    def add_struct(self, type_name):
        if type_name in self.done:
            return
        self.done.add(type_name)
        lines, keys = [], []
        for name, field_type in self.structs[type_name]["fields"]:
            if name in SKIPPED_FIELDS:
                continue
            code = self.field_code(type_name, name, field_type)
            if code:
                lines.append("        " + code)
                keys.append(name)
        known = ", ".join(f'"{k}"' for k in keys)
        body = "\n".join(lines)
        self.functions.append(f"""    static func apply(_ d: [String: Any], to o: inout {type_name}) {{
        IdmConvert.warnUnknownKeys(d, known: [{known}], in: "{type_name}")
{body}
    }}
""")

    def generate(self, sdk_label):
        for t in FLAG_TYPES + NESTED_FLAG_TYPES:
            self.add_struct(t)
        ui_lines, snapshot, restore = [], [], []
        for capture in CAPTURES:
            groups = [(g, t) for g, t in self.statics.get(capture, []) if g in GROUPS and t in self.structs]
            key = lower_first(capture)
            ui_lines.append(f'        if let c = d["{key}"] as? [String: Any] {{')
            ui_lines.append(f'            IdmConvert.warnUnknownKeys(c, known: [{", ".join(chr(34) + g + chr(34) for g, _ in groups)}], in: "{key}")')
            for group, struct_type in groups:
                self.add_struct(struct_type)
                ui_lines.append(f'            if let m = c["{group}"] as? [String: Any] {{ apply(m, to: &{capture}.{group}) }}')
                var = f"{key}{group[0].upper()}{group[1:]}"
                snapshot.append(f"        let {var} = {capture}.{group}")
                restore.append(f"            {capture}.{group} = {var}")
            ui_lines.append("        }")
        capture_keys = ", ".join(f'"{lower_first(c)}"' for c in CAPTURES)
        skipped = "\n".join(f"// - {s}" for s in self.skipped) or "// (none)"
        return f"""// GENERATED by tool/generate_ios_options.py from {sdk_label}.
// Do not edit by hand: rerun the script after updating the iOS SDK.
//
// Properties not mapped (unsupported types):
{skipped}

import AVFoundation
import UIKit
import IDentityMediumSDK
import SelfieCaptureMedium
import IDCaptureMedium

enum IdmGeneratedOptions {{
    /// Applies capture-screen customization, grouped by capture screen and
    /// then by options, strings, colors, fonts, images, layout or style.
    static func applyUI(_ d: [String: Any]) {{
        IdmConvert.warnUnknownKeys(d, known: [{capture_keys}], in: "sdkCustomization.ios")
{chr(10).join(ui_lines)}
    }}

    /// Saves the current capture-screen settings. Call the returned closure to
    /// put them back.
    static func snapshotUI() -> () -> Void {{
{chr(10).join(snapshot)}
        return {{
{chr(10).join(restore)}
        }}
    }}

{chr(10).join(self.functions)}}}
"""


def main():
    if len(sys.argv) != 2:
        sys.exit(__doc__)
    interface = sys.argv[1]
    structs, enums, statics = parse(interface)
    missing = [t for t in FLAG_TYPES if t not in structs] + [c for c in CAPTURES if c not in statics]
    if missing:
        sys.exit(f"Not found in {interface}: {', '.join(missing)}")
    label = "the IDentityMediumSDK interface"
    lock = os.path.join(os.path.dirname(__file__), "..", "example", "ios", "Podfile.lock")
    if os.path.exists(lock):
        match = re.search(r"IDentityMediumSDK2\.0 \(([\d.]+)\)", open(lock).read())
        if match:
            label = f"IDentityMediumSDK2.0 {match.group(1)}"
    generator = Generator(structs, enums, statics)
    swift = generator.generate(label)
    out = os.path.join(os.path.dirname(__file__), "..", "ios", "Classes", "IdmGeneratedOptions.swift")
    with open(out, "w", encoding="utf-8") as f:
        f.write(swift)
    print(f"Wrote {os.path.normpath(out)}: {len(generator.done)} types, {len(generator.skipped)} skipped properties")
    for s in generator.skipped:
        print("  skipped:", s)


if __name__ == "__main__":
    main()
