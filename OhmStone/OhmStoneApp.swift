import SwiftUI
import SwiftData

@main
struct OhmStoneApp: App {
    var body: some Scene {
        WindowGroup {
            ContentView()
        }
        .modelContainer(for: OhmsCalculation.self)
    }
}
