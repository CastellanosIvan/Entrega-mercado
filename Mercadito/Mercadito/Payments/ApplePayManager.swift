import PassKit

/// Pasarela 1: Apple Pay (PassKit).
/// Requiere: capacidad "Apple Pay" en Signing & Capabilities y un Merchant ID.
/// En el simulador funciona con tarjetas de prueba sin cobrar nada.
final class ApplePayManager: NSObject, PKPaymentAuthorizationControllerDelegate {
    static let merchantID = "merchant.com.tuequipo.mercadito"   // ← cámbialo por el tuyo

    private var completion: ((Bool) -> Void)?
    private var success = false

    static var canPay: Bool {
        PKPaymentAuthorizationController.canMakePayments(usingNetworks: [.visa, .masterCard, .amex])
    }

    func pay(items: [CartItem], subtotal: Double, shipping: Double,
             rate: Double, completion: @escaping (Bool) -> Void) {
        self.completion = completion
        self.success = false

        var summary = items.map {
            PKPaymentSummaryItem(label: "\($0.quantity)× \($0.product.title.prefix(25))",
                                 amount: NSDecimalNumber(value: $0.product.price * rate * Double($0.quantity)))
        }
        summary.append(PKPaymentSummaryItem(label: "Envío", amount: NSDecimalNumber(value: shipping)))
        summary.append(PKPaymentSummaryItem(label: "Mercadito", amount: NSDecimalNumber(value: subtotal + shipping)))

        let request = PKPaymentRequest()
        request.merchantIdentifier = Self.merchantID
        request.countryCode = "MX"
        request.currencyCode = "MXN"
        request.supportedNetworks = [.visa, .masterCard, .amex]
        request.merchantCapabilities = .threeDSecure
        request.paymentSummaryItems = summary
        request.requiredShippingContactFields = [.name, .emailAddress]

        let controller = PKPaymentAuthorizationController(paymentRequest: request)
        controller.delegate = self
        controller.present { presented in
            // Si no hay Merchant ID configurado (cuenta gratuita de Apple), la hoja no aparece.
            // MODO DEMO: se simula el pago para poder presentar el proyecto.
            if !presented {
                DispatchQueue.main.async { completion(Self.demoMode) }
            }
        }
    }

    /// Ponlo en `false` cuando tengas el Merchant ID y la capacidad Apple Pay configurados.
    static let demoMode = true

    func paymentAuthorizationController(_ controller: PKPaymentAuthorizationController,
                                        didAuthorizePayment payment: PKPayment,
                                        handler: @escaping (PKPaymentAuthorizationResult) -> Void) {
        // En producción: enviar payment.token.paymentData a tu backend / procesador (Stripe, Conekta, etc.)
        success = true
        handler(PKPaymentAuthorizationResult(status: .success, errors: nil))
    }

    func paymentAuthorizationControllerDidFinish(_ controller: PKPaymentAuthorizationController) {
        controller.dismiss { [weak self] in
            guard let self else { return }
            DispatchQueue.main.async { self.completion?(self.success) }
        }
    }
}
