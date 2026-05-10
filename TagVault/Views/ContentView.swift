import SwiftUI

struct ContentView: View {
    @EnvironmentObject private var collectionVM: CollectionViewModel
    @StateObject private var scanVM    = ScanViewModel()
    @StateObject private var writeVM   = WriteViewModel()
    @State private var selectedTab     = 0

    var body: some View {
        TabView(selection: $selectedTab) {
            ScanView(viewModel: scanVM, onScanSaved: { scan in
                collectionVM.add(scan)
                selectedTab = 1
            })
            .tabItem { Label("Scan", systemImage: "wave.3.right.circle.fill") }
            .tag(0)

            CollectionView()
                .tabItem { Label("Collection", systemImage: "tray.2.fill") }
                .tag(1)

            WriteView(viewModel: writeVM)
                .tabItem { Label("Write", systemImage: "pencil.tip.crop.circle.fill") }
                .tag(2)
        }
        .tint(.green)
    }
}
