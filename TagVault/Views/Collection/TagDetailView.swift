import SwiftUI

struct TagDetailView: View {
    let scan: NFCTagScan
    @EnvironmentObject private var collectionVM: CollectionViewModel
    @State private var editingLabel = false
    @State private var labelDraft   = ""
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                heroCard
                metaCard
                recordsSection
                rawDataSection
            }
            .padding()
        }
        .navigationTitle(scan.displayLabel)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                HStack(spacing: 16) {
                    Button { collectionVM.toggleFavorite(scan) } label: {
                        Image(systemName: scan.isFavorite ? "star.fill" : "star")
                            .foregroundStyle(.yellow)
                    }
                    Button { startLabelEdit() } label: {
                        Image(systemName: "pencil")
                    }
                }
            }
        }
        .alert("Rename Tag", isPresented: $editingLabel) {
            TextField("Label (optional)", text: $labelDraft)
            Button("Save") { collectionVM.setLabel(labelDraft, for: scan) }
            Button("Cancel", role: .cancel) {}
        }
    }

    // MARK: - Sub-views
    private var heroCard: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 20)
                .fill(
                    LinearGradient(
                        colors: [scan.primaryType.accentColor.opacity(0.2), scan.primaryType.accentColor.opacity(0.05)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
            VStack(spacing: 12) {
                Image(systemName: scan.primaryType.systemImage)
                    .font(.system(size: 52))
                    .foregroundStyle(scan.primaryType.accentColor)
                Text(scan.primaryContent)
                    .font(.title3.bold())
                    .multilineTextAlignment(.center)
                    .textSelection(.enabled)
                    .padding(.horizontal)
                Text(scan.primaryType.rawValue.uppercased())
                    .font(.caption.bold())
                    .foregroundStyle(scan.primaryType.accentColor)
                    .tracking(2)
            }
            .padding(24)
        }
    }

    private var metaCard: some View {
        VStack(spacing: 0) {
            metaRow(icon: "antenna.radiowaves.left.and.right", label: "Tag ID", value: scan.tagIdentifier)
            Divider().padding(.leading, 44)
            metaRow(icon: "clock", label: "Scanned", value: scan.timestamp.formatted())
            Divider().padding(.leading, 44)
            metaRow(icon: "doc.on.doc", label: "Records", value: "\(scan.records.count)")
        }
        .background(Color(.secondarySystemBackground))
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }

    private func metaRow(icon: String, label: String, value: String) -> some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .frame(width: 24)
                .foregroundStyle(.secondary)
            VStack(alignment: .leading, spacing: 1) {
                Text(label)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Text(value)
                    .font(.subheadline)
                    .textSelection(.enabled)
            }
            Spacer()
        }
        .padding(.horizontal)
        .padding(.vertical, 10)
    }

    private var recordsSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("NDEF Records")
                .font(.headline)
            ForEach(Array(scan.records.enumerated()), id: \.element.id) { idx, record in
                RecordDetailCard(index: idx, record: record)
            }
        }
    }

    private var rawDataSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Raw Hex")
                .font(.headline)
            ForEach(scan.records) { record in
                Text(record.rawPayloadHex.isEmpty ? "(empty)" : record.rawPayloadHex)
                    .font(.caption2)
                    .monospaced()
                    .foregroundStyle(.secondary)
                    .textSelection(.enabled)
                    .padding(10)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Color(.tertiarySystemBackground))
                    .clipShape(RoundedRectangle(cornerRadius: 8))
            }
        }
    }

    // MARK: - Actions
    private func startLabelEdit() {
        labelDraft = scan.customLabel ?? ""
        editingLabel = true
    }
}

// MARK: - Record Detail Card
struct RecordDetailCard: View {
    let index: Int
    let record: NFCTagRecord

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("Record \(index + 1)")
                    .font(.caption.bold())
                    .foregroundStyle(.secondary)
                Spacer()
                TagBadge(text: record.typeNameFormat, color: record.parsedType.accentColor)
            }
            HStack(spacing: 10) {
                Image(systemName: record.parsedType.systemImage)
                    .foregroundStyle(record.parsedType.accentColor)
                Text(record.parsedContent)
                    .font(.body)
                    .textSelection(.enabled)
                    .lineLimit(4)
            }
            if !record.recordType.isEmpty {
                Text("Type: \(record.recordType)")
                    .font(.caption)
                    .foregroundStyle(.tertiary)
            }
        }
        .padding()
        .background(Color(.secondarySystemBackground))
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }
}

// MARK: - Tag Badge
struct TagBadge: View {
    let text: String
    let color: Color

    var body: some View {
        Text(text)
            .font(.caption2.bold())
            .foregroundStyle(color)
            .padding(.horizontal, 8)
            .padding(.vertical, 3)
            .background(color.opacity(0.12))
            .clipShape(Capsule())
    }
}
