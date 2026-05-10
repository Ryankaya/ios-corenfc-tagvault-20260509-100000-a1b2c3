import SwiftUI

struct WriteView: View {
    @ObservedObject var viewModel: WriteViewModel
    @FocusState private var isInputFocused: Bool

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 24) {
                    nfcAvailabilityBanner
                    contentTypePicker
                    inputSection
                    previewCard
                    writeButton
                    stateMessage
                }
                .padding()
            }
            .navigationTitle("Write Tag")
            .navigationBarTitleDisplayMode(.large)
            .onTapGesture { isInputFocused = false }
        }
    }

    // MARK: - Sub-views
    @ViewBuilder
    private var nfcAvailabilityBanner: some View {
        if !viewModel.isNFCAvailable {
            HStack {
                Image(systemName: "info.circle.fill")
                    .foregroundStyle(.orange)
                Text("NFC writing requires a physical iPhone 7+. This view demonstrates the interface.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            .padding()
            .background(Color.orange.opacity(0.1))
            .clipShape(RoundedRectangle(cornerRadius: 10))
        }
    }

    private var contentTypePicker: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Content Type")
                .font(.headline)
            HStack(spacing: 0) {
                ForEach(WriteContentType.allCases) { type in
                    Button {
                        withAnimation { viewModel.selectedType = type }
                        viewModel.inputText = ""
                    } label: {
                        Label(type.rawValue, systemImage: type.systemImage)
                            .font(.subheadline.bold())
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 10)
                            .background(viewModel.selectedType == type ? Color.green : Color.clear)
                            .foregroundStyle(viewModel.selectedType == type ? .white : .primary)
                    }
                }
            }
            .background(Color(.secondarySystemBackground))
            .clipShape(RoundedRectangle(cornerRadius: 10))
        }
    }

    private var inputSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(viewModel.selectedType == .url ? "URL to Encode" : "Text to Encode")
                .font(.headline)
            Group {
                if viewModel.selectedType == .text {
                    TextEditor(text: $viewModel.inputText)
                        .frame(minHeight: 100)
                        .focused($isInputFocused)
                } else {
                    TextField(viewModel.selectedType.placeholder, text: $viewModel.inputText)
                        .keyboardType(.URL)
                        .autocorrectionDisabled()
                        .textInputAutocapitalization(.never)
                        .focused($isInputFocused)
                }
            }
            .padding(12)
            .background(Color(.secondarySystemBackground))
            .clipShape(RoundedRectangle(cornerRadius: 10))

            if viewModel.selectedType == .url, !viewModel.inputText.isEmpty, !viewModel.inputIsValid {
                Label("Enter a valid URL (e.g. https://example.com)", systemImage: "exclamationmark.triangle")
                    .font(.caption)
                    .foregroundStyle(.orange)
            }
        }
    }

    private var previewCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("NDEF Preview")
                .font(.headline)
            HStack(spacing: 14) {
                ZStack {
                    RoundedRectangle(cornerRadius: 8)
                        .fill(previewColor.opacity(0.15))
                        .frame(width: 44, height: 44)
                    Image(systemName: previewIcon)
                        .font(.system(size: 20))
                        .foregroundStyle(previewColor)
                }
                VStack(alignment: .leading, spacing: 2) {
                    Text(previewTypeLabel)
                        .font(.caption.bold())
                        .foregroundStyle(.secondary)
                    Text(viewModel.inputText.isEmpty ? "No content yet" : viewModel.inputText)
                        .font(.subheadline)
                        .lineLimit(2)
                        .foregroundStyle(viewModel.inputText.isEmpty ? .tertiary : .primary)
                }
                Spacer()
            }
            .padding()
            .background(Color(.secondarySystemBackground))
            .clipShape(RoundedRectangle(cornerRadius: 12))
        }
    }

    private var writeButton: some View {
        Button(action: viewModel.startWrite) {
            Group {
                switch viewModel.writeState {
                case .waitingForTag:
                    Label("Waiting for Tag…", systemImage: "wave.3.right")
                case .writing:
                    Label("Writing…", systemImage: "pencil.tip")
                default:
                    Label("Write to NFC Tag", systemImage: "pencil.tip.crop.circle")
                }
            }
            .font(.headline)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 16)
        }
        .buttonStyle(.borderedProminent)
        .tint(.green)
        .disabled(!viewModel.inputIsValid || isWritingOrWaiting || !viewModel.isNFCAvailable)
    }

    @ViewBuilder
    private var stateMessage: some View {
        switch viewModel.writeState {
        case .success:
            HStack {
                Image(systemName: "checkmark.circle.fill").foregroundStyle(.green)
                Text("Tag written successfully!")
                    .foregroundStyle(.green)
                Spacer()
                Button("Done") { viewModel.reset() }
                    .font(.subheadline.bold())
            }
            .padding()
            .background(Color.green.opacity(0.1))
            .clipShape(RoundedRectangle(cornerRadius: 10))
        case .error(let msg):
            HStack {
                Image(systemName: "xmark.circle.fill").foregroundStyle(.red)
                Text(msg)
                    .font(.caption)
                    .foregroundStyle(.red)
                Spacer()
                Button("Dismiss") { viewModel.writeState = .idle }
                    .font(.caption.bold())
            }
            .padding()
            .background(Color.red.opacity(0.1))
            .clipShape(RoundedRectangle(cornerRadius: 10))
        case .unavailable:
            HStack {
                Image(systemName: "iphone.slash").foregroundStyle(.orange)
                Text("NFC not available on this device.")
                    .font(.caption)
                    .foregroundStyle(.orange)
            }
            .padding()
            .background(Color.orange.opacity(0.1))
            .clipShape(RoundedRectangle(cornerRadius: 10))
        default:
            EmptyView()
        }
    }

    // MARK: - Computed helpers
    private var isWritingOrWaiting: Bool {
        viewModel.writeState == .waitingForTag || viewModel.writeState == .writing
    }

    private var previewIcon: String {
        viewModel.selectedType == .url ? NFCTagType.url.systemImage : NFCTagType.text.systemImage
    }

    private var previewColor: Color {
        viewModel.selectedType == .url ? NFCTagType.url.accentColor : NFCTagType.text.accentColor
    }

    private var previewTypeLabel: String {
        viewModel.selectedType == .url ? "NFC Well Known — URI (type U)" : "NFC Well Known — Text (type T)"
    }
}
