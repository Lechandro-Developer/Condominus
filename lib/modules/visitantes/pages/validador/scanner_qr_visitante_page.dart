import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

class ScannerQrVisitantePage extends StatefulWidget {
  const ScannerQrVisitantePage({super.key});

  @override
  State<ScannerQrVisitantePage> createState() => _ScannerQrVisitantePageState();
}

class _ScannerQrVisitantePageState extends State<ScannerQrVisitantePage> {
  bool _lido = false;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        title: const Text('Escanear QR'),
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
      ),
      body: MobileScanner(
        onDetect: (capture) {
          if (_lido) return;

          final barcode = capture.barcodes.firstOrNull;
          final value = barcode?.rawValue?.trim();

          if (value == null || value.isEmpty) return;

          _lido = true;
          Navigator.pop(context, value); // devolve o código lido
        },
      ),
    );
  }
}

extension _FirstOrNull<E> on List<E> {
  E? get firstOrNull => isEmpty ? null : first;
}
