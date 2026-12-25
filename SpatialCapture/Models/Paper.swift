import SwiftUI

/// Color del fondo de papel, como los rollos de un estudio de fotografía.
enum Paper: String, CaseIterable, Identifiable {
    case mandarina, mantequilla, musgo, cielo, ciruela, piedra

    var id: String { rawValue }
    var title: String { rawValue.capitalized }

    var color: Color {
        switch self {
        case .mandarina: Color(red: 0.94, green: 0.54, blue: 0.32)
        case .mantequilla: Color(red: 0.95, green: 0.82, blue: 0.45)
        case .musgo: Color(red: 0.55, green: 0.66, blue: 0.46)
        case .cielo: Color(red: 0.58, green: 0.75, blue: 0.90)
        case .ciruela: Color(red: 0.55, green: 0.37, blue: 0.57)
        case .piedra: Color(red: 0.70, green: 0.72, blue: 0.75)
        }
    }
}
