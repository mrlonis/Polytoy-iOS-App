import SwiftUI

@main
struct PolytoyApp: App {
    @State private var model = PlaygroundModel()

    var body: some Scene {
        WindowGroup {
            ContentView(model: model)
        }
    }
}
