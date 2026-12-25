import Foundation
import SwiftData

@Model
final class ScanCollection {
    var name: String
    var notes: String
    var paperRaw: String
    var createdAt: Date

    @Relationship(deleteRule: .cascade, inverse: \ScannedObject.collection)
    var objects: [ScannedObject] = []

    init(name: String, notes: String = "", paper: Paper = .mandarina) {
        self.name = name
        self.notes = notes
        self.paperRaw = paper.rawValue
        self.createdAt = .now
    }

    var paper: Paper {
        get { Paper(rawValue: paperRaw) ?? .mandarina }
        set { paperRaw = newValue.rawValue }
    }

    var newestFirst: [ScannedObject] {
        objects.sorted { $0.createdAt > $1.createdAt }
    }
}
