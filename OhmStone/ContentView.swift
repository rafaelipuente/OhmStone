import SwiftUI

struct ContentView: View {
    @State private var selectedQuadrant: OhmsQuadrant?

    var body: some View {
        GlassEffectContainer {
            ZStack {
                OhmsWheelView(selectedQuadrant: $selectedQuadrant)
                    .ignoresSafeArea()

                if selectedQuadrant != nil {
                    Color.black.opacity(0.15)
                        .ignoresSafeArea()
                        .allowsHitTesting(false)
                        .transition(.opacity)
                }

                if let quadrant = selectedQuadrant {
                    VStack {
                        Spacer()
                        CalculatorPanelView(quadrant: quadrant, onDismiss: dismiss)
                            .padding(.horizontal, 16)
                            .padding(.bottom, 8)
                    }
                    .transition(
                        .move(edge: .bottom)
                        .combined(with: .opacity)
                        .combined(with: .scale(scale: 0.95, anchor: .bottom))
                    )
                }
            }
        }
        .animation(.spring(response: 0.45, dampingFraction: 0.82), value: selectedQuadrant)
    }

    private func dismiss() {
        withAnimation(.spring(response: 0.35, dampingFraction: 0.8)) {
            selectedQuadrant = nil
        }
    }
}

#Preview {
    ContentView()
}
