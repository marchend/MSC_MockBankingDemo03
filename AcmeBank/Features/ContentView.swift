import SwiftUI

struct ContentView: View {
    var body: some View {
        Text("AcmeBank")
            .font(.largeTitle)
            .fontWeight(.bold)
            .multilineTextAlignment(.center)
            .accessibilityIdentifier("appTitleLabel")
    }
}

#Preview {
    ContentView()
}
