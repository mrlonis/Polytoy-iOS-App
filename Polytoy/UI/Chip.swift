import SwiftUI

/// A rounded button that is either on or off.
struct Chip: View {
    enum Style { case teal, magenta }

    let title: String
    let isOn: Bool
    var style = Style.teal
    let action: () -> Void

    @State private var taps = 0

    var body: some View {
        Button {
            taps += 1
            action()
        } label: {
            Text(title)
                .fontWeight(isOn ? .bold : .medium)
                .padding(.horizontal, 15)
                .padding(.vertical, 8)
                .frame(minWidth: 44, minHeight: 44)
                .foregroundStyle(isOn ? onText : Palette.ink)
                .background(isOn ? onFill : Palette.chip, in: .rect(cornerRadius: 10))
                .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isOn ? .isSelected : [])
        .sensoryFeedback(.impact(weight: .light), trigger: taps)
    }

    private var onFill: Color { style == .teal ? Palette.teal : Palette.magenta }
    private var onText: Color { style == .teal ? Palette.onTeal : Palette.onMagenta }
}
