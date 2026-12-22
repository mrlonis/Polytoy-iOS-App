import SwiftUI

struct ContentView: View {
    let model: PlaygroundModel

    var body: some View {
        GeometryReader { geometry in
            VStack(spacing: 0) {
                StageView(model: model)
                    .frame(height: geometry.size.height * 0.46)
                Palette.panel
                    .ignoresSafeArea(edges: .bottom)
            }
        }
        .background(Palette.background)
    }
}

#Preview {
    ContentView(model: PlaygroundModel())
}
