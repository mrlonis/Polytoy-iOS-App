import SwiftUI

/// The six swatches, then a picker for any other color.
struct ColorRow: View {
    @Binding var color: Int

    @State private var taps = 0

    var body: some View {
        FlowLayout(spacing: 5) { // Fits all seven on one row, even on the narrowest iPhone.
            ForEach(Swatch.allCases, id: \.self) { swatch in
                let isOn = swatch.hex == color
                Button {
                    taps += 1
                    color = swatch.hex
                } label: {
                    Circle()
                        .fill(Color(hex: swatch.hex))
                        .padding(isOn ? 6 : 2)
                        .overlay { if isOn { Circle().strokeBorder(Palette.ink, lineWidth: 3) } }
                        .frame(width: 44, height: 44)
                        .contentShape(.circle)
                }
                .buttonStyle(.plain)
                .accessibilityLabel(swatch.name)
                .accessibilityAddTraits(isOn ? .isSelected : [])
            }
            ColorPicker("Any color", selection: anyColor, supportsOpacity: false)
                .labelsHidden()
                .scaleEffect(1.4) // The system well is only 28 points wide.
                .frame(width: 44, height: 44)
        }
        .sensoryFeedback(.impact(weight: .light), trigger: taps)
    }

    private var anyColor: Binding<Color> {
        Binding { Color(hex: color) } set: { color = $0.hex }
    }
}

extension Color {
    /// The nearest 0xRRGGBB color in sRGB.
    var hex: Int {
        let rgb = resolve(in: EnvironmentValues())
        return [rgb.red, rgb.green, rgb.blue].reduce(0) { hex, channel in
            hex << 8 | Int((min(max(channel, 0), 1) * 255).rounded())
        }
    }
}
