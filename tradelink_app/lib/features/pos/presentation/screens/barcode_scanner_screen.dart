import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import '../../../../features/auth/presentation/providers/auth_provider.dart';
import '../../data/barcode_service.dart';
import '../../domain/models/item_with_stock.dart';
import '../providers/cart_provider.dart';

class BarcodeScannerScreen extends ConsumerStatefulWidget {
  const BarcodeScannerScreen({super.key});

  @override
  ConsumerState<BarcodeScannerScreen> createState() =>
      _BarcodeScannerScreenState();
}

class _BarcodeScannerScreenState extends ConsumerState<BarcodeScannerScreen> {
  final _controller = MobileScannerController(
    formats: const [
      BarcodeFormat.ean13,
      BarcodeFormat.ean8,
      BarcodeFormat.code128,
      BarcodeFormat.code39,
      BarcodeFormat.qrCode,
      BarcodeFormat.upcA,
      BarcodeFormat.upcE,
    ],
  );

  final _manualCtrl = TextEditingController();

  bool _torchOn = false;
  bool _isProcessing = false;
  String? _lastScanned;
  DateTime? _lastScanTime;

  // Feedback overlay state
  _ScanResult? _scanResult;

  @override
  void dispose() {
    _controller.dispose();
    _manualCtrl.dispose();
    super.dispose();
  }

  Future<void> _handleBarcode(String rawValue) async {
    if (_isProcessing) return;

    // 2-second cooldown for the same barcode
    final now = DateTime.now();
    if (_lastScanned == rawValue &&
        _lastScanTime != null &&
        now.difference(_lastScanTime!).inSeconds < 2) {
      return;
    }

    _lastScanned = rawValue;
    _lastScanTime = now;

    setState(() {
      _isProcessing = true;
      _scanResult = null;
    });

    await _lookupAndAdd(rawValue);

    if (mounted) {
      await Future.delayed(const Duration(milliseconds: 1800));
      setState(() {
        _isProcessing = false;
        _scanResult = null;
      });
    }
  }

  Future<void> _lookupAndAdd(String barcode) async {
    final auth = ref.read(authNotifierProvider);
    final service = ref.read(barcodeServiceProvider);

    try {
      final ItemWithStock? item = await service.lookup(
        tenantId: auth.user?.tenancyId ?? '',
        barcode: barcode,
        branchCode: auth.defaultBranch?.branchCode ?? '',
      );

      if (!mounted) return;

      if (item != null) {
        ref.read(cartProvider.notifier).addItem(item);
        setState(() => _scanResult = _ScanResult.success(item.itemName));
      } else {
        setState(() =>
            _scanResult = _ScanResult.error('Item not found: $barcode'));
      }
    } catch (_) {
      if (mounted) {
        setState(
            () => _scanResult = const _ScanResult.error('Lookup failed. Try again.'));
      }
    }
  }

