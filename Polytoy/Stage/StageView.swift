import RealityKit
import SwiftUI

struct StageView: View {
    let model: PlaygroundModel

    @State private var scene = StageScene()
    @State private var updates: EventSubscription?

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
        .overlay {
            Color.clear
                .contentShape(.rect)
                .gesture(FingerPan(fingers: 1) { model.pose.roll($0) })
        }
        .overlay(alignment: .top) { StageHeader(model: model) }
        .overlay(alignment: .bottomLeading) {
            Text(model.settings.shape == .tesseract
                ? "Drag to turn it in 3D. Two fingers roll it through 4D."
                : "Drag to turn it. Pinch to zoom.")
                .font(.subheadline)
                .foregroundStyle(Palette.soft)
                .padding(.horizontal, 18)
                .padding(.bottom, 12)
                .allowsHitTesting(false)
        }
        .background { StageBackground() }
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
