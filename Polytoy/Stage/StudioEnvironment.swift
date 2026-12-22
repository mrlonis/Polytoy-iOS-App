import CoreGraphics
import Foundation
import RealityKit
import simd

/// A little studio of glowing panels in a dark room. It is never seen directly:
/// it lights the object and gives metal something to reflect.
enum StudioEnvironment {
    private struct Panel {
        let center: SIMD3<Float>
        let size: SIMD2<Float>
        /// Linear RGB. Values above 1 are what make the highlights glow.
        let light: SIMD3<Float>
    }

    private static let room = SIMD3<Float>(0.043, 0.090, 0.090)
    private static let panels = [
        Panel(center: [0, 9, 0], size: [9, 9], light: [5, 5, 5]),
        Panel(center: [-9, 2, 3], size: [5, 9], light: [1.49, 2.73, 2.73]),
        Panel(center: [9, 1, -3], size: [4, 9], light: [2.5, 1.20, 2.13]),
        Panel(center: [0, 0, 9], size: [8, 3], light: [1.6, 1.6, 1.6]),
    ]

    static func load() async throws -> EnvironmentResource {
        guard let image = drawEquirectangular(width: 512, height: 256) else {
            throw CocoaError(.featureUnsupported)
        }
        return try await EnvironmentResource(equirectangular: image)
    }

    /// Traces one ray per pixel out from the center of the room.
    private static func drawEquirectangular(width: Int, height: Int) -> CGImage? {
        var pixels = [SIMD4<Float>](repeating: .one, count: width * height)
        for y in 0..<height {
            let down = (Float(y) + 0.5) / Float(height) * .pi
            for x in 0..<width {
                let around = ((Float(x) + 0.5) / Float(width) * 2 - 1) * .pi
                let ray = SIMD3(sin(down) * sin(around), cos(down), -sin(down) * cos(around))
                pixels[y * width + x] = SIMD4(light(along: ray), 1)
            }
        }

        let data = pixels.withUnsafeBytes { Data($0) }
        let format = CGImageAlphaInfo.noneSkipLast.rawValue
            | CGBitmapInfo.floatComponents.rawValue
            | CGBitmapInfo.byteOrder32Little.rawValue
        guard let provider = CGDataProvider(data: data as CFData),
              let space = CGColorSpace(name: CGColorSpace.extendedLinearSRGB) else { return nil }
        return CGImage(
            width: width, height: height,
            bitsPerComponent: 32, bitsPerPixel: 128, bytesPerRow: width * 16,
            space: space, bitmapInfo: CGBitmapInfo(rawValue: format),
            provider: provider, decode: nil, shouldInterpolate: true, intent: .defaultIntent
        )
    }

    private static func light(along ray: SIMD3<Float>) -> SIMD3<Float> {
        for panel in panels {
            let normal = -normalize(panel.center)
            let facing = dot(ray, normal)
            guard facing < 0 else { continue }
            let up: SIMD3<Float> = abs(normal.y) > 0.99 ? [0, 0, 1] : [0, 1, 0]
            let right = normalize(cross(up, normal))
            let hit = ray * (dot(panel.center, normal) / facing) - panel.center
            if abs(dot(hit, right)) < panel.size.x / 2,
               abs(dot(hit, cross(normal, right))) < panel.size.y / 2 {
                return panel.light
            }
        }
        return room
    }
}
