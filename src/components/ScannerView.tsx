import React, { useState, useRef, useEffect } from 'react';
import { Product } from '../types';
import { APIService } from '../services/api';
import { formatMXN } from '../utils/shopLogic';
import { Camera, Search, Plus, Check, RefreshCw } from 'lucide-react';

interface ScannerViewProps {
  exchangeRate: number;
  onAddToCart: (p: Product) => void;
}

export const ScannerView: React.FC<ScannerViewProps> = ({ exchangeRate, onAddToCart }) => {
  const [barcodeInput, setBarcodeInput] = useState('');
  const [isSearching, setIsSearching] = useState(false);
  const [errorMessage, setErrorMessage] = useState<string | null>(null);
  const [foundProduct, setFoundProduct] = useState<{
    product_name?: string;
    brands?: string;
    image_url?: string;
    categories?: string;
    barcode: string;
  } | null>(null);
  const [cameraActive, setCameraActive] = useState(false);
  const [hasCameraPermission, setHasCameraPermission] = useState<boolean | null>(null);
  const [added, setAdded] = useState(false);

  const videoRef = useRef<HTMLVideoElement>(null);

  // Iniciar/Detener cámara
  useEffect(() => {
    let stream: MediaStream | null = null;

    if (cameraActive) {
      navigator.mediaDevices
        ?.getUserMedia({ video: { facingMode: 'environment' } })
        .then((s) => {
          stream = s;
          setHasCameraPermission(true);
          if (videoRef.current) {
            videoRef.current.srcObject = s;
          }
        })
        .catch(() => {
          setHasCameraPermission(false);
          setCameraActive(false);
        });
    }

    return () => {
      if (stream) {
        stream.getTracks().forEach((track) => track.stop());
      }
    };
  }, [cameraActive]);

  const handleLookup = async (codeToLookup: string) => {
    const code = codeToLookup.trim();
    if (!code) return;

    setIsSearching(true);
    setErrorMessage(null);
    setFoundProduct(null);

    try {
      const res = await APIService.lookupBarcode(code);
      if (res && res.product_name) {
        setFoundProduct({
          ...res,
          barcode: code,
        });
      } else {
        setErrorMessage('Producto no encontrado en la base de datos de Open Food Facts.');
      }
    } catch {
      setErrorMessage('Error al consultar el servicio de códigos de barras.');
    } finally {
      setIsSearching(false);
    }
  };

  const handleAddFoundProduct = () => {
    if (!foundProduct) return;

    // Precio fijo estándar para abarrotes escaneados (39 MXN aprox, convertido a USD)
    const fixedPriceMXN = 39.0;
    const priceUSD = fixedPriceMXN / exchangeRate;

    const newProduct: Product = {
      id: Math.abs(parseInt(foundProduct.barcode.slice(-6), 10) || Math.floor(Math.random() * 900000) + 100000),
      title: foundProduct.product_name || 'Producto Escaneado',
      price: priceUSD,
      description: `${foundProduct.brands || 'Abarrotes'} · Código: ${foundProduct.barcode}`,
      category: 'abarrotes',
      image: foundProduct.image_url || 'https://images.unsplash.com/photo-1542838132-92c53300491e?w=500&auto=format&fit=crop&q=80',
      rating: { rate: 4.8, count: 18 },
    };

    onAddToCart(newProduct);
    setAdded(true);
    setTimeout(() => {
      setAdded(false);
      setFoundProduct(null);
      setBarcodeInput('');
    }, 2000);
  };

  const sampleCodes = [
    { code: '7501055300075', label: 'Galletas Marías 170g' },
    { code: '3017620422003', label: 'Nutella 350g' },
    { code: '7501000111208', label: 'Coca-Cola 600ml' },
  ];

  return (
    <div className="max-w-3xl mx-auto px-4 py-8 space-y-8">
      {/* Title Header */}
      <div className="text-center space-y-2">
        <p className="text-xs uppercase tracking-widest text-stone-500 font-medium">
          Sensor de Cámara & Base de Datos
        </p>
        <h2 className="text-2xl font-semibold tracking-tight text-stone-900 dark:text-stone-100">
          Escáner de Códigos de Barra
        </h2>
        <p className="text-xs text-stone-500 max-w-md mx-auto">
          Consulta en tiempo real con Open Food Facts e integra productos instantáneamente a tu cesta.
        </p>
      </div>

      {/* Camera / Viewfinder Box */}
      <div className="relative bg-white dark:bg-stone-900 rounded-xl border border-stone-200 dark:border-stone-800 p-6 flex flex-col items-center justify-center overflow-hidden">
        {cameraActive ? (
          <div className="relative w-full aspect-video max-w-md bg-black rounded-lg overflow-hidden flex items-center justify-center">
            <video
              ref={videoRef}
              autoPlay
              playsInline
              muted
              className="w-full h-full object-cover"
            />
            {/* Viewfinder Overlay with scan laser line */}
            <div className="absolute inset-0 pointer-events-none flex flex-col items-center justify-center">
              <div className="w-56 h-36 border-2 border-stone-100/70 rounded-lg relative overflow-hidden">
                <div className="absolute left-0 right-0 h-[2px] bg-stone-100/90 shadow-[0_0_8px_rgba(255,255,255,0.8)] animate-pulse top-1/2 -translate-y-1/2" />
              </div>
              <span className="text-[11px] text-white/90 mt-2 bg-black/50 px-2 py-0.5 rounded">
                Apunta hacia el código de barras
              </span>
            </div>
          </div>
        ) : (
          <div className="w-full max-w-md py-12 px-6 flex flex-col items-center text-center bg-stone-50 dark:bg-stone-950/50 rounded-lg border border-dashed border-stone-200 dark:border-stone-800">
            <Camera className="w-8 h-8 text-stone-400 mb-3" />
            <h3 className="text-xs font-semibold text-stone-800 dark:text-stone-200">
              Escaneo óptico en tiempo real
            </h3>
            <p className="text-[11px] text-stone-500 max-w-xs mt-1 mb-4">
              Activa la cámara de tu dispositivo o introduce manualmente cualquier código de barras comercial.
            </p>
            <button
              onClick={() => setCameraActive(true)}
              className="px-4 py-2 text-xs font-medium text-stone-900 dark:text-stone-100 bg-white dark:bg-stone-800 border border-stone-200 dark:border-stone-700 hover:bg-stone-100 dark:hover:bg-stone-700 rounded-md transition-colors cursor-pointer"
            >
              Iniciar visor de cámara
            </button>
            {hasCameraPermission === false && (
              <p className="text-[11px] text-stone-500 mt-2">
                Permiso de cámara no disponible. Puedes usar los códigos de prueba abajo.
              </p>
            )}
          </div>
        )}

        {cameraActive && (
          <button
            onClick={() => setCameraActive(false)}
            className="mt-4 text-xs text-stone-500 hover:text-stone-800 dark:hover:text-stone-200 transition-colors cursor-pointer"
          >
            Cerrar cámara
          </button>
        )}
      </div>

      {/* Manual Input Form */}
      <div className="bg-white dark:bg-stone-900 rounded-xl border border-stone-200 dark:border-stone-800 p-6 space-y-4">
        <label htmlFor="barcode-input" className="block text-xs font-medium text-stone-700 dark:text-stone-300">
          Entrada manual de código
        </label>
        <div className="flex gap-2">
          <input
            id="barcode-input"
            type="text"
            value={barcodeInput}
            onChange={(e) => setBarcodeInput(e.target.value)}
            onKeyDown={(e) => {
              if (e.key === 'Enter') handleLookup(barcodeInput);
            }}
            placeholder="Ejemplo: 7501055300075"
            className="flex-1 px-3.5 py-2 text-xs bg-stone-50 dark:bg-stone-950 border border-stone-200 dark:border-stone-800 rounded-md focus:outline-none focus:ring-1 focus:ring-stone-400 font-mono text-stone-900 dark:text-stone-100"
          />
          <button
            onClick={() => handleLookup(barcodeInput)}
            disabled={isSearching || !barcodeInput.trim()}
            className="px-4 py-2 text-xs font-medium text-white bg-stone-900 hover:bg-stone-800 dark:bg-stone-100 dark:text-stone-900 dark:hover:bg-stone-200 rounded-md disabled:opacity-50 transition-colors flex items-center gap-1.5 cursor-pointer"
          >
            {isSearching ? (
              <RefreshCw className="w-3.5 h-3.5 animate-spin" />
            ) : (
              <Search className="w-3.5 h-3.5" />
            )}
            <span>Buscar</span>
          </button>
        </div>

        {/* Quick Test Samples */}
        <div className="pt-2">
          <p className="text-[11px] text-stone-400 dark:text-stone-500 mb-2">
            Códigos de prueba recomendados:
          </p>
          <div className="flex flex-wrap gap-2">
            {sampleCodes.map((item) => (
              <button
                key={item.code}
                onClick={() => {
                  setBarcodeInput(item.code);
                  handleLookup(item.code);
                }}
                className="text-xs px-2.5 py-1 rounded bg-stone-100 dark:bg-stone-800 text-stone-600 dark:text-stone-300 hover:text-stone-900 dark:hover:text-stone-100 hover:bg-stone-200 dark:hover:bg-stone-700 transition-colors cursor-pointer"
              >
                <span className="font-mono text-[10px] text-stone-400 mr-1.5">{item.code}</span>
                {item.label}
              </button>
            ))}
          </div>
        </div>

        {/* Error message */}
        {errorMessage && (
          <div className="p-3 text-xs text-stone-700 dark:text-stone-300 bg-stone-100 dark:bg-stone-800/80 rounded-md border border-stone-200 dark:border-stone-700">
            {errorMessage}
          </div>
        )}
      </div>

      {/* Found Product Result Card */}
      {foundProduct && (
        <div className="bg-white dark:bg-stone-900 rounded-xl border border-stone-200 dark:border-stone-800 p-5 flex items-center justify-between gap-4 animate-fade-in">
          <div className="flex items-center gap-4">
            <div className="w-16 h-16 bg-stone-50 dark:bg-stone-950 rounded-lg p-1 border border-stone-100 dark:border-stone-800 flex items-center justify-center shrink-0">
              {foundProduct.image_url ? (
                <img
                  src={foundProduct.image_url}
                  alt={foundProduct.product_name}
                  className="max-h-full max-w-full object-contain"
                />
              ) : (
                <div className="w-full h-full flex items-center justify-center text-xs text-stone-400 font-mono">
                  IMG
                </div>
              )}
            </div>

            <div className="space-y-1">
              <span className="text-[10px] font-mono text-stone-400 dark:text-stone-500">
                EAN: {foundProduct.barcode}
              </span>
              <h4 className="text-sm font-semibold text-stone-900 dark:text-stone-100">
                {foundProduct.product_name}
              </h4>
              <p className="text-xs text-stone-500">
                {foundProduct.brands || 'Mercancía general'} · Precio estándar:{' '}
                <span className="font-semibold text-stone-900 dark:text-stone-100">
                  {formatMXN(39.0)}
                </span>
              </p>
            </div>
          </div>

          <button
            onClick={handleAddFoundProduct}
            className={`px-4 py-2 text-xs font-medium rounded-md transition-colors flex items-center gap-1.5 cursor-pointer ${
              added
                ? 'bg-stone-800 text-stone-100 dark:bg-stone-100 dark:text-stone-900'
                : 'bg-stone-900 text-stone-50 hover:bg-stone-800 dark:bg-stone-100 dark:text-stone-900 dark:hover:bg-stone-200'
            }`}
          >
            {added ? (
              <>
                <Check className="w-3.5 h-3.5" />
                <span>Agregado</span>
              </>
            ) : (
              <>
                <Plus className="w-3.5 h-3.5" />
                <span>Agregar</span>
              </>
            )}
          </button>
        </div>
      )}
    </div>
  );
};
