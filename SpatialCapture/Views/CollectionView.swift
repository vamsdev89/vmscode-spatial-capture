import SwiftData
import SwiftUI
import UniformTypeIdentifiers

struct CollectionView: View {
    let collection: ScanCollection

    var body: some View {
        // Al borrar la colección, SwiftUI puede redibujar esta vista antes de cerrarla.
        if collection.modelContext != nil {
            CollectionContent(collection: collection)
        }
    }
}

private struct CollectionContent: View {
    @Environment(ScanLibrary.self) private var library
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    let collection: ScanCollection

    @State private var isScanning = false
    @State private var isPickingFile = false
    @State private var importedDraft: ImportedDraft?
    @State private var isEditing = false
    @State private var isConfirmingDelete = false
    @State private var errorMessage: String?

    var body: some View {
        ScrollView {
            if !collection.notes.isEmpty {
                Text(collection.notes)
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal)
            }
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 150), spacing: 16)], spacing: 22) {
                ForEach(collection.newestFirst) { object in
                    NavigationLink(value: object) {
                        ObjectTile(object: object, paper: collection.paper)
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding()
        }
        .overlay {
            if collection.objects.isEmpty {
                ContentUnavailableView(
                    "Sin objetos todavía", systemImage: "viewfinder",
                    description: Text("Escanea un objeto con la cámara o importa un archivo USDZ."))
            }
        }
        .safeAreaInset(edge: .bottom) { scanBar }
        .navigationTitle(collection.name)
        .toolbar {
            Menu("Más opciones", systemImage: "ellipsis.circle") {
                Button("Importar USDZ", systemImage: "square.and.arrow.down") { isPickingFile = true }
                Button("Editar colección", systemImage: "pencil") { isEditing = true }
                Button("Borrar colección", systemImage: "trash", role: .destructive) { isConfirmingDelete = true }
            }
        }
        .fullScreenCover(isPresented: $isScanning) { CaptureFlow(collection: collection) }
        .sheet(isPresented: $isEditing) { CollectionEditor(collection: collection) }
        .sheet(item: $importedDraft) { draft in
            NavigationStack {
                ObjectEditor(draft: draft.id, name: draft.name, collection: collection)
            }
            .interactiveDismissDisabled()
        }
        .fileImporter(isPresented: $isPickingFile, allowedContentTypes: [.usdz], onCompletion: importFile)
        .confirmationDialog("¿Borrar «\(collection.name)»?", isPresented: $isConfirmingDelete, titleVisibility: .visible) {
            Button("Borrar colección", role: .destructive, action: delete)
        } message: {
            Text("También se borran sus objetos, modelos y fotos. No se puede deshacer.")
        }
        .errorAlert($errorMessage)
    }

    private var scanBar: some View {
        VStack(spacing: 6) {
            Button { isScanning = true } label: {
                Label("Escanear objeto", systemImage: "viewfinder")
                    .font(.headline)
                    .frame(maxWidth: .infinity, minHeight: 34)
            }
            .buttonStyle(.borderedProminent)
            .disabled(!CaptureSupport.isAvailable)
            if !CaptureSupport.isAvailable {
                Text("Para escanear necesitas un iPhone Pro o iPad Pro con LiDAR. Aquí puedes importar archivos USDZ.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
            }
        }
        .padding()
        .background(.bar)
    }

    private func importFile(_ result: Result<URL, Error>) {
        Task {
            do {
                let source = try result.get()
                let isScoped = source.startAccessingSecurityScopedResource()
                defer { if isScoped { source.stopAccessingSecurityScopedResource() } }
                let storage = library.storage
                let id = try await Task.detached { try storage.createDraft(importing: source) }.value
                do {
                    _ = try await ModelScene.load(storage.draftModel(id))
                } catch {
                    storage.discardDraft(id)
                    throw error
                }
                importedDraft = ImportedDraft(id: id, name: source.deletingPathExtension().lastPathComponent)
            } catch {
                errorMessage = error.localizedDescription
            }
        }
    }

    private func delete() {
        do {
            try library.delete(collection, context: context)
            dismiss()
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}

private struct ImportedDraft: Identifiable {
    let id: UUID
    let name: String
}

private struct ObjectTile: View {
    let object: ScannedObject
    let paper: Paper

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            PaperSweep(paper: paper)
                .aspectRatio(0.85, contentMode: .fit)
                .overlay { ObjectThumbnail(object: object).padding(10) }
                .clipShape(.rect(cornerRadius: 6))
            VStack(alignment: .leading, spacing: 1) {
                Text(object.name).font(.headline).lineLimit(1)
                Text(object.category.title).font(.subheadline).foregroundStyle(.secondary)
            }
        }
        .contentShape(.rect)
        .accessibilityElement(children: .combine)
    }
}
