import CoreGraphics
import Foundation
import simd

/// The colors that show depth in w: the chosen color when near, a shifted hue when far.
///
/// `PhysicallyBasedMaterial` ignores vertex colors, so each vertex keeps its w in its U texture
/// coordinate and looks its color up in this small image.
nonisolated enum DepthGradient {
    /// Leaves a margin at both ends, so the nearest and farthest points can't blend into each other.
    static func u(nearness: Float) -> Float { 0.02 + 0.96 * nearness }

    static func image(near hex: Int) -> CGImage? {
        let chosen = SIMD3(Float(hex >> 16 & 0xFF), Float(hex >> 8 & 0xFF), Float(hex & 0xFF)) / 255
        let near = chosen.map(toLinear), far = shiftedHue(of: chosen).map(toLinear)
        let width = 256, height = 4
        let row = (0..<width).map { x -> SIMD4<UInt8> in
            let nearness = min(max(((Float(x) + 0.5) / Float(width) - 0.02) / 0.96, 0), 1)
            let color = simd_mix(far, near, SIMD3(repeating: nearness)).map(toSRGB) * 255
            return SIMD4(UInt8(color.x.rounded()), UInt8(color.y.rounded()), UInt8(color.z.rounded()), 255)
        }
        return .make(pixels: Array(repeating: row, count: height).flatMap(\.self), width: width, height: height)
    }

    /// Goes a little over a third of the way around the color wheel, and makes grays vivid.
    private static func shiftedHue(of color: SIMD3<Float>) -> SIMD3<Float> {
        let high = color.max(), low = color.min(), range = high - low
        var hue: Float = 0, saturation: Float = 0
        if range > 0 {
            saturation = range / (1 - abs(high + low - 1))
            switch high {
            case color.x: hue = (color.y - color.z) / range + (color.y < color.z ? 6 : 0)
            case color.y: hue = (color.z - color.x) / range + 2
            default: hue = (color.x - color.y) / range + 4
            }
        }
        let shifted = (hue / 6 + 0.36).truncatingRemainder(dividingBy: 1)
        // HSL to RGB at a lightness of one half.
        let vivid = max(saturation, 0.75)
        return SIMD3<Float>(0, 4, 2).map { offset in
            let k = (offset + shifted * 6).truncatingRemainder(dividingBy: 6)
            return 0.5 + vivid * (min(max(abs(k - 3) - 1, 0), 1) - 0.5)
        }
    }

    private static func toLinear(_ value: Float) -> Float {
        value <= 0.04045 ? value / 12.92 : pow((value + 0.055) / 1.055, 2.4)
    }

    private static func toSRGB(_ value: Float) -> Float {
        value <= 0.0031308 ? value * 12.92 : 1.055 * pow(value, 1 / 2.4) - 0.055
    }
}

nonisolated private extension SIMD3<Float> {
    func map(_ transform: (Float) -> Float) -> Self { [transform(x), transform(y), transform(z)] }
}
