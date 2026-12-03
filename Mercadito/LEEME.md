# 🛍 Mercadito — Aplicación para Comercio Electrónico (Diseño Minimalista & Elegante)

## Cómo ejecutarlo en Xcode (Mac con Simulador de iPhone)
1. Abre esta carpeta `Mercadito/` en tu Mac.
2. Haz doble clic en el archivo **`Mercadito.xcodeproj`** (requiere **Xcode 15** o superior).
3. Arriba en la barra de herramientas de Xcode, selecciona un simulador de iPhone (por ejemplo, **iPhone 15**, **iPhone 15 Pro** o **iPhone 16**).
4. Presiona el botón **▶ (Play)** o el atajo **Cmd + R**.
5. Xcode compilará y abrirá automáticamente la aplicación en el Simulador de iPhone de macOS.

### Rediseño Minimalista & Neutro
- Nueva paleta sobria basada en tonalidades neutras (`Color.primary`, grises y tonos piedra), eliminando colores chillones en favor de una estética atemporal.
- Soporte nativo para modo claro y modo oscuro según el tema de iOS.
- Los permisos de cámara, GPS, Face ID, movimiento y fotos ya vienen configurados en el proyecto.
- Apple Pay corre en **modo demo** (simula el pago) para que funcione sin cuenta de desarrollador de pago.

**En un iPhone real:** en *Signing & Capabilities* elige tu Team (tu Apple ID) y,
si marca error de Bundle Identifier, cámbialo por algo único, p. ej. `com.tunombre.mercadito`.

## Qué cubre
| Requisito | Implementación |
|---|---|
| Servicios web JSON de terceros | Fake Store API (catálogo), ExchangeRate-API (USD→MXN), Open Food Facts (códigos de barras), PayPal REST, httpbin (subidas) |
| Transferencia de archivos | Subida multipart de JPG/PDF/JSON/CSV, descarga con progreso de PDF/JPG/JSON, importar/exportar, QuickLook, recibo PDF generado |
| Pasarelas de pago | Apple Pay (PassKit) y PayPal Sandbox |
| Sensores (5) | Acelerómetro (agitar = deshacer), giroscopio (producto en 3D), GPS (costo de envío), cámara (escáner), Face ID (confirmar pago) |

## Pruebas en el simulador
- **GPS:** menú *Features ▸ Location ▸ Custom Location*.
- **Face ID:** *Features ▸ Face ID ▸ Enrolled*, luego *Matching Face* cuando lo pida.
- **Escáner:** escribe un código, p. ej. `7501055300075` o `3017620422003`.
- **PayPal:** pon tu Client ID y Secret de <https://developer.paypal.com> (Sandbox) en `Payments/PayPalService.swift`.
- Acelerómetro, giroscopio y cámara funcionan de verdad solo en un iPhone físico.

## Estructura del proyecto
```
Mercadito/
├── App/        MercaditoApp.swift (@main), ContentView.swift (pestañas)
├── Models/     Models.swift (structs Codable para el JSON)
├── Services/   APIService.swift (APIs de terceros), CartStore.swift (carrito y pedidos)
├── Sensors/    MotionManager (acelerómetro + giroscopio), LocationManager (GPS), BiometricAuth (Face ID)
├── Payments/   ApplePayManager, PayPalService
├── Files/      FileTransferService (subir/descargar), ReceiptPDF (recibo en PDF)
└── Views/      CatalogView, ScannerView, CartView (+ Checkout), FilesView (+ Pedidos)
```
