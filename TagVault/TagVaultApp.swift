import SwiftUI

@main
struct TagVaultApp: App {
    @StateObject private var collectionVM = CollectionViewModel()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(collectionVM)
        }
    }
}
