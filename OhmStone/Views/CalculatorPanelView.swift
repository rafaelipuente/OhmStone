import SwiftUI
import SwiftData

struct CalculatorPanelView: View {
    let quadrant: OhmsQuadrant
    let onDismiss: () -> Void

    @Environment(\.modelContext) private var modelContext
    @Query(sort: \OhmsCalculation.timestamp, order: .reverse)
    private var allCalculations: [OhmsCalculation]

    @State private var pairIndex = 0
    @State private var input1 = ""
    @State private var input2 = ""
    @State private var lastSavedKey = ""
    @State private var unitSelections: [OhmsQuadrant: Int] = [:]
    @State private var showingReference = false
    @FocusState private var focused: Int?

    private var pairs: [(OhmsQuadrant, OhmsQuadrant)] {
        quadrant.inputPairs
    }

    private var currentPair: (OhmsQuadrant, OhmsQuadrant) {
        pairs[min(pairIndex, pairs.count - 1)]
    }

    private var result: Double? {
        guard let v1 = Double(input1), let v2 = Double(input2) else { return nil }
        let s1 = selectedUnit(for: currentPair.0).scale
        let s2 = selectedUnit(for: currentPair.1).scale
        return OhmsCalculator.solve(
            for: quadrant,
            using: (currentPair.0, v1 * s1),
            and: (currentPair.1, v2 * s2)
        )
    }

    private var currentFormula: String {
        let idx = min(pairIndex, quadrant.formulaDescriptions.count - 1)
        return quadrant.formulaDescriptions[idx]
    }

    /// Dedup key so the same result isn't saved repeatedly while the user types.
    private var saveKey: String {
        guard let r = result else { return "" }
        return "\(quadrant.rawValue)-\(pairIndex)-\(r)"
    }

    private var recentHistory: [OhmsCalculation] {
        Array(allCalculations.prefix(5))
    }

    // MARK: - Body

    var body: some View {
        ZStack {
            VStack(spacing: 20) {
                dragIndicator
                titleRow
                pairPicker
                inputFields
                Divider()
                resultDisplay
                if !recentHistory.isEmpty {
                    historySection
                }
                actionRow
            }
            .opacity(showingReference ? 0 : 1)

            if showingReference {
                ProReferenceView(activeQuadrant: quadrant) {
                    withAnimation(.spring(response: 0.35, dampingFraction: 0.85)) {
                        showingReference = false
                    }
                }
                .transition(.opacity.combined(with: .scale(scale: 0.96, anchor: .top)))
            }
        }
        .padding(24)
        .glassEffect(.regular.interactive(), in: .rect(cornerRadius: 28))
        .overlay(
            RoundedRectangle(cornerRadius: 28, style: .continuous)
                .stroke(.white.opacity(0.3), lineWidth: 0.5)
        )
        .overlay(alignment: .topLeading) {
            specularHighlight
        }
        .shadow(color: .black.opacity(0.08), radius: 20, y: 10)
        .onChange(of: quadrant) { _, _ in
            pairIndex = 0
            showingReference = false
            clearFields()
        }
        .onChange(of: pairIndex) { _, _ in
            clearFields()
        }
        .onChange(of: saveKey) { _, newKey in
            guard !newKey.isEmpty, newKey != lastSavedKey, let r = result else { return }
            saveCalculation(result: r)
            lastSavedKey = newKey
        }
        .scrollDismissesKeyboard(.interactively)
    }

    // MARK: - Specular Highlight

    private var specularHighlight: some View {
        RoundedRectangle(cornerRadius: 28, style: .continuous)
            .fill(
                RadialGradient(
                    colors: [.white.opacity(0.18), .clear],
                    center: .topLeading,
                    startRadius: 0,
                    endRadius: 200
                )
            )
            .allowsHitTesting(false)
    }

    // MARK: - Sub-views

    private var dragIndicator: some View {
        Capsule()
            .fill(.secondary.opacity(0.3))
            .frame(width: 40, height: 5)
    }

    private var titleRow: some View {
        HStack(spacing: 6) {
            Text("Solve for")
                .font(.subheadline)
                .foregroundStyle(.secondary)
            Text(quadrant.title)
                .font(.title3.bold())
            Text("(\(quadrant.symbol))")
                .font(.title3)
                .foregroundStyle(.secondary)

            Spacer()

            Button {
                UIImpactFeedbackGenerator(style: .light).impactOccurred()
                dismissKeyboard()
                withAnimation(.spring(response: 0.35, dampingFraction: 0.85)) {
                    showingReference.toggle()
                }
            } label: {
                Image(systemName: "info.circle")
                    .font(.system(size: 18, weight: .medium))
                    .foregroundStyle(.secondary)
            }
            .buttonStyle(.plain)
        }
    }

    private var pairPicker: some View {
        Picker("Inputs", selection: $pairIndex) {
            ForEach(Array(pairs.enumerated()), id: \.offset) { idx, pair in
                Text("\(pair.0.symbol) & \(pair.1.symbol)").tag(idx)
            }
        }
        .pickerStyle(.segmented)
    }

