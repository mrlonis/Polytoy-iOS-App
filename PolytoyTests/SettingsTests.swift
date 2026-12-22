import Foundation
import Testing
@testable import Polytoy

@MainActor
@Suite(.serialized) // The tests share one settings store.
struct SettingsTests {
    /// A private place to save, so tests never touch the app's own settings.
    private let store: UserDefaults

    init() throws {
        let name = "PolytoyTests"
        store = try #require(UserDefaults(suiteName: name))
        store.removePersistentDomain(forName: name)
    }

    @Test func firstLaunchMatchesTheMockup() {
        let settings = PlaygroundModel(store: store).settings
        #expect(settings.shape == .tesseract)
        #expect(settings.color == Swatch.teal.hex)
        #expect(settings.finish == .plastic)
        #expect(settings.texture == .none)
        #expect(settings.turning == .insideOut)
        #expect(settings.depth == 3)
        #expect(settings.showsFaces)
        #expect(settings.motions.isEmpty)
        #expect(settings.speed == 1)
    }

    @Test func settingsSurviveSavingAndLoading() {
        var changed = Settings()
        changed.shape = .torus
        changed.color = 0x123456
        changed.finish = .glass
        changed.texture = .marble
        changed.turning = .wild
        changed.depth = 4.5
        changed.showsFaces = false
        changed.motions = [.spin, .light]
        changed.speed = 2.25
        PlaygroundModel(store: store).settings = changed
        #expect(PlaygroundModel(store: store).settings == changed)
    }

    @Test func garbageGivesDefaults() {
        for garbage in ["", "not json", "[1, 2, 3]", "{\"shape\": 7, \"speed\": \"fast\"}"] {
            store.set(Data(garbage.utf8), forKey: "settings")
            #expect(PlaygroundModel(store: store).settings == Settings())
        }
        store.set("a string, not data", forKey: "settings")
        #expect(PlaygroundModel(store: store).settings == Settings())
    }

    @Test func badValuesFallBackWithoutLosingGoodOnes() {
        store.set(Data(#"{"shape": "blob", "finish": "metal", "depth": 1, "speed": 99}"#.utf8), forKey: "settings")
        let settings = PlaygroundModel(store: store).settings
        #expect(settings.shape == .tesseract)
        #expect(settings.finish == .metal)
        #expect(settings.depth == 2.35)
        #expect(settings.speed == 3)
    }

    @Test func debugLaunchesDoNotSave() throws {
        let savedBefore = UserDefaults.standard.data(forKey: "settings")
        let options = try #require(LaunchOptions(["Polytoy", "-shape", "torus", "-paused"]))
        let model = options.makeModel()
        #expect(model.settings.shape == .torus)
        #expect(!model.isPlaying)
        model.surprise()
        #expect(UserDefaults.standard.data(forKey: "settings") == savedBefore)
        #expect(LaunchOptions(["Polytoy", "-NSDocumentRevisionsDebugMode", "YES"]) == nil)
    }
}
