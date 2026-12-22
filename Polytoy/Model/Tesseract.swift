import Foundation
import simd

/// The geometry of a 4D cube. Pure math, so it can be tested without drawing anything.
nonisolated enum Tesseract {
    /// Every combination of ±1 in x, y, z and w. Bit 0 of the index picks the sign of x, bit 1 of y, and so on.
    static let corners: [SIMD4<Float>] = (0..<16).map { index in
        var corner = SIMD4<Float>(repeating: -1)
        for axis in 0..<4 where index >> axis & 1 == 1 { corner[axis] = 1 }
        return corner
    }

    /// Pairs of corners that differ in exactly one coordinate.
    static let edges: [(Int, Int)] = (0..<16).flatMap { corner in
        (0..<4).filter { corner >> $0 & 1 == 0 }.map { (corner, corner | 1 << $0) }
    }

    /// Four corners each, in order around the square.
    static let faces: [[Int]] = (0..<4).flatMap { a in
        (a + 1..<4).flatMap { b in
            (0..<16).filter { $0 >> a & 1 == 0 && $0 >> b & 1 == 0 }.map { corner in
                [corner, corner | 1 << a, corner | 1 << a | 1 << b, corner | 1 << b]
            }
        }
    }

    // MARK: Rotation

    /// The planes the automatic rotation uses. In 4D, things turn in a plane rather than around an axis.
    enum Plane: CaseIterable {
        case xw, yw, zw, yz

        var axes: (Int, Int) {
            switch self {
            case .xw: (0, 3)
            case .yw: (1, 3)
            case .zw: (2, 3)
            case .yz: (1, 2)
            }
        }
    }

    static func rotation(in plane: Plane, by angle: Float) -> simd_float4x4 {
        let (a, b) = plane.axes
        var matrix = matrix_identity_float4x4
        matrix[a][a] = cos(angle)
        matrix[b][b] = cos(angle)
        matrix[a][b] = sin(angle)
        matrix[b][a] = -sin(angle)
        return matrix
    }

    /// The rolling ball, one dimension up: turns in the plane made by `direction` and the w axis.
    static func roll(toward direction: SIMD3<Float>, by angle: Float) -> simd_float4x4 {
        let n = SIMD4(direction, 0), w = SIMD4<Float>(0, 0, 0, 1)
        var matrix = matrix_identity_float4x4
        for column in 0..<4 {
            matrix[column] += (cos(angle) - 1) * (n * n[column] + w * w[column])
            matrix[column] += sin(angle) * (n * w[column] - w * n[column])
        }
        return matrix
    }

    /// Removes the rounding error that builds up when many small rotations are multiplied together.
    static func orthonormalized(_ matrix: simd_float4x4) -> simd_float4x4 {
        var result = matrix
        for column in 0..<4 {
            for earlier in 0..<column {
                result[column] -= dot(result[column], result[earlier]) * result[earlier]
            }
            result[column] = normalize(result[column])
        }
        return result
    }

    // MARK: Projection

    /// The projected shape always fits in a ball of this radius.
    static let fitRadius: Float = 1.95

    struct ProjectedCorner {
        var position: SIMD3<Float>
        /// Grows as the corner comes nearer in w. Tubes and balls are sized by it.
        var scale: Float
        /// 0 is the far end of w, 1 is the near end.
        var nearness: Float
    }

    /// Projects the corners to 3D, dividing by distance in w just as ordinary perspective divides by distance in z.
    /// `depth` must be more than 2, the distance from the center to a corner.
    static func project(rotatedBy rotation: simd_float4x4, depth: Float) -> [ProjectedCorner] {
        let fit = fitRadius * sqrt(depth * depth - 4) / (2 * depth)
        return corners.map { corner in
            let turned = rotation * corner
            let scale = depth / (depth - turned.w) * fit
            return ProjectedCorner(
                position: SIMD3(turned.x, turned.y, turned.z) * scale,
                scale: scale,
                nearness: min(max(turned.w / 2.6 + 0.5, 0), 1)
            )
        }
    }
}
