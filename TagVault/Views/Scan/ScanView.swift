import SwiftUI

struct ScanView: View {
    @ObservedObject var viewModel: ScanViewModel
    let onScanSaved: (NFCTagScan) -> Void

    var body: some View {
        NavigationStack {
            ZStack {
                backgroundGradient
                VStack(spacing: 32) {
                    Spacer()
                    headerSection
                    scannerSection
                    Spacer()
                    actionSection
                    Spacer(minLength: 20)
                }
            }
            .navigationTitle("TagVault")
            .navigationBarTitleDisplayMode(.large)
            .sheet(item: resultScan) { scan in
                ScanResultSheet(scan: scan) {
                    onScanSaved(scan)
                    viewModel.dismissResult()
                } onDismiss: {
                    viewModel.dismissResult()
                }
            }
            .alert("Scan Error", isPresented: .constant(errorMessage != nil), presenting: errorMessage) { _ in
                Button("OK") { viewModel.dismissResult() }
            } message: { msg in
                Text(msg)
            }
        }
    }

    // MARK: - Sub-views
    private var backgroundGradient: some View {
        LinearGradient(
            colors: [Color(.systemBackground), Color.green.opacity(0.06)],
            startPoint: .top,
            endPoint: .bottom
        )
        .ignoresSafeArea()
    }

    private var headerSection: some View {
        VStack(spacing: 8) {
            Text(statusTitle)
                .font(.title2.bold())
            Text(statusSubtitle)
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 40)
        }
    }

    private var scannerSection: some View {
        ScanRippleView(isAnimating: isScanning, color: scannerColor)
            .frame(height: 260)
    }

    private var actionSection: some View {
        VStack(spacing: 12) {
            if viewModel.isNFCAvailable {
                Button(action: viewModel.startScan) {
                    Label("Scan NFC Tag", systemImage: "wave.3.right")
                        .font(.headline)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 16)
                }
                .buttonStyle(.borderedProminent)
                .tint(.green)
                .disabled(isScanning)
                .padding(.horizontal, 32)
            } else {
                unavailableBanner
            }
        }
    }

    private var unavailableBanner: some View {
        VStack(spacing: 6) {
            Image(systemName: "iphone.slash")
                .font(.title)
                .foregroundStyle(.orange)
            Text("NFC Not Available")
                .font(.headline)
            Text("NFC reading requires a physical iPhone 7 or later. Demo tags are shown in the Collection tab.")
                .font(.caption)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 32)
        }
    }

    // MARK: - Computed helpers
    private var isScanning: Bool {
        if case .scanning = viewModel.scanState { return true }
        return false
    }

    private var resultScan: Binding<NFCTagScan?> {
        Binding {
            if case .success(let scan) = viewModel.scanState { return scan }
            return nil
        } set: { _ in }
    }

    private var errorMessage: String? {
        if case .error(let msg) = viewModel.scanState { return msg }
        return nil
    }

    private var statusTitle: String {
        switch viewModel.scanState {
        case .idle:        return "Ready to Scan"
        case .scanning:    return "Scanning…"
        case .success:     return "Tag Detected!"
        case .error:       return "Scan Failed"
        case .unavailable: return "NFC Unavailable"
        }
    }

    private var statusSubtitle: String {
        switch viewModel.scanState {
        case .idle:        return viewModel.isNFCAvailable ? "Tap the button and hold your iPhone near an NFC tag." : "Use the Collection tab to browse demo tags."
        case .scanning:    return "Hold steady near the NFC tag."
        case .success:     return "Tag read successfully."
        case .error:       return "Something went wrong. Try again."
        case .unavailable: return "This device or simulator doesn't support NFC reading."
        }
    }

    private var scannerColor: Color {
        switch viewModel.scanState {
        case .scanning: return .green
        case .success:  return .mint
        case .error:    return .red
        default:        return .green.opacity(0.5)
        }
    }
}

// MARK: - Scan Result Sheet
struct ScanResultSheet: View {
    let scan: NFCTagScan
    let onSave: () -> Void
    let onDismiss: () -> Void

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 20) {
                    tagTypeHero
                    tagInfoCard
                    recordsSection
                }
                .padding()
            }
            .navigationTitle("Scan Result")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Dismiss", action: onDismiss)
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save to Collection", action: onSave)
                        .bold()
                }
            }
        }
    }

    private var tagTypeHero: some View {
        VStack(spacing: 12) {
            ZStack {
                Circle()
                    .fill(scan.primaryType.accentColor.opacity(0.15))
                    .frame(width: 80, height: 80)
                Image(systemName: scan.primaryType.systemImage)
                    .font(.system(size: 36))
                    .foregroundStyle(scan.primaryType.accentColor)
            }
            Text(scan.primaryType.rawValue)
                .font(.title3.bold())
                .foregroundStyle(scan.primaryType.accentColor)
        }
        .padding(.top)
    }

    private var tagInfoCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            InfoRow(label: "Tag ID", value: scan.tagIdentifier)
            InfoRow(label: "Scanned", value: scan.timestamp.formatted(.relative(presentation: .named)))
            InfoRow(label: "Records", value: "\(scan.records.count)")
        }
        .padding()
        .background(Color(.secondarySystemBackground))
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }

    private var recordsSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Records")
                .font(.headline)
            ForEach(scan.records) { record in
                RecordCard(record: record)
            }
        }
    }
}

// MARK: - Record Card
struct RecordCard: View {
    let record: NFCTagRecord

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Image(systemName: record.parsedType.systemImage)
                    .foregroundStyle(record.parsedType.accentColor)
                Text(record.parsedType.rawValue)
                    .font(.subheadline.bold())
                Spacer()
                Text(record.typeNameFormat)
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }
            Divider()
            Text(record.parsedContent)
                .font(.body)
                .textSelection(.enabled)
            if !record.rawPayloadHex.isEmpty {
                Text("Hex: \(record.rawPayloadHex.prefix(32))…")
                    .font(.caption2)
                    .foregroundStyle(.tertiary)
                    .monospaced()
            }
        }
        .padding()
        .background(Color(.secondarySystemBackground))
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }
}

// MARK: - Info Row
struct InfoRow: View {
    let label: String
    let value: String

    var body: some View {
        HStack {
            Text(label)
                .font(.caption)
                .foregroundStyle(.secondary)
            Spacer()
            Text(value)
                .font(.caption.bold())
                .multilineTextAlignment(.trailing)
        }
    }
}
