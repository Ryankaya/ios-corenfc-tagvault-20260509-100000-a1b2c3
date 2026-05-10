import SwiftUI

struct CollectionView: View {
    @EnvironmentObject private var viewModel: CollectionViewModel
    @State private var showClearConfirm = false
    @State private var selectedScan: NFCTagScan?
    @State private var showDetail = false

    var body: some View {
        NavigationStack {
            Group {
                if viewModel.scans.isEmpty {
                    emptyState
                } else {
                    listContent
                }
            }
            .navigationTitle("Collection")
            .searchable(text: $viewModel.searchQuery, prompt: "Search tags…")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    filterMenu
                }
                ToolbarItem(placement: .topBarLeading) {
                    if !viewModel.scans.isEmpty {
                        Button(role: .destructive) { showClearConfirm = true } label: {
                            Image(systemName: "trash")
                        }
                    }
                }
            }
            .confirmationDialog("Clear All Tags?", isPresented: $showClearConfirm, titleVisibility: .visible) {
                Button("Clear All", role: .destructive) { viewModel.clearAll() }
            }
            .navigationDestination(isPresented: $showDetail) {
                if let scan = selectedScan {
                    TagDetailView(scan: scan)
                }
            }
        }
    }

    // MARK: - Sub-views
    private var listContent: some View {
        List {
            statsHeader

            if !viewModel.favoriteScans.isEmpty && viewModel.searchQuery.isEmpty && viewModel.selectedFilter == nil {
                Section("Favorites") {
                    ForEach(viewModel.favoriteScans) { scan in
                        ScanRow(scan: scan)
                            .onTapGesture { selectedScan = scan; showDetail = true }
                    }
                }
            }

            Section(sectionTitle) {
                ForEach(viewModel.filteredScans) { scan in
                    ScanRow(scan: scan)
                        .onTapGesture { selectedScan = scan; showDetail = true }
                }
                .onDelete(perform: viewModel.delete)
            }
        }
        .listStyle(.insetGrouped)
    }

    private var statsHeader: some View {
        Section {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 12) {
                    ForEach(NFCTagType.allCases, id: \.self) { type in
                        let count = viewModel.tagTypeCounts[type] ?? 0
                        if count > 0 {
                            TypeChip(type: type, count: count, isSelected: viewModel.selectedFilter == type)
                                .onTapGesture {
                                    viewModel.selectedFilter = viewModel.selectedFilter == type ? nil : type
                                }
                        }
                    }
                }
                .padding(.vertical, 4)
            }
        }
        .listRowBackground(Color.clear)
        .listRowInsets(.init(top: 0, leading: 0, bottom: 0, trailing: 0))
    }

    private var filterMenu: some View {
        Menu {
            Button("All Types") { viewModel.selectedFilter = nil }
            Divider()
            ForEach(NFCTagType.allCases, id: \.self) { type in
                Button {
                    viewModel.selectedFilter = type
                } label: {
                    Label(type.rawValue, systemImage: type.systemImage)
                }
            }
        } label: {
            Image(systemName: viewModel.selectedFilter == nil ? "line.3.horizontal.decrease.circle" : "line.3.horizontal.decrease.circle.fill")
        }
    }

    private var emptyState: some View {
        VStack(spacing: 16) {
            Image(systemName: "tray")
                .font(.system(size: 60))
                .foregroundStyle(.tertiary)
            Text("No Tags Yet")
                .font(.title2.bold())
            Text("Scan NFC tags to build your collection.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
    }

    private var sectionTitle: String {
        viewModel.selectedFilter.map { "Filtered: \($0.rawValue)" } ?? "All Tags"
    }
}

// MARK: - Scan Row
struct ScanRow: View {
    let scan: NFCTagScan

    var body: some View {
        HStack(spacing: 14) {
            ZStack {
                RoundedRectangle(cornerRadius: 10)
                    .fill(scan.primaryType.accentColor.opacity(0.15))
                    .frame(width: 44, height: 44)
                Image(systemName: scan.primaryType.systemImage)
                    .font(.system(size: 20))
                    .foregroundStyle(scan.primaryType.accentColor)
            }
            VStack(alignment: .leading, spacing: 3) {
                HStack {
                    Text(scan.displayLabel)
                        .font(.subheadline.bold())
                        .lineLimit(1)
                    if scan.isFavorite {
                        Image(systemName: "star.fill")
                            .font(.caption)
                            .foregroundStyle(.yellow)
                    }
                }
                Text(scan.timestamp.formatted(date: .abbreviated, time: .shortened))
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Spacer()
            Image(systemName: "chevron.right")
                .font(.caption)
                .foregroundStyle(.tertiary)
        }
        .padding(.vertical, 2)
    }
}

// MARK: - Type Chip
struct TypeChip: View {
    let type: NFCTagType
    let count: Int
    let isSelected: Bool

    var body: some View {
        HStack(spacing: 4) {
            Image(systemName: type.systemImage)
                .font(.caption)
            Text("\(type.rawValue) \(count)")
                .font(.caption.bold())
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 6)
        .background(isSelected ? type.accentColor : type.accentColor.opacity(0.12))
        .foregroundStyle(isSelected ? .white : type.accentColor)
        .clipShape(Capsule())
    }
}
