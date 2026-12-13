import SwiftUI

struct ContentView: View {
    var body: some View {
        NavigationStack {
            VStack(spacing: 16) {
                Image("Logo")
                    .resizable()
                    .scaledToFit()
                    .frame(width: 96, height: 96)
                    .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
                    .accessibilityHidden(true)
                Text("Insta")
                    .font(.title.bold())
                Text("Your new app is ready for its first feature.")
                    .foregroundStyle(.secondary)
            }
            .padding()
            .navigationTitle("Insta")
        }
    }
}

#Preview {
    ContentView()
}
