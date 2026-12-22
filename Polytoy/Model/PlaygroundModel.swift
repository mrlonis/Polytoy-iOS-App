import Foundation
import Observation

/// The one model behind the whole app.
@Observable
final class PlaygroundModel {
    var settings: Settings
    @ObservationIgnored var pose = Pose()

    init(settings: Settings = Settings()) {
        self.settings = settings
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
