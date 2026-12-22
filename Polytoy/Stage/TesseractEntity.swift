import Metal
import RealityKit
import UIKit
import simd

/// Draws the tesseract. The meshes are allocated once and their vertices rewritten every frame.
@MainActor
final class TesseractEntity {
    let root = Entity()

    private let tubes: Part
    private let balls: Part
    private let faces: Part

    private let gradient: TextureResource
    private let gradientSampler: MaterialParameters.Texture.Sampler
    private let glow: UnlitMaterial.Program
    private var shownColor: Int?
    private var drawn: (rotation: simd_float4x4, depth: Float, hasPattern: Bool)?

    init(studio: Entity) async throws {
        tubes = try Part(vertexCount: Tesseract.edges.count * Self.sides * 2, indices: Self.tubeIndices)
        balls = try Part(vertexCount: 16 * Self.ball.directions.count, indices: Self.ballIndices)
        faces = try Part(vertexCount: Tesseract.faces.count * 4, indices: Self.faceIndices)

        guard let image = DepthGradient.image(near: Swatch.teal.hex) else { throw CocoaError(.featureUnsupported) }
        gradient = try await TextureResource(image: image, options: Self.gradientOptions)
        let clamped = MTLSamplerDescriptor()
        clamped.minFilter = .linear
        clamped.magFilter = .linear
        clamped.sAddressMode = .clampToEdge
        clamped.tAddressMode = .clampToEdge
        gradientSampler = .init(clamped)

        var glowing = UnlitMaterial.Program.Descriptor()
        glowing.blendMode = .add
        glow = await UnlitMaterial.Program(descriptor: glowing)

        // See-through parts are drawn in a fixed order, so they don't flicker as they turn.
        let group = ModelSortGroup()
        for (order, part) in [tubes, balls, faces].enumerated() {
            part.entity.components.set(ModelSortGroupComponent(group: group, order: Int32(order)))
            part.entity.components.set(ImageBasedLightReceiverComponent(imageBasedLight: studio))
            root.addChild(part.entity)
        }
    }

    // MARK: Look

    func show(_ settings: Settings, material finish: PhysicallyBasedMaterial, pattern: MaterialParameters.Texture?) {
        if shownColor != settings.color {
            if let image = DepthGradient.image(near: settings.color) {
                try? gradient.replace(withImage: image, options: Self.gradientOptions)
            }
            shownColor = settings.color
        }
        let depthColors = MaterialParameters.Texture(gradient, sampler: gradientSampler)

        var solid = finish
        solid.baseColor = .init(tint: .white, texture: depthColors)
        tubes.entity.model?.materials = [solid]
        balls.entity.model?.materials = [solid]

        // Faces glow faintly, adding light to whatever is behind them.
        var film = UnlitMaterial(program: glow)
        film.color = pattern.map { .init(tint: UIColor(hex: settings.color), texture: $0) }
            ?? .init(tint: .white, texture: depthColors)
        film.blending = .transparent(opacity: pattern == nil ? 0.045 : 0.09)
        film.faceCulling = .none
        film.writesDepth = false
        faces.entity.model?.materials = [film]
        faces.entity.isEnabled = settings.showsFaces
    }

    private static let gradientOptions = TextureResource.CreateOptions(semantic: .color, mipmapsMode: .none)

    // MARK: Shape

    func update(rotation: simd_float4x4, depth: Float, hasPattern: Bool) {
        if let drawn, drawn == (rotation, depth, hasPattern) { return }
        drawn = (rotation, depth, hasPattern)

        let corners = Tesseract.project(rotatedBy: rotation, depth: depth)
        tubes.rewrite { Self.writeTubes(corners, to: $0) }
        balls.rewrite { Self.writeBalls(corners, to: $0) }
        faces.rewrite { Self.writeFaces(corners, hasPattern: hasPattern, to: $0) }
    }

    private static func writeTubes(_ corners: [Tesseract.ProjectedCorner], to vertices: Vertices) {
        var next = 0
        for (a, b) in Tesseract.edges {
            let start = corners[a], end = corners[b]
            let direction = normalize(end.position - start.position)
            let up: SIMD3<Float> = abs(direction.y) < 0.9 ? [0, 1, 0] : [1, 0, 0]
            let across = normalize(cross(up, direction))
            let over = cross(direction, across)
            for (cosine, sine) in circle {
                let normal = across * cosine + over * sine
                for corner in [start, end] {
                    vertices[next] = Vertex(
                        position: corner.position + normal * corner.scale * 0.05,
                        normal: normal,
                        uv: [DepthGradient.u(nearness: corner.nearness), 0.5]
                    )
                    next += 1
                }
            }
        }
    }

