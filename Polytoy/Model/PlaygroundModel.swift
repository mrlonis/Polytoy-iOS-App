import Foundation
import Observation
import UIKit

/// The one model behind the whole app.
@Observable
final class PlaygroundModel {
    var settings: Settings
    var isPlaying: Bool
    @ObservationIgnored var pose = Pose()

    init(settings: Settings = Settings(), isPlaying: Bool = !UIAccessibility.isReduceMotionEnabled) {
        self.settings = settings
        self.isPlaying = isPlaying
    }

    /// Called once per rendered frame. Long gaps, such as returning to the app, count as one short step.
    func tick(_ seconds: Double) {
        if isPlaying { pose.advance(by: min(seconds, 0.05), settings: settings) }
    }

    func surprise() {
        settings.shape = .allCases.randomElement()!
        settings.color = Swatch.allCases.randomElement()!.hex
        settings.finish = .allCases.randomElement()!
        settings.texture = .allCases.randomElement()!
        settings.turning = [.insideOut, .double, .wild].randomElement()!
        settings.motions = Set(Motion.allCases.filter { _ in Double.random(in: 0..<1) < 0.4 })
        isPlaying = true
    }

    /// The model for a normal launch, or a debug one set up by launch arguments.
    static func forLaunch() -> PlaygroundModel {
        #if DEBUG
        if let options = LaunchOptions(ProcessInfo.processInfo.arguments) {
            return options.makeModel()
        }
        #endif
        return PlaygroundModel()
    }
}
