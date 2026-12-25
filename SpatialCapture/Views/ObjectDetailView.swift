import QuickLook
import SwiftData
import SwiftUI

struct ObjectDetailView: View {
    let object: ScannedObject

    var body: some View {
        // Al borrar el objeto, SwiftUI puede redibujar esta vista antes de cerrarla.
        if object.modelContext != nil, let collection = object.collection {
            ObjectDetailContent(object: object, collection: collection)
        }
    }
}

private struct ObjectDetailContent: View {
    @Environment(ScanLibrary.self) private var library
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    let object: ScannedObject
    let collection: ScanCollection

    @State private var quickLookURL: URL?
    @State private var photosSize: Int64 = 0
    @State private var isEditing = false
    @State private var isConfirmingDelete = false
    @State private var isConfirmingPhotos = false
    @State private var errorMessage: String?

    private var model: URL { library.storage.model(object.id) }

    var body: some View {
        // Leer el estado hace que la vista se actualice cuando el modelo queda listo.
        let status = library.builds[object.id]
        let hasModel = library.storage.hasModel(object.id)

        VStack(spacing: 0) {
            ZStack {
                PaperSweep(paper: collection.paper).ignoresSafeArea(edges: .top)
                if hasModel {
                    ModelViewer(url: model)
                } else {
                    BuildProgress(status: status) { library.build(object.id) }
                }
            }
            .frame(maxHeight: .infinity)

            VStack(alignment: .leading, spacing: 14) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(object.name).font(.title.weight(.semibold))
                    Label(object.category.title, systemImage: object.category.symbol)
                        .foregroundStyle(.secondary)
                    if !object.notes.isEmpty {
                        Text(object.notes).lineLimit(4).padding(.top, 4)
                    }
                }
                Button { quickLookURL = model } label: {
                    Label("Ver en tu espacio", systemImage: "arkit")
                        .font(.headline)
                        .frame(maxWidth: .infinity, minHeight: 34)
                }
                .buttonStyle(.borderedProminent)
                .disabled(!hasModel)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding()
        }
        .navigationBarTitleDisplayMode(.inline)
        .toolbarBackground(.hidden, for: .navigationBar)
        .toolbar {
            if hasModel {
                ShareLink(item: model) { Label("Compartir modelo", systemImage: "square.and.arrow.up") }
            }
            Menu("Más opciones", systemImage: "ellipsis.circle") {
                Button("Editar objeto", systemImage: "pencil") { isEditing = true }
                if hasModel, photosSize > 0 {
                    Button("Borrar fotos originales (\(photosSize.formatted(.byteCount(style: .file))))",
                           systemImage: "photo.stack", role: .destructive) { isConfirmingPhotos = true }
                }
                Button("Borrar objeto", systemImage: "trash", role: .destructive) { isConfirmingDelete = true }
            }
        }
        .quickLookPreview($quickLookURL)
        .sheet(isPresented: $isEditing) {
            NavigationStack { ObjectEditor(object: object, collection: collection) }
        }
        .confirmationDialog("¿Borrar «\(object.name)»?", isPresented: $isConfirmingDelete, titleVisibility: .visible) {
            Button("Borrar objeto", role: .destructive, action: delete)
        } message: {
            Text("Se borran el modelo y sus fotos. No se puede deshacer.")
        }
        .confirmationDialog("¿Borrar las fotos originales?", isPresented: $isConfirmingPhotos, titleVisibility: .visible) {
            Button("Borrar fotos", role: .destructive, action: deletePhotos)
        } message: {
            Text("El modelo se conserva, pero ya no podrás volver a crearlo con mejor calidad.")
        }
        .errorAlert($errorMessage)
        .task {
            let storage = library.storage, id = object.id
            photosSize = await Task.detached { storage.photosSize(id) }.value
        }
    }

    private func delete() {
        do {
            try library.delete(object, context: context)
            dismiss()
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    private func deletePhotos() {
        do {
            try library.storage.deletePhotos(object.id)
            photosSize = 0
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}

private struct BuildProgress: View {
    let status: ScanLibrary.BuildStatus?
    let build: () -> Void

    var body: some View {
        VStack(spacing: 14) {
            switch status {
            case .queued:
                ProgressView()
                Text("En espera de otro modelo")
            case .building(let fraction):
                ProgressView(value: fraction)
                Text("Creando modelo, \(fraction.formatted(.percent.precision(.fractionLength(0))))")
                    .monospacedDigit()
                Text("Mantén la app abierta hasta que termine.").font(.footnote)
            case .failed(let message):
                Text("No se pudo crear el modelo").font(.headline)
                Text(message).font(.footnote)
                Button("Reintentar", action: build).buttonStyle(.borderedProminent)
            case nil:
                Text("Las fotos están guardadas, falta crear el modelo.")
                Button("Crear modelo", action: build).buttonStyle(.borderedProminent)
            }
        }
        .multilineTextAlignment(.center)
        .foregroundStyle(.black.opacity(0.8))
        .frame(maxWidth: 280)
        .padding()
    }
}
