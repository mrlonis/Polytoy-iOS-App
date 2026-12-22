import RealityKit
import simd

/// The ordinary 3D shapes, at the mockup's sizes.
enum SolidMeshes {
    /// Returns nil for the tesseract, which is redrawn every frame by `TesseractEntity`.
    static func make(_ shape: ToyShape) throws -> MeshResource? {
        switch shape {
        case .tesseract: nil
        case .cube: .generateBox(size: 1.7)
        case .sphere: .generateSphere(radius: 1.2)
        case .diamond: try flatShaded(diamondFaces)
        case .tetrahedron: try flatShaded(tetrahedronFaces)
        case .torus: try torus(radius: 0.95, thickness: 0.4)
        }
    }

    // MARK: Diamond and tetrahedron

    private typealias Triangle = (SIMD3<Float>, SIMD3<Float>, SIMD3<Float>)

    /// An octahedron, stretched upward. Each face lists its two base corners, then its tip.
    private static let diamondFaces: [Triangle] = {
        let side: Float = 1.15, tip: Float = 1.15 * 1.35
        let x = SIMD3<Float>(side, 0, 0), y = SIMD3<Float>(0, tip, 0), z = SIMD3<Float>(0, 0, side)
        return [
            (y, z, x), (z, -y, x), (-y, -z, x), (-z, y, x),
            (y, -z, -x), (-z, -y, -x), (-y, z, -x), (z, y, -x),
        ]
    }()

    private static let tetrahedronFaces: [Triangle] = {
        let s = 1.5 / Float(3).squareRoot()
        let a = SIMD3<Float>(s, s, s), b = SIMD3<Float>(-s, -s, s)
        let c = SIMD3<Float>(-s, s, -s), d = SIMD3<Float>(s, -s, -s)
        return [(b, a, c), (d, c, a), (d, a, b), (d, b, c)]
    }()

    /// Gives every face its own three corners, so each one shades as a flat facet.
    private static func flatShaded(_ triangles: [Triangle]) throws -> MeshResource {
        var positions: [SIMD3<Float>] = [], normals: [SIMD3<Float>] = []
        var tangents: [SIMD3<Float>] = [], bitangents: [SIMD3<Float>] = []
        var uvs: [SIMD2<Float>] = []
        for (a, b, c) in triangles {
            let normal = normalize(cross(b - a, c - a)), tangent = normalize(b - a)
            positions += [a, b, c]
            normals += [normal, normal, normal]
            tangents += [tangent, tangent, tangent]
            bitangents += Array(repeating: cross(normal, tangent), count: 3)
            uvs += [[0, 0], [1, 0], [0.5, 1]]
        }
        var mesh = MeshDescriptor()
        mesh.positions = .init(positions)
        mesh.normals = .init(normals)
        mesh.tangents = .init(tangents)
        mesh.bitangents = .init(bitangents)
        mesh.textureCoordinates = .init(uvs)
        mesh.primitives = .triangles(Array(0..<UInt32(positions.count)))
        return try .generate(from: [mesh])
    }

    // MARK: Torus

    private static func torus(radius: Float, thickness: Float) throws -> MeshResource {
        let around = 96, across = 40
        var positions: [SIMD3<Float>] = [], normals: [SIMD3<Float>] = []
        var tangents: [SIMD3<Float>] = [], bitangents: [SIMD3<Float>] = []
        var uvs: [SIMD2<Float>] = []
        var triangles: [UInt32] = []
        for j in 0...across {
            let v = Float(j) / Float(across), phi = v * 2 * .pi
            for i in 0...around {
                let u = Float(i) / Float(around), theta = u * 2 * .pi
                let outward = SIMD3(cos(theta), sin(theta), 0)
                let normal = outward * cos(phi) + SIMD3(0, 0, sin(phi))
                let tangent = SIMD3(-sin(theta), cos(theta), 0)
                positions.append(outward * radius + normal * thickness)
                normals.append(normal)
                tangents.append(tangent)
                bitangents.append(cross(normal, tangent))
                uvs.append([u, v])
                if i < around, j < across {
                    let a = UInt32(j * (around + 1) + i), b = a + 1
                    let d = a + UInt32(around + 1), c = d + 1
                    triangles += [a, b, c, a, c, d]
                }
            }
        }
        var mesh = MeshDescriptor()
        mesh.positions = .init(positions)
        mesh.normals = .init(normals)
        mesh.tangents = .init(tangents)
        mesh.bitangents = .init(bitangents)
        mesh.textureCoordinates = .init(uvs)
        mesh.primitives = .triangles(triangles)
        return try .generate(from: [mesh])
    }

    // MARK: Diamond edges

    /// Thin dark lines along the diamond's twelve edges, which keep its facets readable.
    static func diamondEdges() throws -> MeshResource {
        var positions: [SIMD3<Float>] = []
        var triangles: [UInt32] = []
        for (a, b, c) in diamondFaces {
            for (start, end) in [(a, b), (b, c), (c, a)] where isFirstCopy(of: start, end) {
                let direction = normalize(end - start)
                let side = normalize(cross(direction, normalize(start + end))) * 0.006
                let out = cross(side, direction)
                let first = UInt32(positions.count)
                for offset in [side, out, -side, -out] { positions += [start + offset, end + offset] }
                for k in 0..<UInt32(4) {
                    let p = first + k * 2, q = first + (k + 1) % 4 * 2
                    triangles += [p, q, q + 1, p, q + 1, p + 1]
                }
            }
        }
        var mesh = MeshDescriptor()
        mesh.positions = .init(positions)
        mesh.primitives = .triangles(triangles)
        return try .generate(from: [mesh])
    }

    /// Neighboring faces walk a shared edge in opposite directions, so this keeps one of the two.
    private static func isFirstCopy(of start: SIMD3<Float>, _ end: SIMD3<Float>) -> Bool {
        (start.x, start.y, start.z) < (end.x, end.y, end.z)
    }
}
