import SwiftUI

/// Escanear y después guardar, en la misma pantalla completa.
struct CaptureFlow: View {
    let collection: ScanCollection
    @State private var draft: UUID?

    var body: some View {
        if let draft {
            NavigationStack { ObjectEditor(draft: draft, collection: collection) }
        } else {
            #if targetEnvironment(simulator)
            ContentUnavailableView("El simulador no puede escanear", systemImage: "viewfinder")
            #else
            ScannerView { draft = $0 }
            #endif
        }
    }
}
