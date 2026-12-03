import Foundation

/// Todos los servicios web de terceros (JSON) que consume la app.
enum APIError: LocalizedError {
    case badResponse(Int)
    case notFound
    var errorDescription: String? {
        switch self {
        case .badResponse(let code): "El servidor respondió con código \(code)"
        case .notFound: "No se encontró el producto"
        }
    }
}

struct APIService {
    static let shared = APIService()
    private let session = URLSession.shared
    private let decoder = JSONDecoder()

    /// Petición GET genérica que decodifica cualquier tipo Decodable.
    private func get<T: Decodable>(_ url: URL) async throws -> T {
        let (data, response) = try await session.data(from: url)
        if let http = response as? HTTPURLResponse, !(200...299).contains(http.statusCode) {
            throw APIError.badResponse(http.statusCode)
        }
        return try decoder.decode(T.self, from: data)
    }

    // 1) Catálogo — Fake Store API
    func fetchProducts() async throws -> [Product] {
        try await get(URL(string: "https://fakestoreapi.com/products")!)
    }

    func fetchCategories() async throws -> [String] {
        try await get(URL(string: "https://fakestoreapi.com/products/categories")!)
    }

    // 2) Tipo de cambio USD → MXN — ExchangeRate-API (gratis, sin llave)
    func fetchUSDtoMXN() async throws -> Double {
        let res: ExchangeRateResponse = try await get(URL(string: "https://open.er-api.com/v6/latest/USD")!)
        return res.rates["MXN"] ?? 18.0
    }

    // 3) Productos por código de barras — Open Food Facts
    func lookupBarcode(_ code: String) async throws -> OpenFoodFactsResponse.OFFProduct {
        let url = URL(string: "https://world.openfoodfacts.org/api/v2/product/\(code).json?fields=product_name,brands,image_url")!
        let res: OpenFoodFactsResponse = try await get(url)
        guard res.status == 1, let p = res.product else { throw APIError.notFound }
        return p
    }
}
