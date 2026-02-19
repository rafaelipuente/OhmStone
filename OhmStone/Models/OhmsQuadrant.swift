import Foundation

struct UnitOption: Equatable {
    let label: String
    let scale: Double
}

enum OhmsQuadrant: String, CaseIterable, Identifiable, Equatable {
    case power, voltage, current, resistance

    var id: String { rawValue }

    var title: String {
        switch self {
        case .power:      "Power"
        case .voltage:    "Voltage"
        case .current:    "Current"
        case .resistance: "Resistance"
        }
    }

    var symbol: String {
        switch self {
        case .power:      "P"
        case .voltage:    "V"
        case .current:    "I"
        case .resistance: "R"
        }
    }

    var unit: String {
        switch self {
        case .power:      "W"
        case .voltage:    "V"
        case .current:    "A"
        case .resistance: "Ω"
        }
    }

    /// Available unit scales for this quadrant. Index 0 is always the base (SI) unit.
    var unitOptions: [UnitOption] {
        switch self {
        case .current:    [UnitOption(label: "A", scale: 1),
                           UnitOption(label: "mA", scale: 0.001)]
        case .resistance: [UnitOption(label: "Ω", scale: 1),
                           UnitOption(label: "kΩ", scale: 1_000)]
        case .power:      [UnitOption(label: "W", scale: 1)]
        case .voltage:    [UnitOption(label: "V", scale: 1)]
        }
    }

    var hasMulitpleUnits: Bool { unitOptions.count > 1 }

    var primaryFormula: String {
        switch self {
        case .power:      "P = V × I"
        case .voltage:    "V = I × R"
        case .current:    "I = V / R"
        case .resistance: "R = V / I"
        }
    }

    var formulaDescriptions: [String] {
        switch self {
        case .voltage:    ["V = I × R", "V = P / I", "V = √(P × R)"]
        case .current:    ["I = V / R", "I = P / V", "I = √(P / R)"]
        case .resistance: ["R = V / I", "R = P / I²", "R = V² / P"]
        case .power:      ["P = V × I", "P = I² × R", "P = V² / R"]
        }
    }

    /// Valid two-input combinations that can solve for this quadrant.
    var inputPairs: [(OhmsQuadrant, OhmsQuadrant)] {
        switch self {
        case .voltage:    [(.current, .resistance), (.power, .current), (.power, .resistance)]
        case .current:    [(.voltage, .resistance), (.power, .voltage), (.power, .resistance)]
        case .resistance: [(.voltage, .current), (.power, .current), (.voltage, .power)]
        case .power:      [(.voltage, .current), (.current, .resistance), (.voltage, .resistance)]
        }
    }

    var legendDescription: String {
        switch self {
        case .power:      "Energy consumed per second"
        case .voltage:    "Electrical pressure between two points"
        case .current:    "Flow of electrons through a conductor"
        case .resistance: "Opposition to current flow"
        }
    }

    var measurementTips: [String] {
        switch self {
        case .voltage: [
            "Set meter to V (DC or AC)",
            "Probe across the component in parallel",
            "Safe to measure on a live circuit",
        ]
        case .current: [
            "Set meter to A, start at highest range",
            "Break the circuit and measure in series",
            "Check the fuse rating before measuring",
        ]
        case .resistance: [
            "Set meter to Ω",
            "Disconnect power first!",
            "Measure across the isolated component",
        ]
        case .power: [
            "Typically calculated: P = V × I",
            "Use a clamp meter for real-time AC wattage",
            "Verify both V and I for accurate results",
        ]
        }
    }

    /// Center angle (degrees) for positioning on the wheel surface, measured from +X in the XZ plane.
    var angle: Float {
        switch self {
        case .power:      45
        case .voltage:    135
        case .current:    225
        case .resistance: 315
        }
    }
}
