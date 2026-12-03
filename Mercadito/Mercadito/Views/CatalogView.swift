import SwiftUI

struct CatalogView: View {
    @Environment(CartStore.self) private var store
    @State private var search = ""
    @State private var category = "Todas"

    private var categories: [String] { ["Todas"] + Set(store.products.map(\.category)).sorted() }

    private var filtered: [Product] {
        store.products.filter {
            (category == "Todas" || $0.category == category) &&
            (search.isEmpty || $0.title.localizedCaseInsensitiveContains(search))
        }
    }

    var body: some View {
        NavigationStack {
            Group {
                if store.isLoading && store.products.isEmpty {
                    ProgressView("Cargando catálogo…")
                } else if let err = store.errorMessage, store.products.isEmpty {
                    ContentUnavailableView("Sin conexión", systemImage: "wifi.slash", description: Text(err))
                } else {
                    ScrollView {
                        Picker("Categoría", selection: $category) {
                            ForEach(categories, id: \.self) { Text($0.capitalized) }
                        }
                        .pickerStyle(.menu)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.horizontal)

                        LazyVGrid(columns: [GridItem(.adaptive(minimum: 160), spacing: 12)], spacing: 12) {
                            ForEach(filtered) { product in
                                NavigationLink(value: product) { ProductCard(product: product) }
                                    .buttonStyle(.plain)
                            }
                        }
                        .padding()
                    }
                    .refreshable { await store.loadProducts() }
                }
            }
            .navigationTitle("Mercadito")
            .searchable(text: $search, prompt: "Buscar productos")
            .navigationDestination(for: Product.self) { ProductDetailView(product: $0) }
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Text("1 USD = \(store.usdToMXN, specifier: "%.2f") MXN")
                        .font(.caption).foregroundStyle(.secondary)
                }
            }
            .task { if store.products.isEmpty { await store.loadProducts() } }
        }
    }
}

struct ProductCard: View {
    @Environment(CartStore.self) private var store
    let product: Product

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            AsyncImage(url: product.image) { img in
                img.resizable().scaledToFit()
            } placeholder: { ProgressView() }
            .frame(height: 130)
            .frame(maxWidth: .infinity)
            .padding(8)
            .background(Color(uiColor: .systemBackground), in: .rect(cornerRadius: 12))

            Text(product.title)
                .font(.subheadline.weight(.medium))
                .lineLimit(2)
                .foregroundStyle(.primary)

            HStack {
                Text(store.mxn(product.price).mxnText)
                    .font(.subheadline.bold())
                    .foregroundStyle(.primary)
                Spacer()
                Button { store.add(product) } label: {
                    Image(systemName: "plus")
                        .font(.caption.weight(.semibold))
                        .padding(6)
                        .background(Color.primary.opacity(0.08), in: .circle)
                        .foregroundStyle(.primary)
                }
            }
        }
        .padding(12)
        .background(Color(uiColor: .secondarySystemGroupedBackground), in: .rect(cornerRadius: 16))
        .overlay(
            RoundedRectangle(cornerRadius: 16)
                .stroke(Color.primary.opacity(0.06), lineWidth: 1)
        )
    }
}

struct ProductDetailView: View {
    @Environment(CartStore.self) private var store
    @Environment(MotionManager.self) private var motion
    let product: Product
    @State private var added = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                // Efecto 3D con el GIROSCOPIO: la imagen se inclina al mover el iPhone
                AsyncImage(url: product.image) { img in
                    img.resizable().scaledToFit()
                } placeholder: { ProgressView() }
                .frame(height: 280)
                .frame(maxWidth: .infinity)
                .padding()
                .background(Color(uiColor: .systemBackground), in: .rect(cornerRadius: 24))
                .shadow(color: .black.opacity(0.12), radius: 14,
                        x: motion.roll * 16, y: motion.pitch * 16)
                .rotation3DEffect(.radians(motion.roll * 0.4), axis: (x: 0, y: 1, z: 0))
                .rotation3DEffect(.radians(-(motion.pitch - 0.6) * 0.3), axis: (x: 1, y: 0, z: 0))
                .animation(.easeOut(duration: 0.1), value: motion.roll)

                Text("Inclina tu iPhone para ver el producto en 3D")
                    .font(.caption).foregroundStyle(.secondary)

                Text(product.title).font(.title2.bold())
                if let r = product.rating {
                    Label("\(r.rate, specifier: "%.1f") (\(r.count) reseñas)", systemImage: "star.fill")
                        .foregroundStyle(.secondary)
                }
                Text(store.mxn(product.price).mxnText).font(.title.bold()).foregroundStyle(.primary)
                Text(product.description).foregroundStyle(.secondary).font(.callout)

                ShareLink(item: product.image, subject: Text(product.title),
                          message: Text("Mira esto en Mercadito")) {
                    Label("Compartir", systemImage: "square.and.arrow.up")
                        .foregroundStyle(.secondary)
                }
            }
            .padding()
        }
        .safeAreaInset(edge: .bottom) {
            Button {
                store.add(product)
                added = true
            } label: {
                Label(added ? "¡Agregado!" : "Agregar al carrito", systemImage: added ? "checkmark" : "cart.badge.plus")
                    .frame(maxWidth: .infinity)
                    .foregroundStyle(Color(uiColor: .systemBackground))
            }
            .buttonStyle(.borderedProminent)
            .tint(.primary)
            .controlSize(.large)
            .padding()
            .sensoryFeedback(.success, trigger: added)
        }
    }
}
