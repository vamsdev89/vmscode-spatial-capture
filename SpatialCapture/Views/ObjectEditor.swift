import SwiftData
import SwiftUI

/// Formulario para guardar un borrador recién escaneado o importado, o editar un objeto existente.
/// Se presenta dentro de un `NavigationStack`.
struct ObjectEditor: View {
    private enum Target {
        case draft(UUID)
        case object(ScannedObject)
    }

    @Environment(ScanLibrary.self) private var library
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @Query(sort: \ScanCollection.name) private var collections: [ScanCollection]

    private let target: Target
    @State private var name: String
    @State private var category: ObjectCategory
    @State private var notes: String
    @State private var collection: ScanCollection
    @State private var isConfirmingDiscard = false
    @State private var errorMessage: String?

    init(draft: UUID, name: String = "", collection: ScanCollection) {
        target = .draft(draft)
        _name = State(initialValue: name)
        _category = State(initialValue: collection.newestFirst.first?.category ?? .otro)
        _notes = State(initialValue: "")
        _collection = State(initialValue: collection)
    }

    init(object: ScannedObject, collection: ScanCollection) {
        target = .object(object)
        _name = State(initialValue: object.name)
        _category = State(initialValue: object.category)
        _notes = State(initialValue: object.notes)
        _collection = State(initialValue: collection)
    }

    private var isDraft: Bool {
        if case .draft = target { true } else { false }
    }

    var body: some View {
        Form {
            TextField("Nombre", text: $name)
            Picker("Tipo", selection: $category) {
                ForEach(ObjectCategory.allCases) { Label($0.title, systemImage: $0.symbol).tag($0) }
            }
            Picker("Colección", selection: $collection) {
                ForEach(collections) { Text($0.name).tag($0) }
            }
            TextField("Notas", text: $notes, axis: .vertical)
        }
        .navigationTitle(isDraft ? "Guardar objeto" : "Editar objeto")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .cancellationAction) {
                Button(isDraft ? "Descartar" : "Cancelar") {
                    if isDraft { isConfirmingDiscard = true } else { dismiss() }
                }
            }
            ToolbarItem(placement: .confirmationAction) {
                Button("Guardar", action: save).disabled(name.trimmed.isEmpty)
            }
        }
        .confirmationDialog("¿Descartar este objeto?", isPresented: $isConfirmingDiscard, titleVisibility: .visible) {
            Button("Descartar", role: .destructive) {
                if case .draft(let id) = target { library.storage.discardDraft(id) }
                dismiss()
            }
        }
        .errorAlert($errorMessage)
    }

    private func save() {
        do {
            switch target {
            case .draft(let id):
                try library.save(draft: id, name: name.trimmed, category: category, notes: notes.trimmed,
                                 in: collection, context: context)
            case .object(let object):
                object.name = name.trimmed
                object.category = category
                object.notes = notes.trimmed
                object.collection = collection
                do {
                    try context.save()
                } catch {
                    context.rollback()
                    throw error
                }
            }
            dismiss()
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}
