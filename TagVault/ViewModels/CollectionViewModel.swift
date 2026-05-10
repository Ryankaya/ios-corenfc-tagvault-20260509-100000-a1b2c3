import Foundation
import Combine

final class CollectionViewModel: ObservableObject {
    @Published private(set) var scans: [NFCTagScan] = []
    @Published var searchQuery: String = ""
    @Published var selectedFilter: NFCTagType? = nil

    private let storageKey = "tagvault.scans"

    var filteredScans: [NFCTagScan] {
        scans.filter { scan in
            let matchesSearch = searchQuery.isEmpty
                || scan.displayLabel.localizedCaseInsensitiveContains(searchQuery)
                || scan.tagIdentifier.localizedCaseInsensitiveContains(searchQuery)
            let matchesFilter = selectedFilter == nil || scan.primaryType == selectedFilter
            return matchesSearch && matchesFilter
        }
    }

    var favoriteScans: [NFCTagScan] { scans.filter(\.isFavorite) }

    var tagTypeCounts: [NFCTagType: Int] {
        Dictionary(grouping: scans, by: \.primaryType).mapValues(\.count)
    }

    init() {
        load()
        // Seed demo data if empty
        if scans.isEmpty {
            scans = NFCTagScan.demo
            save()
        }
    }

    func add(_ scan: NFCTagScan) {
        scans.insert(scan, at: 0)
        save()
    }

    func toggleFavorite(_ scan: NFCTagScan) {
        guard let idx = scans.firstIndex(where: { $0.id == scan.id }) else { return }
        scans[idx].isFavorite.toggle()
        save()
    }

    func setLabel(_ label: String, for scan: NFCTagScan) {
        guard let idx = scans.firstIndex(where: { $0.id == scan.id }) else { return }
        scans[idx].customLabel = label.isEmpty ? nil : label
        save()
    }

    func delete(at offsets: IndexSet) {
        let targets = offsets.map { filteredScans[$0].id }
        scans.removeAll { targets.contains($0.id) }
        save()
    }

    func clearAll() {
        scans.removeAll()
        save()
    }

    // MARK: - Persistence
    private func save() {
        guard let data = try? JSONEncoder().encode(scans) else { return }
        UserDefaults.standard.set(data, forKey: storageKey)
    }

    private func load() {
        guard let data = UserDefaults.standard.data(forKey: storageKey),
              let decoded = try? JSONDecoder().decode([NFCTagScan].self, from: data) else { return }
        scans = decoded
    }
}
