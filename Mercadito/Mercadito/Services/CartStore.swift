import Foundation
import Observation

/// Estado global: catálogo, carrito, pedidos. Persiste pedidos en JSON en Documents.
@Observable
final class CartStore {
    var products: [Product] = []
    var items: [CartItem] = []
    var orders: [Order] = []
    var usdToMXN: Double = 18.0
    var isLoading = false
    var errorMessage: String?

    /// Último artículo eliminado — se recupera agitando el iPhone (acelerómetro).
    private(set) var lastRemoved: CartItem?

    private let ordersURL = URL.documentsDirectory.appending(path: "orders.json")

    init() { loadOrders() }

    // MARK: Red
    func loadProducts() async {
        isLoading = true
        defer { isLoading = false }
        do { products = try await APIService.shared.fetchProducts() }
        catch { errorMessage = error.localizedDescription }
    }

    func loadExchangeRate() async {
        if let rate = try? await APIService.shared.fetchUSDtoMXN() { usdToMXN = rate }
    }

    // MARK: Precios
    func mxn(_ usd: Double) -> Double { usd * usdToMXN }
    var subtotalMXN: Double { items.reduce(0) { $0 + mxn($1.product.price) * Double($1.quantity) } }
    var itemCount: Int { items.reduce(0) { $0 + $1.quantity } }

    // MARK: Carrito
    func add(_ product: Product) {
        if let i = items.firstIndex(where: { $0.product.id == product.id }) {
            items[i].quantity += 1
        } else {
            items.append(CartItem(product: product, quantity: 1))
        }
    }

    func remove(_ item: CartItem) {
        lastRemoved = item
        items.removeAll { $0.id == item.id }
    }

    func undoRemove() -> Bool {
        guard let item = lastRemoved else { return false }
        items.append(item)
        lastRemoved = nil
        return true
    }

    func setQuantity(_ q: Int, for item: CartItem) {
        guard let i = items.firstIndex(of: item) else { return }
        if q <= 0 { remove(item) } else { items[i].quantity = q }
    }

    // MARK: Pedidos
    func placeOrder(method: PaymentMethod, shipping: Double, address: String) -> Order {
        var order = Order(id: UUID(), date: .now, items: items, subtotalMXN: subtotalMXN,
                          shippingMXN: shipping, method: method, address: address)
        order.receiptFileName = try? ReceiptPDF.generate(for: order).lastPathComponent
        orders.insert(order, at: 0)
        items.removeAll()
        saveOrders()
        return order
    }

    private func saveOrders() {
        let encoder = JSONEncoder()
        encoder.outputFormatting = .prettyPrinted
        try? encoder.encode(orders).write(to: ordersURL)
    }

    private func loadOrders() {
        guard let data = try? Data(contentsOf: ordersURL) else { return }
        orders = (try? JSONDecoder().decode([Order].self, from: data)) ?? []
    }
}

extension Double {
    var mxnText: String { formatted(.currency(code: "MXN")) }
}
