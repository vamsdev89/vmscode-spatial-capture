import Foundation
import SwiftData

/// Los archivos (modelo, miniatura y fotos) viven en `ScanStorage`, en una carpeta con el mismo `id`.
@Model
final class ScannedObject {
    @Attribute(.unique) var id: UUID
    var name: String
    var categoryRaw: String
    var notes: String
    var createdAt: Date
    var collection: ScanCollection?

    init(id: UUID, name: String, category: ObjectCategory, notes: String = "") {
        self.id = id
        self.name = name
        self.categoryRaw = category.rawValue
        self.notes = notes
        self.createdAt = .now
    }

    var category: ObjectCategory {
        get { ObjectCategory(rawValue: categoryRaw) ?? .otro }
        set { categoryRaw = newValue.rawValue }
    }
}

enum ObjectCategory: String, CaseIterable, Identifiable {
    case ropa, calzado, fruta, persona, otro

    var id: String { rawValue }

    var title: String {
        switch self {
        case .ropa: "Ropa"
        case .calzado: "Calzado"
        case .fruta: "Fruta"
        case .persona: "Persona"
        case .otro: "Otro"
        }
    }

    var symbol: String {
        switch self {
        case .ropa: "tshirt"
        case .calzado: "shoe"
        case .fruta: "carrot"
        case .persona: "figure.stand"
        case .otro: "cube"
        }
    }
}
