import Foundation
import simd

/// Everything about where the object is right now: how it has been turned, zoomed and animated.
/// This changes every frame, so SwiftUI does not observe it.
nonisolated struct Pose {
    static let zoomRange: ClosedRange<Float> = 0.5...2.2

    /// How the object has been turned by hand, starting from the mockup's three-quarter view.
    var view = simd_quatf(angle: 0.38, axis: [1, 0, 0]) * simd_quatf(angle: 0.52, axis: [0, 1, 0])
    var zoom: Float = 1 {
        didSet { zoom = min(max(zoom, Self.zoomRange.lowerBound), Self.zoomRange.upperBound) }
    }

    /// How the tesseract has been rolled through 4D by hand.
    private var hand4D = matrix_identity_float4x4
    private var planeAngles: [Tesseract.Plane: Double] = [:]

    private var clock = 0.0
    private var spin = 0.0
    private var tumble = 0.0

    /// Moves the animation forward. Motions stack, and speed affects all of them.
    mutating func advance(by seconds: Double, settings: Settings) {
        let step = seconds * settings.speed
        clock += step
        if settings.motions.contains(.spin) { spin += step * 0.9 }
        if settings.motions.contains(.tumble) { tumble += step * 0.7 }
        if settings.shape == .tesseract {
            for (plane, rate) in settings.turning.rates { planeAngles[plane, default: 0] += rate * step }
        }
    }

    /// The hand-turned view with spin and tumble added on top.
    var orientation: simd_quatf {
        view
            * simd_quatf(angle: Float(tumble), axis: [1, 0, 0])
            * simd_quatf(angle: Float(spin), axis: [0, 1, 0])
            * simd_quatf(angle: Float(tumble * 0.6), axis: [0, 0, 1])
    }

    /// The automatic 4D rotation with the hand-made one added on top.
    var rotation4D: simd_float4x4 {
        Tesseract.Plane.allCases.reduce(hand4D) { rotation, plane in
            let angle = planeAngles[plane, default: 0].truncatingRemainder(dividingBy: 2 * .pi)
            return rotation * Tesseract.rotation(in: plane, by: Float(angle))
        }
    }

    func height(_ settings: Settings) -> Float {
        settings.motions.contains(.bounce) ? Float(abs(sin(clock * 2.6)) * 0.7 - 0.35) : 0
    }

    func scale(_ settings: Settings) -> Float {
        settings.motions.contains(.breathe) ? Float(1 + 0.16 * sin(clock * 2)) : 1
    }

    /// How far the key light has swung around the object.
    func lightAngle(_ settings: Settings) -> Float {
        settings.motions.contains(.light) ? Float((clock * 1.4).truncatingRemainder(dividingBy: 2 * .pi)) : 0
    }

    /// Turns the object in 3D as if a ball were rolling under the finger.
    /// `drag` is in points, with y pointing down the screen.
    mutating func roll(_ drag: SIMD2<Float>) {
        let distance = length(drag)
        guard distance > 0 else { return }
        let axis = SIMD3(drag.y, drag.x, 0) / distance
        view = (simd_quatf(angle: distance / 150, axis: axis) * view).normalized
    }
    /// Rolls the tesseract in the plane made by the drag direction and the w axis.
    mutating func roll4D(_ drag: SIMD2<Float>) {
        let distance = length(drag)
        guard distance > 0 else { return }
        // The drag happens on screen, so turn it into the object's own directions first.
        let direction = orientation.inverse.act(SIMD3(drag.x, -drag.y, 0) / distance)
        hand4D = Tesseract.orthonormalized(Tesseract.roll(toward: direction, by: distance / 150) * hand4D)
    }
}
