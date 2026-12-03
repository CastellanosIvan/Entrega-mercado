import SwiftUI
import VisionKit

/// SENSOR 5: Cámara — escaneo de códigos de barras con VisionKit.
/// El código se consulta en Open Food Facts (JSON) y se agrega al carrito.
struct ScannerView: View {
    @Environment(CartStore.self) private var store
    @State private var scanned: String?
    @State private var found: OpenFoodFactsResponse.OFFProduct?
    @State private var error: String?
    @State private var manualCode = ""
    private let hasCameraPermissionKey = Bundle.main.object(forInfoDictionaryKey: "NSCameraUsageDescription") != nil

    var body: some View {
        NavigationStack {
            VStack(spacing: 16) {
                if !hasCameraPermissionKey {
                    ContentUnavailableView("Falta permiso de cámara",
                        systemImage: "camera.badge.ellipsis",
                        description: Text("Agrega \"Privacy - Camera Usage Description\" en la pestaña Info del target. Mientras, escribe el código abajo."))
                        .frame(height: 220)
                } else if DataScannerViewController.isSupported && DataScannerViewController.isAvailable {
                    BarcodeScanner { code in
                        guard code != scanned else { return }
                        scanned = code
                        Task { await lookup(code) }
                    }
                    .frame(height: 300)
                    .clipShape(.rect(cornerRadius: 20))
                } else {
                    ContentUnavailableView("Cámara no disponible",
                        systemImage: "camera.fill",
                        description: Text("Usa un iPhone real o escribe el código abajo."))
                        .frame(height: 220)
                }

                HStack {
                    TextField("Código de barras (ej. 7501055300075)", text: $manualCode)
                        .keyboardType(.numberPad)
                        .textFieldStyle(.roundedBorder)
                    Button { Task { await lookup(manualCode) } } label: {
                        Text("Buscar")
                            .foregroundStyle(Color(uiColor: .systemBackground))
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(.primary)
                }

                if let p = found {
                    HStack(spacing: 12) {
                        AsyncImage(url: p.image_url) { $0.resizable().scaledToFit() } placeholder: { Color.gray.opacity(0.1) }
                            .frame(width: 70, height: 70)
                            .background(Color(uiColor: .systemBackground), in: .rect(cornerRadius: 8))
                        VStack(alignment: .leading, spacing: 2) {
                            Text(p.product_name ?? "Producto").bold().foregroundStyle(.primary)
                            Text(p.brands ?? "").font(.caption).foregroundStyle(.secondary)
                            Text(Double(39).mxnText).font(.subheadline.bold()).foregroundStyle(.primary)
                        }
                        Spacer()
                        Button { addScanned(p) } label: {
                            Text("Agregar")
                                .foregroundStyle(Color(uiColor: .systemBackground))
                        }
                        .buttonStyle(.borderedProminent)
                        .tint(.primary)
                    }
                    .padding()
                    .background(Color(uiColor: .secondarySystemGroupedBackground), in: .rect(cornerRadius: 16))
                    .overlay(
                        RoundedRectangle(cornerRadius: 16)
                            .stroke(Color.primary.opacity(0.06), lineWidth: 1)
                    )
                }
                if let error { Text(error).foregroundStyle(.red) }
                Spacer()
            }
            .padding()
            .navigationTitle("Escanear")
        }
    }

    private func lookup(_ code: String) async {
        error = nil; found = nil
        do { found = try await APIService.shared.lookupBarcode(code) }
        catch { self.error = error.localizedDescription }
    }

    /// Convierte el producto escaneado en un Product del catálogo (precio fijo de abarrotes).
    private func addScanned(_ p: OpenFoodFactsResponse.OFFProduct) {
        let code = scanned ?? manualCode
        let product = Product(
            id: abs(code.hashValue % 1_000_000) + 1000,
            title: p.product_name ?? "Producto escaneado",
            price: 39 / store.usdToMXN,
            description: p.brands ?? "",
            category: "abarrotes",
            image: p.image_url ?? URL(string: "https://via.placeholder.com/200")!,
            rating: nil)
        store.add(product)
        found = nil
    }
}

struct BarcodeScanner: UIViewControllerRepresentable {
    var onCode: (String) -> Void

    func makeUIViewController(context: Context) -> DataScannerViewController {
        let vc = DataScannerViewController(
            recognizedDataTypes: [.barcode(symbologies: [.ean13, .ean8, .upce, .qr])],
            qualityLevel: .balanced, isHighlightingEnabled: true)
        vc.delegate = context.coordinator
        return vc
    }

    func updateUIViewController(_ vc: DataScannerViewController, context: Context) {
        // Se inicia cuando la vista ya está en pantalla (iniciarlo antes falla en silencio)
        if !vc.isScanning { try? vc.startScanning() }
    }
    func makeCoordinator() -> Coordinator { Coordinator(onCode: onCode) }

    final class Coordinator: NSObject, DataScannerViewControllerDelegate {
        let onCode: (String) -> Void
        init(onCode: @escaping (String) -> Void) { self.onCode = onCode }

        func dataScanner(_ s: DataScannerViewController, didAdd items: [RecognizedItem], allItems: [RecognizedItem]) {
            for case .barcode(let b) in items { if let v = b.payloadStringValue { onCode(v) } }
        }
    }
}
