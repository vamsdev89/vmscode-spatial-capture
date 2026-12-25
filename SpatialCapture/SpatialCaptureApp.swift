import SwiftData
import SwiftUI

@main
struct SpatialCaptureApp: App {
    @State private var library: ScanLibrary
    private let container: ModelContainer

    init() {
        #if DEBUG && targetEnvironment(simulator)
        if let folder = ProcessInfo.processInfo.environment["DEMO_MODELS"] {
            let demo = DemoData.make(modelsFolder: URL(filePath: folder))
            container = demo.container
            _library = State(initialValue: demo.library)
            return
        }
        #endif
        do {
            container = try ModelContainer(for: ScanCollection.self, ScannedObject.self)
        } catch {
            fatalError("No se pudo abrir la base de datos: \(error)")
        }
        let library = ScanLibrary()
        library.storage.discardAllDrafts()
        _library = State(initialValue: library)
    }

    var body: some Scene {
        WindowGroup {
            CollectionsView()
                .environment(library)
        }
        .modelContainer(container)
    }
}
