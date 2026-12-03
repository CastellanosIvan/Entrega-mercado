import UIKit

/// Genera el recibo del pedido como PDF en Documents (otro tipo de archivo que la app transfiere).
enum ReceiptPDF {
    static func generate(for order: Order) throws -> URL {
        let url = URL.documentsDirectory.appending(path: "Recibo-\(order.id.uuidString.prefix(8)).pdf")
        let page = CGRect(x: 0, y: 0, width: 612, height: 792)  // carta
        let renderer = UIGraphicsPDFRenderer(bounds: page)

        try renderer.writePDF(to: url) { ctx in
            ctx.beginPage()
            var y: CGFloat = 50
            func draw(_ text: String, size: CGFloat = 12, bold: Bool = false, color: UIColor = .black) {
                let font = bold ? UIFont.boldSystemFont(ofSize: size) : UIFont.systemFont(ofSize: size)
                let attr: [NSAttributedString.Key: Any] = [.font: font, .foregroundColor: color]
                let rect = CGRect(x: 50, y: y, width: 512, height: 200)
                let h = (text as NSString).boundingRect(with: rect.size, options: .usesLineFragmentOrigin,
                                                        attributes: attr, context: nil).height
                (text as NSString).draw(in: rect, withAttributes: attr)
                y += h + 8
            }

            draw("🛍 Mercadito", size: 26, bold: true, color: .black)
            draw("Recibo de compra", size: 15, bold: true)
            draw("Pedido: \(order.id.uuidString)")
            draw("Fecha: \(order.date.formatted(date: .long, time: .shortened))")
            draw("Pago: \(order.method.rawValue)")
            draw("Envío a: \(order.address.isEmpty ? "—" : order.address)")
            y += 10
            for item in order.items {
                let line = item.product.price * Double(item.quantity)
                draw("\(item.quantity) × \(item.product.title)  —  US$\(String(format: "%.2f", line))")
            }
            y += 10
            draw("Subtotal: \(order.subtotalMXN.mxnText)", bold: true)
            draw("Envío: \(order.shippingMXN.mxnText)", bold: true)
            draw("TOTAL: \(order.totalMXN.mxnText)", size: 18, bold: true, color: .black)
            y += 20
            draw("Gracias por tu compra. Este documento fue generado en el dispositivo.", size: 10, color: .gray)
        }
        return url
    }
}
