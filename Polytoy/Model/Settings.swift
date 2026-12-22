import Foundation

/// Every choice in the control panel. This is what gets saved between launches.
nonisolated struct Settings: Equatable, Codable {
    var shape = ToyShape.tesseract
    /// 0xRRGGBB, in sRGB.
    var color = Swatch.teal.hex
    var finish = Finish.plastic
    var texture = Texture.none
    var turning = Turning.insideOut
    /// How strong the 4D perspective is. Lower is stronger.
    var depth = 3.0
    var showsFaces = true
    var motions: Set<Motion> = []
    var speed = 1.0

    /// Must stay above 2, the distance from the tesseract's center to its corners.
    static let depthRange = 2.35...6.0
    static let speedRange = 0.1...3.0
}

nonisolated extension Settings {
    /// Reads each choice on its own, so one that is missing or damaged falls back without losing the rest.
    init(from decoder: Decoder) throws {
        self.init()
        let saved = try decoder.container(keyedBy: CodingKeys.self)
        func read<Value: Decodable>(_ key: CodingKeys, into value: inout Value) {
            if let found = try? saved.decode(Value.self, forKey: key) { value = found }
        }
        read(.shape, into: &shape)
        read(.color, into: &color)
        read(.finish, into: &finish)
        read(.texture, into: &texture)
        read(.turning, into: &turning)
        read(.depth, into: &depth)
        read(.showsFaces, into: &showsFaces)
        read(.motions, into: &motions)
        read(.speed, into: &speed)
        color &= 0xFFFFFF
        depth = min(max(depth, Self.depthRange.lowerBound), Self.depthRange.upperBound)
        speed = min(max(speed, Self.speedRange.lowerBound), Self.speedRange.upperBound)
    }

    private static let key = "settings"

    static func load(from store: UserDefaults) -> Settings {
        guard let data = store.data(forKey: key) else { return Settings() }
        return (try? JSONDecoder().decode(Settings.self, from: data)) ?? Settings()
    }

    func save(to store: UserDefaults) {
        if let data = try? JSONEncoder().encode(self) { store.set(data, forKey: Self.key) }
    }
}

nonisolated enum ToyShape: String, CaseIterable, Codable {
    case tesseract, cube, sphere, diamond, tetrahedron, torus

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

nonisolated enum Motion: String, CaseIterable, Codable {
    case spin, tumble, bounce, breathe, light

    var name: String { self == .light ? "Orbit the light" : rawValue.capitalized }
}

/// The tesseract's automatic 4D rotation.
nonisolated enum Turning: String, CaseIterable, Codable {
    case insideOut, double, wild, still

    var name: String { self == .insideOut ? "Inside out" : rawValue.capitalized }

    /// Radians per second in each plane.
    var rates: [Tesseract.Plane: Double] {
        switch self {
        case .insideOut: [.xw: 0.7]
        case .double: [.xw: 0.6, .yz: 0.6]
        case .wild: [.xw: 0.55, .yw: 0.37, .zw: 0.23]
        case .still: [:]
        }
    }
}
