import SwiftUI
import PassKit

struct CartView: View {
    @Environment(CartStore.self) private var store
    @Environment(MotionManager.self) private var motion
    @State private var showCheckout = false
    @State private var toast: String?

    var body: some View {
        NavigationStack {
            Group {
                if store.items.isEmpty {
                    ContentUnavailableView("Tu carrito está vacío", systemImage: "cart",
                        description: Text("Tip: si borras algo por error, agita el iPhone para recuperarlo."))
                } else {
                    List {
                        ForEach(store.items) { item in
                            HStack {
                                AsyncImage(url: item.product.image) { $0.resizable().scaledToFit() } placeholder: { ProgressView() }
                                    .frame(width: 50, height: 50)
                                VStack(alignment: .leading) {
                                    Text(item.product.title).lineLimit(1)
                                    Text(store.mxn(item.product.price).mxnText).font(.caption).foregroundStyle(.secondary)
                                }
                                Spacer()
                                Stepper("\(item.quantity)", value: Binding(
                                    get: { item.quantity },
                                    set: { store.setQuantity($0, for: item) }), in: 0...20)
                                    .fixedSize()
                            }
                        }
                        .onDelete { idx in idx.map { store.items[$0] }.forEach(store.remove) }

                        Section {
                            LabeledContent("Subtotal", value: store.subtotalMXN.mxnText).bold()
                        }
                    }
                    .safeAreaInset(edge: .bottom) {
                        Button { showCheckout = true } label: {
                            Text("Pagar")
                                .bold()
                                .frame(maxWidth: .infinity)
                                .foregroundStyle(Color(uiColor: .systemBackground))
                        }
                        .buttonStyle(.borderedProminent)
                        .tint(.primary)
                        .controlSize(.large)
                        .padding()
                    }
                }
            }
            .navigationTitle("Carrito")
            .sheet(isPresented: $showCheckout) { CheckoutView() }
            .overlay(alignment: .top) {
                if let toast {
                    Text(toast).padding().background(.thinMaterial, in: .capsule)
                        .transition(.move(edge: .top).combined(with: .opacity))
                }
            }
            // ACELERÓMETRO: agitar = deshacer eliminación
            .onChange(of: motion.shakeCount) {
                if store.undoRemove() {
                    withAnimation { toast = "↩️ Artículo recuperado" }
                    Task { try? await Task.sleep(for: .seconds(2)); withAnimation { toast = nil } }
                }
            }
            .sensoryFeedback(.impact, trigger: motion.shakeCount)
        }
    }
}

struct CheckoutView: View {
    @Environment(CartStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    @State private var location = LocationManager()
    @State private var applePay = ApplePayManager()
    @State private var method: PaymentMethod = .applePay
    @State private var processing = false
    @State private var completed: Order?
    @State private var error: String?

    private var total: Double { store.subtotalMXN + location.shippingMXN }

    var body: some View {
        NavigationStack {
            Form {
                Section("Entrega (GPS)") {
                    if location.address.isEmpty {
                        Button("Usar mi ubicación actual", systemImage: "location.fill") { location.request() }
                    } else {
                        Label(location.address, systemImage: "mappin.and.ellipse")
                        if let d = location.distanceKm {
                            Text("A \(d, specifier: "%.1f") km del almacén").font(.caption).foregroundStyle(.secondary)
                        }
                    }
                }
                Section("Resumen") {
                    LabeledContent("Subtotal", value: store.subtotalMXN.mxnText)
                    LabeledContent("Envío", value: location.shippingMXN == 0 ? "Gratis" : location.shippingMXN.mxnText)
                    LabeledContent("Total", value: total.mxnText).bold()
                }
                Section("Método de pago") {
                    Picker("Método", selection: $method) {
                        ForEach(PaymentMethod.allCases, id: \.self) { Text($0.rawValue) }
                    }
                    .pickerStyle(.segmented)
                }
                Section {
                    if method == .applePay {
                        PayWithApplePayButton(.buy) { Task { await pay() } }
                            .frame(height: 48)
                            .disabled(processing)
                    } else {
                        Button { Task { await pay() } } label: {
                            Text("Pagar con PayPal").bold().frame(maxWidth: .infinity, minHeight: 40)
                        }
                        .buttonStyle(.borderedProminent).tint(Color(red: 0, green: 0.19, blue: 0.53))
                        .disabled(processing)
                    }
                    if processing { ProgressView("Procesando…") }
                    if let error { Text(error).foregroundStyle(.red) }
                } footer: {
                    Text("Se te pedirá Face ID antes de pagar.")
                }
            }
            .navigationTitle("Checkout")
            .toolbar { Button("Cerrar") { dismiss() } }
            .sheet(item: $completed, onDismiss: { dismiss() }) { OrderSuccessView(order: $0) }
        }
    }

    private func pay() async {
        error = nil
        // SENSOR: Face ID / Touch ID
        guard await BiometricAuth.authenticate() else { error = "Autenticación cancelada"; return }
        processing = true
        defer { processing = false }

        switch method {
        case .applePay:
            let ok = await withCheckedContinuation { cont in
                applePay.pay(items: store.items, subtotal: store.subtotalMXN,
                             shipping: location.shippingMXN, rate: store.usdToMXN) { cont.resume(returning: $0) }
            }
            if ok { finish(.applePay) } else { error = "Pago con Apple Pay no completado" }
        case .payPal:
            do {
                if try await PayPalService.shared.pay(totalMXN: total) { finish(.payPal) }
                else { error = "Pago con PayPal cancelado" }
            } catch { self.error = "PayPal: \(error.localizedDescription)" }
        }
    }

    private func finish(_ m: PaymentMethod) {
        completed = store.placeOrder(method: m, shipping: location.shippingMXN, address: location.address)
    }
}

struct OrderSuccessView: View {
    let order: Order
    var body: some View {
        VStack(spacing: 20) {
            Image(systemName: "checkmark.circle.fill")
                .font(.system(size: 72))
                .foregroundStyle(.primary)
                .symbolEffect(.bounce, value: true)
            Text("¡Pago exitoso!").font(.title.bold()).foregroundStyle(.primary)
            Text("Total: \(order.totalMXN.mxnText) con \(order.method.rawValue)")
                .font(.subheadline).foregroundStyle(.secondary)
            if let name = order.receiptFileName {
                ShareLink(item: URL.documentsDirectory.appending(path: name)) {
                    Label("Compartir recibo PDF", systemImage: "doc.richtext")
                        .frame(maxWidth: .infinity)
                        .foregroundStyle(Color(uiColor: .systemBackground))
                }
                .buttonStyle(.borderedProminent)
                .tint(.primary)
                .controlSize(.large)
            }
        }
        .padding(24)
        .presentationDetents([.medium])
    }
}