    private var inputFields: some View {
        VStack(spacing: 12) {
            inputRow(for: currentPair.0, text: $input1, tag: 0)
            inputRow(for: currentPair.1, text: $input2, tag: 1)
        }
    }

    private func inputRow(
        for q: OhmsQuadrant,
        text: Binding<String>,
        tag: Int
    ) -> some View {
        HStack(spacing: 12) {
            Text(q.title)
                .font(.subheadline.weight(.medium))
                .foregroundStyle(.secondary)
                .frame(width: 82, alignment: .leading)

            TextField("0", text: text)
                .keyboardType(.decimalPad)
                .textFieldStyle(.plain)
                .padding(.horizontal, 12)
                .padding(.vertical, 10)
                .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 10))
                .focused($focused, equals: tag)

            unitLabel(for: q)
        }
    }

    @ViewBuilder
    private func unitLabel(for q: OhmsQuadrant) -> some View {
        let unit = selectedUnit(for: q)

        if q.hasMulitpleUnits {
            Button {
                UIImpactFeedbackGenerator(style: .light).impactOccurred()
                cycleUnit(for: q)
            } label: {
                HStack(spacing: 3) {
                    Text(unit.label)
                        .font(.system(.subheadline, design: .rounded, weight: .semibold))
                    Image(systemName: "chevron.up.chevron.down")
                        .font(.system(size: 8, weight: .bold))
                }
                .foregroundStyle(.primary)
                .padding(.horizontal, 8)
                .padding(.vertical, 5)
                .background(.thinMaterial, in: Capsule())
            }
            .buttonStyle(.plain)
            .contentTransition(.numericText())
            .animation(.easeInOut(duration: 0.15), value: unit.label)
        } else {
            Text(unit.label)
                .font(.system(.headline, design: .rounded))
                .foregroundStyle(.secondary)
                .frame(width: 28, alignment: .trailing)
        }
    }

    @ViewBuilder
    private var resultDisplay: some View {
        Group {
            if let r = result {
                VStack(spacing: 4) {
                    Text(OhmsCalculator.formatResult(r, unit: quadrant.unit))
                        .font(.system(size: 34, weight: .bold, design: .rounded))
                        .contentTransition(.numericText())
                        .animation(.easeInOut(duration: 0.15), value: r)

                    Text(currentFormula)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            } else if !input1.isEmpty && !input2.isEmpty {
                Label("Invalid input", systemImage: "exclamationmark.triangle")
                    .font(.subheadline)
                    .foregroundStyle(.orange)
            } else {
                Text("Enter values above")
                    .font(.subheadline)
                    .foregroundStyle(.tertiary)
            }
        }
        .frame(maxWidth: .infinity)
        .frame(minHeight: 52)
    }

    private var historySection: some View {
        VStack(alignment: .leading, spacing: 8) {
            Divider()
            Text("Recent")
                .font(.caption.weight(.semibold))
                .foregroundStyle(.secondary)

            ForEach(recentHistory) { calc in
                HStack(spacing: 0) {
                    Text(calc.targetQuadrant)
                        .font(.caption2.weight(.medium))
                        .foregroundStyle(.secondary)
                        .frame(width: 72, alignment: .leading)

                    Text(calc.formattedResult)
                        .font(.caption.weight(.semibold).monospacedDigit())
                        .foregroundStyle(.primary)

                    Spacer()

                    Text(calc.formula)
                        .font(.caption2)
                        .foregroundStyle(.tertiary)
                }
            }
        }
    }

    private var actionRow: some View {
        HStack(spacing: 16) {
            Spacer()

            Button {
                UIImpactFeedbackGenerator(style: .light).impactOccurred()
                dismissKeyboard()
                clearFields()
                focused = 0
            } label: {
                Image(systemName: "arrow.counterclockwise")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(.secondary)
                    .frame(width: 38, height: 38)
                    .background(.thinMaterial, in: Circle())
            }
            .buttonStyle(.plain)

            Button {
                UIImpactFeedbackGenerator(style: .light).impactOccurred()
                dismissKeyboard()
                focused = nil
                onDismiss()
            } label: {
                Image(systemName: "xmark")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(.secondary)
                    .frame(width: 38, height: 38)
                    .background(.thinMaterial, in: Circle())
            }
            .buttonStyle(.plain)
        }
    }

    // MARK: - Helpers

    private func selectedUnit(for q: OhmsQuadrant) -> UnitOption {
        let idx = unitSelections[q] ?? 0
        return q.unitOptions[idx]
    }

    private func cycleUnit(for q: OhmsQuadrant) {
        let current = unitSelections[q] ?? 0
        unitSelections[q] = (current + 1) % q.unitOptions.count
    }

    private func dismissKeyboard() {
        UIApplication.shared.sendAction(
            #selector(UIResponder.resignFirstResponder),
            to: nil, from: nil, for: nil
        )
    }

    private func clearFields() {
        input1 = ""
        input2 = ""
        lastSavedKey = ""
    }

    private func saveCalculation(result: Double) {
        let entry = OhmsCalculation(
            targetQuadrant: quadrant.title,
            result: result,
            unit: quadrant.unit,
            formula: currentFormula
        )
        modelContext.insert(entry)
    }
}
