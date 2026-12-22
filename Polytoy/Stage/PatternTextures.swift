import CoreGraphics
import Foundation
import Metal
import RealityKit
import simd

/// Draws the surface patterns in code, once each, and keeps them.
@MainActor
final class PatternTextures {
    private static let size = 512
    private var patterns: [Texture: MaterialParameters.Texture] = [:]
    private var bumps: MaterialParameters.Texture?

    /// A gray pattern, to be tinted with the chosen color.
    func pattern(_ kind: Texture) throws -> MaterialParameters.Texture? {
        if let ready = patterns[kind] { return ready }
        let image: CGImage?
        switch kind {
        case .none: return nil
        case .checker: image = Self.draw(Self.checker)
        case .stripes: image = Self.draw(Self.stripes)
        case .marble: image = Self.draw(Self.marble)
        case .hammered: image = Self.grayImage(Self.hammeredHeights())
        }
        let texture = try Self.texture(from: image, semantic: .color)
        patterns[kind] = texture
        return texture
    }

    /// The dents of the hammered texture, as a normal map.
    func hammeredBumps() throws -> MaterialParameters.Texture {
        if let bumps { return bumps }
        let texture = try Self.texture(from: Self.normalMap(from: Self.hammeredHeights()), semantic: .normal)
        bumps = texture
        return texture
    }

    private static func texture(
        from image: CGImage?, semantic: TextureResource.Semantic
    ) throws -> MaterialParameters.Texture {
        guard let image else { throw CocoaError(.featureUnsupported) }
        let resource = try TextureResource(image: image, options: .init(semantic: semantic))
        return MaterialParameters.Texture(resource, sampler: sampler)
    }

    private static let sampler: MaterialParameters.Texture.Sampler = {
        let sampler = MTLSamplerDescriptor()
        sampler.minFilter = .linear
        sampler.magFilter = .linear
        sampler.mipFilter = .linear
        sampler.sAddressMode = .repeat
        sampler.tAddressMode = .repeat
        sampler.maxAnisotropy = 8
        return .init(sampler)
    }()

    // MARK: Patterns, as brightness at a point on a 256 x 256 tile

    private static func checker(x: Float, y: Float) -> Float {
        (Int(x) / 32 + Int(y) / 32).isMultiple(of: 2) ? 0.04 : 1
    }

    private static func stripes(x: Float, y: Float) -> Float {
        Int(y) % 64 < 30 ? 0.063 : 1
    }

    private static func marble(x: Float, y: Float) -> Float {
        let t = Float.pi * 2 / 256
        let wobble = 2 * sin(y * t * 3) + 1.3 * sin((x + y) * t * 4) + 0.6 * sin((x * 3 - y * 5) * t * 2)
        return (60 + 195 * pow(abs(sin(x * t * 2 + wobble)), 0.45)) / 255
    }

    private static func draw(_ pattern: (Float, Float) -> Float) -> CGImage? {
        let scale = 256 / Float(size)
        return grayImage((0..<size * size).map { index in
            pattern(Float(index % size) * scale, Float(index / size) * scale)
        })
    }

    private static func grayImage(_ brightness: [Float]) -> CGImage? {
        image(from: brightness.map { value in
            let gray = UInt8(value * 255)
            return [gray, gray, gray, 255]
        })
    }

    // MARK: Hammered

    /// A flat sheet with 170 round dents knocked into it. The dents wrap, so the tile has no seams.
    private static func hammeredHeights() -> [Float] {
        var heights = [Float](repeating: 1, count: size * size)
        var seed = 7
        func random() -> Float {
            seed = seed * 16807 % 2_147_483_647
            return Float(Double(seed) / 2_147_483_647)
        }
        let scale = Float(size) / 256
        for _ in 0..<170 {
            let center = SIMD2(random(), random()) * Float(size)
            let radius = (12 + random() * 16) * scale
            let reach = Int(radius)
            for dy in -reach...reach {
                for dx in -reach...reach {
                    let distance = length(SIMD2(Float(dx), Float(dy))) / radius
                    guard distance < 1 else { continue }
                    let x = (Int(center.x) + dx + size) % size, y = (Int(center.y) + dy + size) % size
                    heights[y * size + x] *= 1 - 0.6 * (1 - distance)
                }
            }
        }
        return heights
    }

    /// Turns slopes in the height map into directions the surface appears to face.
    private static func normalMap(from heights: [Float]) -> CGImage? {
        let strength: Float = 14
        func height(_ x: Int, _ y: Int) -> Float { heights[(y + size) % size * size + (x + size) % size] }
        var pixels: [SIMD4<UInt8>] = []
        pixels.reserveCapacity(size * size)
        for y in 0..<size {
            for x in 0..<size {
                let across = (height(x + 1, y) - height(x - 1, y)) / 2
                let up = (height(x, y - 1) - height(x, y + 1)) / 2
                let normal = normalize(SIMD3(-across * strength, -up * strength, 1))
                let encoded = (normal * 0.5 + 0.5) * 255
                pixels.append([UInt8(encoded.x), UInt8(encoded.y), UInt8(encoded.z), 255])
            }
        }
        return image(from: pixels)
    }

    private static func image(from pixels: [SIMD4<UInt8>]) -> CGImage? {
        CGImage.make(pixels: pixels, width: size, height: size)
    }
}

nonisolated extension CGImage {
    /// An opaque sRGB image from red, green, blue, unused bytes.
    static func make(pixels: [SIMD4<UInt8>], width: Int, height: Int) -> CGImage? {
        let data = pixels.withUnsafeBytes { Data($0) }
        guard let provider = CGDataProvider(data: data as CFData),
              let space = CGColorSpace(name: CGColorSpace.sRGB) else { return nil }
        return CGImage(
            width: width, height: height,
            bitsPerComponent: 8, bitsPerPixel: 32, bytesPerRow: width * 4,
            space: space, bitmapInfo: CGBitmapInfo(rawValue: CGImageAlphaInfo.noneSkipLast.rawValue),
            provider: provider, decode: nil, shouldInterpolate: true, intent: .defaultIntent
        )
    }
}
