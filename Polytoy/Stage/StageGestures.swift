import SwiftUI

/// A pan that needs an exact number of fingers. SwiftUI has no two-finger drag.
struct FingerPan: UIGestureRecognizerRepresentable {
    let fingers: Int
    /// Called with the movement in points since the last call.
    let onDrag: (SIMD2<Float>) -> Void

    func makeCoordinator(converter: CoordinateSpaceConverter) -> SimultaneousGestures {
        SimultaneousGestures()
    }

    func makeUIGestureRecognizer(context: Context) -> UIPanGestureRecognizer {
        let pan = UIPanGestureRecognizer()
        pan.minimumNumberOfTouches = fingers
        pan.maximumNumberOfTouches = fingers
        pan.delegate = context.coordinator
        return pan
    }

    func handleUIGestureRecognizerAction(_ pan: UIPanGestureRecognizer, context: Context) {
        let moved = pan.translation(in: pan.view)
        pan.setTranslation(.zero, in: pan.view)
        guard pan.state == .changed else { return }
        onDrag([Float(moved.x), Float(moved.y)])
    }
}

/// Lets a two-finger drag and a pinch happen at the same time.
final class SimultaneousGestures: NSObject, UIGestureRecognizerDelegate {
    func gestureRecognizer(
        _ recognizer: UIGestureRecognizer,
        shouldRecognizeSimultaneouslyWith other: UIGestureRecognizer
    ) -> Bool {
        true
    }
}
