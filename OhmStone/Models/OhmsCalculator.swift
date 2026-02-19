import Foundation

struct OhmsCalculator {

    static func solve(
        for target: OhmsQuadrant,
        using input1: (quadrant: OhmsQuadrant, value: Double),
        and input2: (quadrant: OhmsQuadrant, value: Double)
    ) -> Double? {
        let inputs = Set([input1.quadrant, input2.quadrant])

        func val(_ q: OhmsQuadrant) -> Double? {
            if input1.quadrant == q { return input1.value }
            if input2.quadrant == q { return input2.value }
            return nil
        }

        switch target {

        case .voltage:
            if inputs == [.current, .resistance],
               let i = val(.current), let r = val(.resistance) {
                return i * r                                   // V = I × R
            }
            if inputs == [.power, .current],
               let p = val(.power), let i = val(.current), i != 0 {
                return p / i                                   // V = P / I
            }
            if inputs == [.power, .resistance],
               let p = val(.power), let r = val(.resistance), p * r >= 0 {
                return sqrt(p * r)                             // V = √(P × R)
            }

        case .current:
            if inputs == [.voltage, .resistance],
               let v = val(.voltage), let r = val(.resistance), r != 0 {
                return v / r                                   // I = V / R
            }
            if inputs == [.power, .voltage],
               let p = val(.power), let v = val(.voltage), v != 0 {
                return p / v                                   // I = P / V
            }
            if inputs == [.power, .resistance],
               let p = val(.power), let r = val(.resistance), r != 0, p / r >= 0 {
                return sqrt(p / r)                             // I = √(P / R)
            }

        case .resistance:
            if inputs == [.voltage, .current],
               let v = val(.voltage), let i = val(.current), i != 0 {
                return v / i                                   // R = V / I
            }
            if inputs == [.power, .current],
               let p = val(.power), let i = val(.current), i != 0 {
                return p / (i * i)                             // R = P / I²
            }
            if inputs == [.voltage, .power],
               let v = val(.voltage), let p = val(.power), p != 0 {
                return (v * v) / p                             // R = V² / P
            }

        case .power:
            if inputs == [.voltage, .current],
               let v = val(.voltage), let i = val(.current) {
                return v * i                                   // P = V × I
            }
            if inputs == [.current, .resistance],
               let i = val(.current), let r = val(.resistance) {
                return (i * i) * r                             // P = I² × R
            }
            if inputs == [.voltage, .resistance],
               let v = val(.voltage), let r = val(.resistance), r != 0 {
                return (v * v) / r                             // P = V² / R
            }
        }

        return nil
    }

    // MARK: - Formatting

    static func formatResult(_ value: Double, unit: String) -> String {
        guard value.isFinite else { return "—" }

        let absVal = abs(value)
        let divisor: Double
        let prefix: String

        if absVal >= 1_000_000 {
            divisor = 1_000_000; prefix = "M"
        } else if absVal >= 1_000 {
            divisor = 1_000; prefix = "k"
        } else if absVal > 0 && absVal < 0.001 {
            divisor = 0.001; prefix = "m"
        } else {
            divisor = 1; prefix = ""
        }

        let scaled = value / divisor
        let absScaled = abs(scaled)
        let formatted: String

        if absScaled >= 100 {
            formatted = String(format: "%.1f", scaled)
        } else if absScaled >= 10 {
            formatted = String(format: "%.2f", scaled)
        } else {
            formatted = String(format: "%.3f", scaled)
        }

        return "\(formatted) \(prefix)\(unit)"
    }
}
