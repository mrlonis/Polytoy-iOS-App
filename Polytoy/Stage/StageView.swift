import RealityKit
import SwiftUI

struct StageView: View {
    let model: PlaygroundModel

    @State private var scene = StageScene()
    @State private var updates: EventSubscription?
    @State private var twoFingers = TwoFingerGuard()

    var body: some View {
        RealityView { content in
            content.camera = .virtual
            do {
                try await scene.load()
            } catch {
                assertionFailure("The stage could not load: \(error)")
            }
            content.add(scene.root)
            updates = content.subscribe(to: SceneEvents.Update.self) { event in
                scene.update(model, seconds: event.deltaTime)
            }
        } placeholder: {
            ProgressView()
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .onGeometryChange(for: CGFloat.self) { $0.size.width / max($0.size.height, 1) } action: {
            scene.aspect = Float($0)
        }
        .overlay { touchSurface }
        .overlay(alignment: .top) { StageHeader(model: model) }
        .overlay(alignment: .bottomLeading) {
            Text(model.settings.shape == .tesseract
                ? "Drag to turn it in 3D. Two fingers roll it through 4D."
                : "Drag to turn it. Pinch to zoom.")
                .font(.subheadline)
                .lineLimit(1)
                .minimumScaleFactor(0.6)
                .dynamicTypeSize(...DynamicTypeSize.xxxLarge) // Any larger and it covers the object.
                .foregroundStyle(Palette.soft)
                .padding(.horizontal, 18)
                .padding(.bottom, 12)
                .allowsHitTesting(false)
                .accessibilityHidden(true) // VoiceOver gets the actions on the stage instead.
        }
        .background { StageBackground() }
    }

    private var touchSurface: some View {
        Color.clear
            .contentShape(.rect)
            .gesture(FingerPan(fingers: 1, twoFingers: twoFingers) { model.pose.roll($0) })
            .gesture(FingerPan(fingers: 2, twoFingers: twoFingers) { drag in
                if model.settings.shape == .tesseract { model.pose.roll4D(drag) }
            })
            .gesture(Pinch(twoFingers: twoFingers) { model.pose.zoom *= $0 })
            .accessibilityElement()
            .accessibilityLabel("3D stage")
            .accessibilityValue("\(model.settings.shape.name), \(model.isPlaying ? "playing" : "paused")")
            .accessibilityAddTraits(.isImage)
            .accessibilityActions {
                Button("Turn left") { model.pose.roll([-75, 0]) }
                Button("Turn right") { model.pose.roll([75, 0]) }
                Button("Turn up") { model.pose.roll([0, -75]) }
                Button("Turn down") { model.pose.roll([0, 75]) }
                if model.settings.shape == .tesseract {
                    Button("Roll through 4D") { model.pose.roll4D([75, 0]) }
                }
                Button("Zoom in") { model.pose.zoom *= 1.25 }
                Button("Zoom out") { model.pose.zoom /= 1.25 }
            }
    }
}

/// The near-black teal glow behind the object. It runs up under the status bar.
private struct StageBackground: View {
    var body: some View {
        GeometryReader { geometry in
            RadialGradient(
                stops: [
                    .init(color: Color(hex: 0x103030), location: 0),
                    .init(color: Color(hex: 0x071111), location: 0.48),
                    .init(color: Color(hex: 0x030606), location: 1),
                ],
                center: UnitPoint(x: 0.5, y: 0.52),
                startRadius: 0,
                endRadius: hypot(geometry.size.width, geometry.size.height) / 2
            )
        }
        .ignoresSafeArea(edges: .top)
    }
}
