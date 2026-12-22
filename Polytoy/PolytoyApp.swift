import SwiftUI

@main
struct PolytoyApp: App {
    @State private var model = PlaygroundModel.forLaunch()

    var body: some Scene {
        WindowGroup {
            ContentView(model: model)
        }
    }
}
