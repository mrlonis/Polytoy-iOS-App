import SwiftUI

/// The shape's name, Pause/Play and Surprise me.
struct StageHeader: View {
    let model: PlaygroundModel

    var body: some View {
        // Large text sizes don't fit on one line, so the buttons drop below the name.
        ViewThatFits(in: .horizontal) {
            HStack(spacing: 8) {
                name
                Spacer(minLength: 8)
                buttons
            }
            VStack(alignment: .leading, spacing: 4) {
                name
                buttons
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(.leading, 18)
        .padding(.trailing, 14)
        .padding(.top, 8)
    }

    private var name: some View {
        Text(model.settings.shape.name)
            .font(.title2.bold())
            .foregroundStyle(Palette.ink)
            .lineLimit(1)
            .accessibilityAddTraits(.isHeader)
            .allowsHitTesting(false)
    }

    private var buttons: some View {
        HStack(spacing: 8) {
            StageButton(title: model.isPlaying ? "Pause" : "Play") { model.isPlaying.toggle() }
            StageButton(title: "Surprise me") { model.surprise() }
        }
        .fixedSize()
    }
}

private struct StageButton: View {
    let title: String
    let action: () -> Void

    @State private var taps = 0

    var body: some View {
        Button {
            taps += 1
            action()
        } label: {
            Text(title)
                .fontWeight(.semibold)
                .lineLimit(1)
                .padding(.horizontal, 14)
                .frame(minWidth: 44, minHeight: 44)
                .foregroundStyle(Palette.ink)
                .background(Palette.stageButton.opacity(0.9), in: .capsule)
        }
        .buttonStyle(.plain)
        .dynamicTypeSize(...DynamicTypeSize.accessibility2)
        .sensoryFeedback(.impact(weight: .light), trigger: taps)
    }
}
