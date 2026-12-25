import SwiftData
import SwiftUI

struct CollectionEditor: View {
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss

    private let collection: ScanCollection?
    @State private var name: String
    @State private var notes: String
    @State private var paper: Paper
    @State private var errorMessage: String?

    init(collection: ScanCollection? = nil) {
        self.collection = collection
        _name = State(initialValue: collection?.name ?? "")
        _notes = State(initialValue: collection?.notes ?? "")
        _paper = State(initialValue: collection?.paper ?? .mandarina)
    }

    var body: some View {
        NavigationStack {
            Form {
                TextField("Nombre", text: $name)
                TextField("Notas", text: $notes, axis: .vertical)
                Section("Fondo") {
                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 84))], spacing: 14) {
                        ForEach(Paper.allCases) { option in
                            Button { paper = option } label: {
                                VStack(spacing: 6) {
                                    PaperSweep(paper: option)
                                        .frame(height: 60)
                                        .clipShape(.rect(cornerRadius: 6))
                                        .padding(3)
                                        .overlay {
                                            RoundedRectangle(cornerRadius: 9)
                                                .stroke(.tint, lineWidth: paper == option ? 3 : 0)
                                        }
                                    Text(option.title).font(.caption).foregroundStyle(.primary)
                                }
                            }
                            .buttonStyle(.plain)
                            .accessibilityAddTraits(paper == option ? .isSelected : [])
                        }
                    }
                    .padding(.vertical, 6)
                }
            }
            .navigationTitle(collection == nil ? "Nueva colección" : "Editar colección")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancelar") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Guardar", action: save).disabled(name.trimmed.isEmpty)
                }
            }
            .errorAlert($errorMessage)
        }
    }

    private func save() {
        if let collection {
            collection.name = name.trimmed
            collection.notes = notes.trimmed
            collection.paper = paper
        } else {
            context.insert(ScanCollection(name: name.trimmed, notes: notes.trimmed, paper: paper))
        }
        do {
            try context.save()
            dismiss()
        } catch {
            context.rollback()
            errorMessage = error.localizedDescription
        }
    }
}

extension String {
    var trimmed: String { trimmingCharacters(in: .whitespacesAndNewlines) }
}
