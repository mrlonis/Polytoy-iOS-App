import simd

/// Everything about where the object is right now: how it has been turned and zoomed.
/// This changes every frame, so SwiftUI does not observe it.
nonisolated struct Pose {
    static let zoomRange: ClosedRange<Float> = 0.5...2.2

    /// How the object has been turned by hand, starting from the mockup's three-quarter view.
    var view = simd_quatf(angle: 0.38, axis: [1, 0, 0]) * simd_quatf(angle: 0.52, axis: [0, 1, 0])
    var zoom: Float = 1 {
        didSet { zoom = min(max(zoom, Self.zoomRange.lowerBound), Self.zoomRange.upperBound) }
    }

    /// Turns the object in 3D as if a ball were rolling under the finger.
    /// `drag` is in points, with y pointing down the screen.
    mutating func roll(_ drag: SIMD2<Float>) {
        let distance = length(drag)
        guard distance > 0 else { return }
        let axis = SIMD3(drag.y, drag.x, 0) / distance
        view = (simd_quatf(angle: distance / 150, axis: axis) * view).normalized
    }
}
