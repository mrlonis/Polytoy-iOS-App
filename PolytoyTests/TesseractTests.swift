import simd
import Testing
@testable import Polytoy

struct TesseractTests {
    @Test func countsAndEdgeLengths() {
        #expect(Set(Tesseract.corners).count == 16)
        #expect(Tesseract.edges.count == 32)
        #expect(Set(Tesseract.edges.map { Set([$0.0, $0.1]) }).count == 32)
        #expect(Tesseract.faces.count == 24)
        #expect(Set(Tesseract.faces.map(Set.init)).count == 24)
        for (a, b) in Tesseract.edges {
            #expect(distance(Tesseract.corners[a], Tesseract.corners[b]) == 2)
        }
        for face in Tesseract.faces {
            for side in 0..<4 {
                #expect(distance(Tesseract.corners[face[side]], Tesseract.corners[face[(side + 1) % 4]]) == 2)
            }
        }
    }

    @Test func planeRotationTurnsTheFirstAxisTowardTheSecond() {
        for plane in Tesseract.Plane.allCases {
            let (a, b) = plane.axes
            var from = SIMD4<Float>.zero, to = SIMD4<Float>.zero
            from[a] = 1
            to[b] = 1
            #expect(distance(Tesseract.rotation(in: plane, by: .pi / 2) * from, to) < 1e-5)
        }
    }

    @Test func rollBringsTheNearSideTowardTheDrag() {
        let direction = normalize(SIMD3<Float>(1, 2, -1))
        let rolled = Tesseract.roll(toward: direction, by: 0.1) * SIMD4<Float>(0, 0, 0, 1)
        #expect(distance(rolled, SIMD4(direction * sin(0.1), cos(0.1))) < 1e-5)
    }

    @Test func manySmallRotationsKeepTheShapeRigid() {
        var pose = Pose()
        var random = SplitMix(state: 4)
        for _ in 0..<20_000 {
            pose.roll4D([.random(in: -4...4, using: &random), .random(in: -4...4, using: &random)])
        }
        let turned = Tesseract.corners.map { pose.rotation4D * $0 }
        for corner in turned { #expect(abs(length(corner) - 2) < 1e-4) }
        for (a, b) in Tesseract.edges { #expect(abs(distance(turned[a], turned[b]) - 2) < 1e-4) }
    }

    @Test(arguments: [2.35, 2.6, 3, 4.2, 6] as [Float])
    func projectionAlwaysFits(depth: Float) {
        var random = SplitMix(state: UInt64(depth * 100))
        for _ in 0..<500 {
            var rotation = matrix_identity_float4x4
            for plane in Tesseract.Plane.allCases {
                rotation *= Tesseract.rotation(in: plane, by: .random(in: 0...(2 * .pi), using: &random))
            }
            let corners = Tesseract.project(rotatedBy: rotation, depth: depth)
            #expect(corners.allSatisfy { length($0.position) <= Tesseract.fitRadius + 1e-3 })
            #expect(corners.allSatisfy { $0.scale > 0 && (0...1).contains($0.nearness) })
        }
    }
}

/// A small repeatable random number generator, so a failure can be reproduced.
struct SplitMix: RandomNumberGenerator {
    var state: UInt64

    mutating func next() -> UInt64 {
        state &+= 0x9E37_79B9_7F4A_7C15
        var z = state
        z = (z ^ (z >> 30)) &* 0xBF58_476D_1CE4_E5B9
        z = (z ^ (z >> 27)) &* 0x94D0_49BB_1331_11EB
        return z ^ (z >> 31)
    }
}
