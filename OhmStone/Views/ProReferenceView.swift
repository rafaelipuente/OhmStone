import SwiftUI

struct ProReferenceView: View {
    let activeQuadrant: OhmsQuadrant
    let onDismiss: () -> Void

    /// Ordered so the active quadrant appears first.
    private var orderedQuadrants: [OhmsQuadrant] {
        var list = OhmsQuadrant.allCases
        list.removeAll { $0 == activeQuadrant }
        list.insert(activeQuadrant, at: 0)
        return list
    }

    var body: some View {
        ScrollView(.vertical, showsIndicators: false) {
            VStack(alignment: .leading, spacing: 22) {
                header
                meterGuide
                Divider()
                legend
            }
            .padding(20)
        }
        .frame(maxHeight: 420)
        .glassEffect(.regular.interactive(), in: .rect(cornerRadius: 24))
        .overlay(
            RoundedRectangle(cornerRadius: 24, style: .continuous)
                .stroke(.white.opacity(0.3), lineWidth: 0.5)
        )
        .shadow(color: .black.opacity(0.10), radius: 16, y: 8)
    }

    // MARK: - Header

    private var header: some View {
        HStack {
            Label("Pro Reference", systemImage: "graduationcap.fill")
                .font(.subheadline.weight(.semibold))

            Spacer()

            Button {
                onDismiss()
            } label: {
                Image(systemName: "xmark")
                    .font(.system(size: 12, weight: .bold))
                    .foregroundStyle(.secondary)
                    .frame(width: 28, height: 28)
                    .background(.thinMaterial, in: Circle())
            }
            .buttonStyle(.plain)
        }
    }

    // MARK: - Meter Guide

    private var meterGuide: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Meter Guide")
                .font(.caption.weight(.semibold))
                .foregroundStyle(.secondary)
                .textCase(.uppercase)

            ForEach(orderedQuadrants) { q in
                meterSection(for: q, isActive: q == activeQuadrant)
            }
        }
    }

    private func meterSection(for q: OhmsQuadrant, isActive: Bool) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 6) {
                Text("\(q.symbol) – \(q.title)")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(isActive ? .primary : .secondary)

                if isActive {
                    Text("active")
                        .font(.system(size: 9, weight: .bold))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(.blue, in: Capsule())
                }
            }

            ForEach(Array(q.measurementTips.enumerated()), id: \.offset) { _, tip in
                HStack(alignment: .top, spacing: 8) {
                    Circle()
                        .fill(isActive ? Color.primary : .secondary)
                        .frame(width: 4, height: 4)
                        .padding(.top, 6)

                    Text(tip)
                        .font(.caption)
                        .foregroundStyle(isActive ? .primary : .secondary)
                }
            }
        }
        .padding(10)
        .background(
            isActive
                ? AnyShapeStyle(.thinMaterial)
                : AnyShapeStyle(.clear),
            in: RoundedRectangle(cornerRadius: 10)
        )
    }

    // MARK: - Legend

    private var legend: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("What the Letters Mean")
                .font(.caption.weight(.semibold))
                .foregroundStyle(.secondary)
                .textCase(.uppercase)

            ForEach(OhmsQuadrant.allCases) { q in
                HStack(alignment: .firstTextBaseline, spacing: 8) {
                    Text(q.symbol)
                        .font(.system(.subheadline, design: .rounded, weight: .bold))
                        .frame(width: 20, alignment: .leading)

                    Text("\(q.title) (\(q.unit))")
                        .font(.caption.weight(.medium))

                    Text("–")
                        .font(.caption)
                        .foregroundStyle(.tertiary)

                    Text(q.legendDescription)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
        }
    }
}
