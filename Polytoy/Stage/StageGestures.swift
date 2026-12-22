import SwiftUI

/// Remembers whether two fingers are down, so the one-finger drag can hold still meanwhile.
@MainActor
final class TwoFingerGuard {
    var isActive = false
}

/// A pan that needs an exact number of fingers. SwiftUI has no two-finger drag.
struct FingerPan: UIGestureRecognizerRepresentable {
    let fingers: Int
    let twoFingers: TwoFingerGuard
    /// Called with the movement in points since the last call.
    let onDrag: (SIMD2<Float>) -> Void

    func makeCoordinator(converter: CoordinateSpaceConverter) -> TouchTracker { TouchTracker() }

    func makeUIGestureRecognizer(context: Context) -> UIPanGestureRecognizer {
        let pan = UIPanGestureRecognizer()
        pan.minimumNumberOfTouches = fingers
        pan.maximumNumberOfTouches = fingers
        pan.delegate = context.coordinator
        return pan
    }

    func handleUIGestureRecognizerAction(_ pan: UIPanGestureRecognizer, context: Context) {
        // Always start the next measurement from here, so movement that is ignored never adds up to a jump.
        let moved = pan.translation(in: pan.view)
        pan.setTranslation(.zero, in: pan.view)

        let isSteady = context.coordinator.isSteady(pan, fingers: fingers)
        if fingers == 2 {
            twoFingers.isActive = isSteady
        } else if twoFingers.isActive {
            return
        }
        if isSteady { onDrag([Float(moved.x), Float(moved.y)]) }
    }
}

/// A pinch that can run at the same time as the two-finger drag.
struct Pinch: UIGestureRecognizerRepresentable {
    let twoFingers: TwoFingerGuard
    /// Called with how much the fingers have spread since the last call. 1 means no change.
    let onPinch: (Float) -> Void

    func makeCoordinator(converter: CoordinateSpaceConverter) -> TouchTracker { TouchTracker() }

    func makeUIGestureRecognizer(context: Context) -> UIPinchGestureRecognizer {
        let pinch = UIPinchGestureRecognizer()
        pinch.delegate = context.coordinator
        return pinch
    }

    func handleUIGestureRecognizerAction(_ pinch: UIPinchGestureRecognizer, context: Context) {
        let scale = Float(pinch.scale)
        pinch.scale = 1
        twoFingers.isActive = context.coordinator.isSteady(pinch, fingers: 2)
        if twoFingers.isActive { onPinch(scale) }
    }
}

/// Lets the gestures run together, and spots the moments when a finger lands or lifts.
final class TouchTracker: NSObject, UIGestureRecognizerDelegate {
    private var lastCount = 0

    /// True when the same fingers were down last time. When one lands or lifts, the middle point
    /// between them leaps, and that must not move the object.
    func isSteady(_ recognizer: UIGestureRecognizer, fingers: Int) -> Bool {
        defer { lastCount = recognizer.numberOfTouches }
        return recognizer.state == .changed && recognizer.numberOfTouches == fingers && lastCount == fingers
    }

    func gestureRecognizer(
        _ recognizer: UIGestureRecognizer,
        shouldRecognizeSimultaneouslyWith other: UIGestureRecognizer
    ) -> Bool {
        true
    }
}
