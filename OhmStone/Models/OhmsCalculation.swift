import Foundation
import SwiftData

@Model
final class OhmsCalculation {
    var timestamp: Date
    var targetQuadrant: String
    var result: Double
    var unit: String
    var formula: String

    init(targetQuadrant: String, result: Double, unit: String, formula: String) {
        self.timestamp = .now
        self.targetQuadrant = targetQuadrant
        self.result = result
        self.unit = unit
        self.formula = formula
    }

    var formattedResult: String {
        OhmsCalculator.formatResult(result, unit: unit)
    }
}
