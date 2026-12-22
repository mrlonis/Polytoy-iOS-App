import Observation

/// The one model behind the whole app.
@Observable
final class PlaygroundModel {
    @ObservationIgnored var pose = Pose()
}
