import SwiftData
import SwiftUI

struct CollectionsView: View {
    @Query(sort: \ScanCollection.createdAt, order: .reverse) private var collections: [ScanCollection]
    @State private var isCreating = false

    var body: some View {
        NavigationStack {
            ScrollView {
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 300), spacing: 20)], spacing: 28) {
                    ForEach(collections) { collection in
                        NavigationLink(value: collection) {
                            CollectionTile(collection: collection)
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding()
            }
            .overlay {
                if collections.isEmpty {
                    ContentUnavailableView {
                        Label("Crea tu primera colección", systemImage: "square.stack.3d.up")
                    } description: {
                        Text("Agrupa tus escaneos: una línea de zapatos, la ropa de temporada, la fruta del mercado.")
                    } actions: {
                        Button("Crear colección") { isCreating = true }
                            .buttonStyle(.borderedProminent)
                    }
                }
            }
            .navigationTitle("Colecciones")
            .navigationDestination(for: ScanCollection.self) { CollectionView(collection: $0) }
            .navigationDestination(for: ScannedObject.self) { ObjectDetailView(object: $0) }
            .toolbar {
                Button("Crear colección", systemImage: "plus") { isCreating = true }
            }
            .sheet(isPresented: $isCreating) { CollectionEditor() }
        }
    }
}

private struct CollectionTile: View {
    let collection: ScanCollection

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            PaperSweep(paper: collection.paper)
                .frame(height: 190)
                .overlay {
                    HStack(spacing: -12) {
                        ForEach(collection.newestFirst.prefix(3)) { ObjectThumbnail(object: $0) }
                    }
                    .padding(.horizontal, 12)
                    .padding(.top, 24)
                }
                .clipShape(.rect(cornerRadius: 6))
            VStack(alignment: .leading, spacing: 2) {
                Text(collection.name)
                    .font(.title2.weight(.semibold))
                Text(collection.objects.count == 1 ? "1 objeto" : "\(collection.objects.count) objetos")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
        }
        .contentShape(.rect)
        .accessibilityElement(children: .combine)
    }
}
