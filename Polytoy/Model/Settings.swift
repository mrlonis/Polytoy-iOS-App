import Foundation

/// Every choice in the control panel.
nonisolated struct Settings: Equatable {
    var shape = ToyShape.cube
    /// 0xRRGGBB, in sRGB.
    var color = Swatch.teal.hex
    var finish = Finish.plastic
    var texture = Texture.none
}

nonisolated enum ToyShape: String, CaseIterable, Codable {
    case cube, sphere, diamond, tetrahedron, torus

    var name: String { rawValue.capitalized }
}

nonisolated enum Swatch: String, CaseIterable {
    case teal, red, magenta, yellow, blue, white

    var name: String { rawValue.capitalized }

    var hex: Int {
        switch self {
        case .teal: 0x22B8B8
        case .red: 0xFF2A35
        case .magenta: 0xF747E6
        case .yellow: 0xFFD23F
        case .blue: 0x4D7CFF
        case .white: 0xF4F7F7
        }
    }
}

nonisolated enum Finish: String, CaseIterable, Codable {
    case matte, plastic, metal, glass, wireframe

    var name: String { rawValue.capitalized }
}

nonisolated enum Texture: String, CaseIterable, Codable {
    case none, checker, stripes, marble, hammered

    var name: String { rawValue.capitalized }
}
