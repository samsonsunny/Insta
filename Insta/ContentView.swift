import SwiftUI

struct ContentView: View {
    var body: some View {
        NavigationStack {
            VStack(spacing: 16) {
                Image(systemName: "sparkles")
                    .font(.system(size: 44))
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
