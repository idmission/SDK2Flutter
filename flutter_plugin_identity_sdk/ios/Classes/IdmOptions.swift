import Flutter
import UIKit
import IDentityMediumSDK

/// The optional per-request options sent from Dart with a service call:
/// request flags, and iOS capture-screen customization.
enum IdmRequestOptions {
    private(set) static var flags: [String: Any] = [:]
    private(set) static var ui: [String: Any] = [:]

    /// Reads the options from a service call's arguments. A call without
    /// options clears the previous call's.
    static func set(from arguments: Any?) {
        let args = arguments as? [String: Any]
        flags = args?["additionalFlags"] as? [String: Any] ?? [:]
        let customization = args?["sdkCustomization"] as? [String: Any]
        ui = customization?["ios"] as? [String: Any] ?? [:]
        print("[IdmOptions] Received: \(flags.count) request flag(s), iOS customization groups: \(ui.keys.sorted())")
        if !flags.isEmpty { print("[IdmOptions] Request flags: \(flags)") }
    }

    /// Applies this call's capture-screen customization. The SDK keeps these
    /// settings globally, so call the returned closure when the service
    /// finishes to put the previous settings back.
    static func applyUI() -> () -> Void {
        guard !ui.isEmpty else { return {} }
        let restore = IdmGeneratedOptions.snapshotUI()
        IdmGeneratedOptions.applyUI(ui)
        print("[IdmOptions] Applied iOS customization: \(ui)")
        print("[IdmOptions] Selfie: instructionScreen=\(SelfieCapture.options.enableInstructionScreen) preview=\(SelfieCapture.options.isSelfieCapturePreviewEnabled); ID: instructionScreen=\(IDCapture.options.enableInstructionScreen) preview=\(IDCapture.options.isIDCapturePreviewEnabled)")
        return restore
    }
}

/// Converts option values from the platform channel to SDK property types.
/// A value that cannot be converted is logged and skipped.
enum IdmConvert {
    static func warnUnknownKeys(_ d: [String: Any], known: Set<String>, in type: String) {
        for key in d.keys where !known.contains(key) {
            print("[IdmOptions] Not supported by this SDK version, skipped: \(type).\(key)")
        }
    }

    static func invalid(_ value: Any, key: String) {
        print("[IdmOptions] Invalid value '\(value)' for \(key), skipped")
    }

    static func string(_ v: Any?) -> String? {
        switch v {
        case let s as String: return s
        case let n as NSNumber: return n.stringValue
        default: return nil
        }
    }

    static func bool(_ v: Any?) -> Bool? {
        switch v {
        case let b as Bool: return b
        case let s as String: return ["y", "yes", "true", "1"].contains(s.lowercased())
        case let n as NSNumber: return n.boolValue
        default: return nil
        }
    }

    static func int(_ v: Any?) -> Int? { number(v)?.intValue }
    static func float(_ v: Any?) -> Float? { number(v)?.floatValue }
    static func double(_ v: Any?) -> Double? { number(v)?.doubleValue }
    static func cgFloat(_ v: Any?) -> CGFloat? { number(v).map { CGFloat($0.doubleValue) } }

    private static func number(_ v: Any?) -> NSNumber? {
        switch v {
        case let n as NSNumber: return n
        case let s as String: return Double(s).map { NSNumber(value: $0) }
        default: return nil
        }
    }

    /// Request flags: `"Y"` / `"N"` / `"F"`, or the case name (`"yes"`).
    static func rawEnum<T: RawRepresentable>(_ v: Any?) -> T? where T.RawValue == String {
        guard let s = string(v) else { return nil }
        let long = ["Y": "yes", "N": "no", "F": "forced"][s.uppercased()]
        for candidate in [s, s.uppercased(), s.lowercased(), long].compactMap({ $0 }) {
            if let value = T(rawValue: candidate) { return value }
        }
        invalid(s, key: String(describing: T.self))
        return nil
    }

    static func intEnum<T: RawRepresentable>(_ v: Any?) -> T? where T.RawValue == Int {
        guard let n = int(v), let value = T(rawValue: n) else {
            if let v = v { invalid(v, key: String(describing: T.self)) }
            return nil
        }
        return value
    }

    /// `"#RRGGBB"`, `"#AARRGGBB"`, or an ARGB integer such as Flutter's `Color.value`.
    static func color(_ v: Any?) -> UIColor? {
        var argb: UInt64
        switch v {
        case let n as NSNumber:
            argb = n.uint64Value
        case let s as String:
            let hex = s.trimmingCharacters(in: .whitespaces).replacingOccurrences(of: "#", with: "")
            guard hex.count == 6 || hex.count == 8, let parsed = UInt64(hex, radix: 16) else {
                invalid(s, key: "color")
                return nil
            }
            argb = hex.count == 6 ? 0xFF00_0000 | parsed : parsed
        default:
            return nil
        }
        return UIColor(red: CGFloat((argb >> 16) & 0xFF) / 255,
                       green: CGFloat((argb >> 8) & 0xFF) / 255,
                       blue: CGFloat(argb & 0xFF) / 255,
                       alpha: CGFloat((argb >> 24) & 0xFF) / 255)
    }

    /// A size (`18`), a font name (`"Avenir-Heavy"`), or `{name, size}`.
    static func font(_ v: Any?, current: UIFont?) -> UIFont? {
        let size = current?.pointSize ?? UIFont.systemFontSize
        switch v {
        case let n as NSNumber:
            return current?.withSize(CGFloat(n.doubleValue)) ?? .systemFont(ofSize: CGFloat(n.doubleValue))
        case let name as String:
            return UIFont(name: name, size: size) ?? { invalid(name, key: "font"); return nil }()
        case let d as [String: Any]:
            let newSize = cgFloat(d["size"]) ?? size
            if let name = d["name"] as? String {
                return UIFont(name: name, size: newSize) ?? { invalid(name, key: "font"); return nil }()
            }
            return current?.withSize(newSize) ?? .systemFont(ofSize: newSize)
        default:
            return nil
        }
    }

    /// An asset-catalog name in the app, or a Flutter asset path.
    static func image(_ v: Any?) -> UIImage? {
        guard let name = v as? String else { return nil }
        if let image = UIImage(named: name) { return image }
        let key = FlutterDartProject.lookupKey(forAsset: name)
        if let path = Bundle.main.path(forResource: key, ofType: nil), let image = UIImage(contentsOfFile: path) {
            return image
        }
        invalid(name, key: "image")
        return nil
    }

    static func images(_ v: Any?) -> [UIImage]? {
        guard let names = v as? [Any] else { return nil }
        return names.compactMap { image($0) }
    }
}