  Future<void> _toggleTorch() async {
    await _controller.toggleTorch();
    setState(() => _torchOn = !_torchOn);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        title: const Text('Scan Barcode'),
        actions: [
          IconButton(
            tooltip: _torchOn ? 'Torch off' : 'Torch on',
            icon: Icon(
              _torchOn ? Icons.flash_on_rounded : Icons.flash_off_rounded,
              color: _torchOn ? Colors.yellow : Colors.white,
            ),
            onPressed: _toggleTorch,
          ),
          IconButton(
            tooltip: 'Switch camera',
            icon: const Icon(Icons.cameraswitch_rounded),
            onPressed: _controller.switchCamera,
          ),
        ],
      ),
      body: Column(
        children: [
          // ── Camera preview ────────────────────────────────────────
          Expanded(
            child: Stack(
              alignment: Alignment.center,
              children: [
                MobileScanner(
                  controller: _controller,
                  onDetect: (capture) {
                    final raw =
                        capture.barcodes.firstOrNull?.rawValue;
                    if (raw != null) _handleBarcode(raw);
                  },
                ),

                // Dark overlay with scan frame
                const _ScanOverlay(),

                // Result feedback
                if (_scanResult != null)
                  _FeedbackBanner(result: _scanResult!),

                // Processing spinner
                if (_isProcessing && _scanResult == null)
                  const CircularProgressIndicator(color: Colors.white),
              ],
            ),
          ),

          // ── Manual entry ──────────────────────────────────────────
          Container(
            color: Colors.black,
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
            child: SafeArea(
              top: false,
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _manualCtrl,
                      style: const TextStyle(color: Colors.white),
                      decoration: InputDecoration(
                        hintText: 'Enter barcode manually…',
                        hintStyle: const TextStyle(color: Colors.white54),
                        filled: true,
                        fillColor: Colors.white12,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                          borderSide: BorderSide.none,
                        ),
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 12,
                        ),
                      ),
                      keyboardType: TextInputType.text,
                      textInputAction: TextInputAction.search,
                      onSubmitted: (v) {
                        if (v.trim().isNotEmpty) {
                          _handleBarcode(v.trim());
                          _manualCtrl.clear();
                        }
                      },
                    ),
                  ),
                  const SizedBox(width: 10),
                  IconButton(
                    style: IconButton.styleFrom(
                      backgroundColor: Theme.of(context).colorScheme.primary,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.all(14),
                    ),
                    icon: const Icon(Icons.search_rounded),
                    onPressed: () {
                      final v = _manualCtrl.text.trim();
                      if (v.isNotEmpty) {
                        _handleBarcode(v);
                        _manualCtrl.clear();
                      }
                    },
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Scan overlay (dark frame with transparent centre box) ────────────────────

class _ScanOverlay extends StatelessWidget {
  const _ScanOverlay();

  @override
  Widget build(BuildContext context) {
    return Stack(
      alignment: Alignment.center,
      children: [
        // Semi-transparent dark overlay
        CustomPaint(
          size: Size.infinite,
          painter: _OverlayPainter(),
        ),
        // Scan frame (240×240)
        Container(
          width: 240,
          height: 240,
          decoration: BoxDecoration(
            border: Border.all(color: Colors.transparent),
          ),
          child: const Stack(
            children: [
              Align(
                alignment: Alignment.topLeft,
                child: _Corner(topLeft: true),
              ),
              Align(
                alignment: Alignment.topRight,
                child: _Corner(topRight: true),
              ),
              Align(
                alignment: Alignment.bottomLeft,
                child: _Corner(bottomLeft: true),
              ),
              Align(
                alignment: Alignment.bottomRight,
                child: _Corner(bottomRight: true),
              ),
            ],
          ),
        ),
        // Hint
        Positioned(
          bottom: 60,
          child: Text(
            'Point camera at barcode',
            style: TextStyle(
              color: Colors.white.withAlpha(180),
              fontSize: 14,
            ),
          ),
        ),
      ],
    );
  }
}

class _OverlayPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = Colors.black54;
    final cx = size.width / 2;
    final cy = size.height / 2;
    const half = 120.0;

    // Draw dark overlay with a transparent hole in the centre
    final path = Path()
      ..addRect(Rect.fromLTWH(0, 0, size.width, size.height))
      ..addRect(Rect.fromLTRB(cx - half, cy - half, cx + half, cy + half))
      ..fillType = PathFillType.evenOdd;

    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _Corner extends StatelessWidget {
  const _Corner({
    this.topLeft = false,
    this.topRight = false,
    this.bottomLeft = false,
    this.bottomRight = false,
  });

  final bool topLeft;
  final bool topRight;
  final bool bottomLeft;
  final bool bottomRight;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 28,
      height: 28,
      child: CustomPaint(
        painter: _CornerPainter(
          topLeft: topLeft,
          topRight: topRight,
          bottomLeft: bottomLeft,
          bottomRight: bottomRight,
        ),
      ),
    );
  }
}

class _CornerPainter extends CustomPainter {
  const _CornerPainter({
    this.topLeft = false,
    this.topRight = false,
    this.bottomLeft = false,
    this.bottomRight = false,
  });

  final bool topLeft;
  final bool topRight;
  final bool bottomLeft;
  final bool bottomRight;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white
      ..strokeWidth = 3
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    final w = size.width;
    final h = size.height;

    if (topLeft) {
      canvas
        ..drawLine(Offset.zero, Offset(w, 0), paint)
        ..drawLine(Offset.zero, Offset(0, h), paint);
    } else if (topRight) {
      canvas
        ..drawLine(const Offset(0, 0), Offset(w, 0), paint)
        ..drawLine(Offset(w, 0), Offset(w, h), paint);
    } else if (bottomLeft) {
      canvas
        ..drawLine(Offset(0, h), Offset(w, h), paint)
        ..drawLine(const Offset(0, 0), Offset(0, h), paint);
    } else if (bottomRight) {
      canvas
        ..drawLine(Offset(0, h), Offset(w, h), paint)
        ..drawLine(Offset(w, 0), Offset(w, h), paint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

// ─── Feedback banner ──────────────────────────────────────────────────────────

class _ScanResult {
  const _ScanResult.success(this.message) : isSuccess = true;
  const _ScanResult.error(this.message) : isSuccess = false;

  final bool isSuccess;
  final String message;
}

class _FeedbackBanner extends StatelessWidget {
  const _FeedbackBanner({required this.result});

  final _ScanResult result;

  @override
  Widget build(BuildContext context) {
    final color =
        result.isSuccess ? Colors.green.shade700 : Colors.red.shade700;
    final icon = result.isSuccess
        ? Icons.check_circle_rounded
        : Icons.error_outline_rounded;

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 24),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: Colors.white, size: 20),
          const SizedBox(width: 10),
          Flexible(
            child: Text(
              result.message,
              style: const TextStyle(color: Colors.white, fontSize: 14),
            ),
          ),
        ],
      ),
    );
  }
}