    private static func writeBalls(_ corners: [Tesseract.ProjectedCorner], to vertices: Vertices) {
        var next = 0
        for corner in corners {
            let radius = corner.scale * 0.085
            let uv = SIMD2(DepthGradient.u(nearness: corner.nearness), 0.5)
            for direction in ball.directions {
                vertices[next] = Vertex(position: corner.position + direction * radius, normal: direction, uv: uv)
                next += 1
            }
        }
    }

    private static func writeFaces(
        _ corners: [Tesseract.ProjectedCorner], hasPattern: Bool, to vertices: Vertices
    ) {
        let square: [SIMD2<Float>] = [[0, 0], [1, 0], [1, 1], [0, 1]]
        var next = 0
        for face in Tesseract.faces {
            for (index, uv) in zip(face, square) {
                let corner = corners[index]
                vertices[next] = Vertex(
                    position: corner.position,
                    normal: [0, 0, 1], // Unlit, so never used.
                    uv: hasPattern ? uv : [DepthGradient.u(nearness: corner.nearness), 0.5]
                )
                next += 1
            }
        }
    }

    // MARK: Fixed templates

    private static let sides = 10
    private static let circle: [(Float, Float)] = (0..<sides).map { side in
        let angle = Float(side) / Float(sides) * 2 * .pi
        return (cos(angle), sin(angle))
    }

    private static let tubeIndices: [UInt32] = Tesseract.edges.indices.flatMap { edge in
        (0..<sides).flatMap { side -> [UInt32] in
            let first = edge * sides * 2
            let a = UInt32(first + side * 2), b = UInt32(first + (side + 1) % sides * 2)
            return [a, b, a + 1, b, b + 1, a + 1]
        }
    }

    private static let faceIndices: [UInt32] = Tesseract.faces.indices.flatMap { face -> [UInt32] in
        let first = UInt32(face * 4)
        return [first, first + 1, first + 2, first, first + 2, first + 3]
    }

    /// A small unit sphere, copied to each corner.
    private static let ball: (directions: [SIMD3<Float>], indices: [UInt32]) = {
        let around = 16, down = 12
        var directions: [SIMD3<Float>] = [], indices: [UInt32] = []
        for row in 0...down {
            let theta = Float(row) / Float(down) * .pi
            for column in 0...around {
                let phi = Float(column) / Float(around) * 2 * .pi
                directions.append([sin(theta) * sin(phi), cos(theta), sin(theta) * cos(phi)])
                if row < down, column < around {
                    let a = UInt32(row * (around + 1) + column), b = a + UInt32(around + 1)
                    indices += [a, b, a + 1, a + 1, b, b + 1]
                }
            }
        }
        return (directions, indices)
    }()

    private static let ballIndices: [UInt32] = (0..<16).flatMap { corner in
        ball.indices.map { $0 + UInt32(corner * ball.directions.count) }
    }
}

// MARK: - Meshes

private struct Vertex {
    var position: SIMD3<Float>
    var normal: SIMD3<Float>
    var uv: SIMD2<Float>
}

private typealias Vertices = UnsafeMutableBufferPointer<Vertex>

/// One entity with a mesh whose vertices can be rewritten in place.
@MainActor
private struct Part {
    let entity: ModelEntity
    private let mesh: LowLevelMesh

    init(vertexCount: Int, indices: [UInt32]) throws {
        mesh = try LowLevelMesh(descriptor: .init(
            vertexCapacity: vertexCount,
            vertexAttributes: [
                .init(semantic: .position, format: .float3, offset: MemoryLayout<Vertex>.offset(of: \.position)!),
                .init(semantic: .normal, format: .float3, offset: MemoryLayout<Vertex>.offset(of: \.normal)!),
                .init(semantic: .uv0, format: .float2, offset: MemoryLayout<Vertex>.offset(of: \.uv)!),
            ],
            vertexLayouts: [.init(bufferIndex: 0, bufferStride: MemoryLayout<Vertex>.stride)],
            indexCapacity: indices.count
        ))
        mesh.withUnsafeMutableIndices { $0.copyBytes(from: indices.withUnsafeBytes { Array($0) }) }
        // Generous fixed bounds, so the mesh is never culled as it moves.
        mesh.parts.replaceAll([
            .init(indexCount: indices.count, bounds: BoundingBox(min: [-3, -3, -3], max: [3, 3, 3])),
        ])
        entity = ModelEntity(mesh: try MeshResource(from: mesh), materials: [])
    }

    func rewrite(_ write: (Vertices) -> Void) {
        mesh.replaceUnsafeMutableBytes(bufferIndex: 0) { write($0.bindMemory(to: Vertex.self)) }
    }
}
