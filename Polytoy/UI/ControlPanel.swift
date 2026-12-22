import SwiftUI

struct ControlPanel: View {
    @Bindable var model: PlaygroundModel

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                section("Shape") {
                    FlowLayout {
                        ForEach(ToyShape.allCases, id: \.self) { shape in
                            Chip(title: shape.name, isOn: model.settings.shape == shape) {
                                model.settings.shape = shape
                            }
                        }
                    }
                }
                if model.settings.shape == .tesseract {
                    section("4D rotation") {
                        FlowLayout {
                            ForEach(Turning.allCases, id: \.self) { turning in
                                Chip(
                                    title: turning.name,
                                    isOn: model.settings.turning == turning,
                                    style: .magenta
                                ) {
                                    model.settings.turning = turning
                                }
                            }
                        }
                        SliderRow(title: "4D depth", value: $model.settings.depth, range: Settings.depthRange)
                        Chip(title: "Show faces", isOn: model.settings.showsFaces) {
                            model.settings.showsFaces.toggle()
                        }
                    }
                }
                section("Color") {
                    ColorRow(color: $model.settings.color)
                }
                section("Finish") {
                    FlowLayout {
                        ForEach(Finish.allCases, id: \.self) { finish in
                            Chip(title: finish.name, isOn: model.settings.finish == finish) {
                                model.settings.finish = finish
                            }
                        }
                    }
                }
                section("Texture") {
                    FlowLayout {
                        ForEach(Texture.allCases, id: \.self) { texture in
                            Chip(title: texture.name, isOn: model.settings.texture == texture) {
                                model.settings.texture = texture
                            }
                        }
                    }
                }
                section("Motion (stack them)") {
                    FlowLayout {
                        ForEach(Motion.allCases, id: \.self) { motion in
                            Chip(
                                title: motion.name,
                                isOn: model.settings.motions.contains(motion),
                                style: .magenta
                            ) {
                                model.settings.motions.formSymmetricDifference([motion])
                            }
                        }
                    }
                    SliderRow(title: "Speed", value: $model.settings.speed, range: Settings.speedRange)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 18)
            .padding(.vertical, 14)
        }
        .foregroundStyle(Palette.ink)
        .background(Palette.panel, ignoresSafeAreaEdges: .bottom)
    }

    private func section(_ title: String, @ViewBuilder content: () -> some View) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .font(.headline)
                .accessibilityAddTraits(.isHeader)
            content()
        }
    }
}
