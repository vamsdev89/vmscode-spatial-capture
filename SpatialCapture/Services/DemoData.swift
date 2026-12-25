#if DEBUG && targetEnvironment(simulator)
import Foundation
import SwiftData

/// Datos de muestra para las pruebas de interfaz: el simulador no tiene LiDAR.
@MainActor
enum DemoData {
    static func make(modelsFolder: URL) -> (container: ModelContainer, library: ScanLibrary) {
        do {
            let container = try ModelContainer(
                for: ScanCollection.self, ScannedObject.self,
                configurations: ModelConfiguration(isStoredInMemoryOnly: true))
            let library = ScanLibrary(storage: ScanStorage(root: .temporaryDirectory.appending(path: UUID().uuidString)))
            let context = container.mainContext

            let market = ScanCollection(name: "Mercado", notes: "Fruta de temporada", paper: .mandarina)
            let hats = ScanCollection(name: "Sombreros", paper: .cielo)
            context.insert(market)
            context.insert(hats)

            func add(_ file: String, _ name: String, _ category: ObjectCategory, to collection: ScanCollection) throws {
                let draft = try library.storage.createDraft(importing: modelsFolder.appending(path: file))
                try library.save(draft: draft, name: name, category: category, notes: "", in: collection, context: context)
            }
            try add("naranja.usdz", "Naranja", .fruta, to: market)
            try add("pera.usdz", "Pera", .fruta, to: market)
            try add("sombrero.usdz", "Sombrero de palma", .ropa, to: hats)
            return (container, library)
        } catch {
            fatalError("Datos de muestra: \(error)")
        }
    }
}
#endif
