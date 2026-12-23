import SwiftUI

@main
struct SvetloNightApp: App {
    var body: some Scene {
        WindowGroup {
            JournalView()
                .preferredColorScheme(.dark)
        }
    }
}
