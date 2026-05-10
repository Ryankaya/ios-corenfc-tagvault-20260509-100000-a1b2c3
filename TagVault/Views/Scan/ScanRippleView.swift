import SwiftUI

struct ScanRippleView: View {
    let isAnimating: Bool
    let color: Color

    @State private var ripples: [RippleState] = []
    private let rippleCount = 4

    struct RippleState: Identifiable {
        let id = UUID()
        var scale: CGFloat = 0.3
        var opacity: Double = 0.7
    }

    var body: some View {
        ZStack {
            ForEach(ripples) { ripple in
                Circle()
                    .stroke(color, lineWidth: 2)
                    .scaleEffect(ripple.scale)
                    .opacity(ripple.opacity)
                    .frame(width: 120, height: 120)
            }

            // Center icon
            ZStack {
                Circle()
                    .fill(color.opacity(0.15))
                    .frame(width: 96, height: 96)
                Image(systemName: "wave.3.right.circle.fill")
                    .font(.system(size: 44))
                    .foregroundStyle(color)
            }
        }
        .onAppear { scheduleRipples() }
        .onChange(of: isAnimating) { animating in
            if !animating { ripples.removeAll() }
        }
    }

    private func scheduleRipples() {
        guard isAnimating else { return }
        for i in 0..<rippleCount {
            DispatchQueue.main.asyncAfter(deadline: .now() + Double(i) * 0.5) {
                launchRipple()
            }
        }
    }

    private func launchRipple() {
        guard isAnimating else { return }
        let state = RippleState()
        ripples.append(state)
        withAnimation(.easeOut(duration: 2.0)) {
            if let idx = ripples.firstIndex(where: { $0.id == state.id }) {
                ripples[idx].scale = 3.5
                ripples[idx].opacity = 0
            }
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.1) {
            ripples.removeAll { $0.id == state.id }
            if isAnimating { launchRipple() }
        }
    }
}
