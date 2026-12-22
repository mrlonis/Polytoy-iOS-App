#if DEBUG
import Foundation

/// Debug-only starting state, for taking screenshots without tapping:
///
///     simctl launch booted com.mrlonis.Polytoy -shape torus -finish metal -texture none
///
/// - `-shape`, `-finish`, `-texture`: a case name such as `torus`, `metal` or `marble`
/// - `-color`: a swatch name such as `red`, or six hex digits
///
/// A launch that uses any of these starts from the defaults and never touches saved settings.
struct LaunchOptions {
    private static let flags = ["shape", "color", "finish", "texture"]
    private var values: [String: String] = [:]

    /// Returns nil when none of the flags are present.
    init?(_ arguments: [String]) {
        for (index, argument) in arguments.enumerated() {
            guard argument.hasPrefix("-"), Self.flags.contains(String(argument.dropFirst())) else { continue }
            let next = index + 1 < arguments.count ? arguments[index + 1] : ""
            values[String(argument.dropFirst())] = next.hasPrefix("-") ? "" : next
        }
        if values.isEmpty { return nil }
    }

    func makeModel() -> PlaygroundModel {
        var settings = Settings()
        settings.shape = choice("shape") ?? settings.shape
        settings.finish = choice("finish") ?? settings.finish
        settings.texture = choice("texture") ?? settings.texture
        settings.color = choice("color").map { (swatch: Swatch) in swatch.hex }
            ?? values["color"].flatMap { Int($0, radix: 16) }
            ?? settings.color
        return PlaygroundModel(settings: settings)
    }

    private func choice<Choice: RawRepresentable<String>>(_ flag: String) -> Choice? {
        values[flag].flatMap(Choice.init)
    }
}
#endif
