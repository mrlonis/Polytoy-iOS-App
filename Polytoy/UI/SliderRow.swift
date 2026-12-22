import SwiftUI

struct SliderRow: View {
    let title: String
    @Binding var value: Double
    let range: ClosedRange<Double>

    @Environment(\.dynamicTypeSize) private var textSize

    var body: some View {
        let layout = textSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 0))
            : AnyLayout(HStackLayout(spacing: 16))
        layout {
            Text(title)
                .foregroundStyle(Palette.soft)
                .frame(minWidth: 84, alignment: .leading)
                .accessibilityHidden(true)
            Slider(value: $value, in: range) { Text(title) }
                .tint(Palette.red)
                .frame(minHeight: 44)
                .accessibilityValue(value.formatted(.number.precision(.fractionLength(1))))
        }
    }
}
