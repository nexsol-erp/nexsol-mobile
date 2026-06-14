import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../../../../features/auth/presentation/providers/auth_provider.dart';
import '../../../../router/app_router.dart';
import '../../data/item_create_service.dart';
import '../../domain/models/product_scan_result.dart';
import '../providers/expiry_scanner_provider.dart';

class ExpiryScannerScreen extends ConsumerStatefulWidget {
  const ExpiryScannerScreen({super.key});

  @override
  ConsumerState<ExpiryScannerScreen> createState() =>
      _ExpiryScannerScreenState();
}

class _ExpiryScannerScreenState extends ConsumerState<ExpiryScannerScreen> {
  final _controller = MobileScannerController(
    returnImage: true,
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

  bool _torchOn = false;
  Uint8List? _capturedFrame;

  String get _tenantId =>
      ref.read(authNotifierProvider).user?.tenancyId ?? '';

  String get _branchCode =>
      ref.read(authNotifierProvider).defaultBranch?.branchCode ?? '';

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _onDetect(BarcodeCapture capture) {
    final tenantId = _tenantId;
    final state = ref.read(expiryScannerWithTenantProvider(tenantId));
    if (state.isAnalyzing || state.hasDone) return;

    final raw = capture.barcodes.firstOrNull?.rawValue;
    if (raw != null) {
      ref
          .read(expiryScannerWithTenantProvider(tenantId).notifier)
          .onBarcodeDetected(raw);
    }

    if (capture.image != null) {
      _capturedFrame = capture.image;
    }
  }

  Future<void> _captureAndAnalyze() async {
    final tenantId = _tenantId;
    final notifier =
        ref.read(expiryScannerWithTenantProvider(tenantId).notifier);
    final state = ref.read(expiryScannerWithTenantProvider(tenantId));
    if (state.isAnalyzing) return;

    if (_capturedFrame == null || _capturedFrame!.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Point the camera at the product barcode first, then tap Capture.',
          ),
        ),
      );
      return;
    }

    await notifier.analyzeCapture(_capturedFrame!);

    if (!mounted) return;
    final updatedState = ref.read(expiryScannerWithTenantProvider(tenantId));
    if (updatedState.result != null) {
      _showResultSheet(updatedState.result!);
    } else if (updatedState.error != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(updatedState.error!),
          backgroundColor: Colors.red.shade700,
        ),
      );
      notifier.reset();
      _capturedFrame = null;
    }
  }

  void _showResultSheet(ProductScanResult result) {
    final tenantId = _tenantId;
    final branchCode = _branchCode;
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _ResultSheet(
        result: result,
        tenantId: tenantId,
        branchCode: branchCode,
        onScanAnother: () {
          Navigator.pop(context);
          ref
              .read(expiryScannerWithTenantProvider(tenantId).notifier)
              .reset();
          setState(() => _capturedFrame = null);
        },
        onAddToStock: () {
          Navigator.pop(context);
          ref
              .read(expiryScannerWithTenantProvider(tenantId).notifier)
              .reset();
          setState(() => _capturedFrame = null);
          context.push(AppRoutes.physicalStock);
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final tenantId = _tenantId;
    final state = ref.watch(expiryScannerWithTenantProvider(tenantId));
    final hasFrame = _capturedFrame != null;

    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        title: const Text('AI Product Scanner'),
        actions: [
          IconButton(
            tooltip: _torchOn ? 'Torch off' : 'Torch on',
            icon: Icon(
              _torchOn ? Icons.flash_on_rounded : Icons.flash_off_rounded,
              color: _torchOn ? Colors.yellow : Colors.white,
            ),
            onPressed: () async {
              await _controller.toggleTorch();
              setState(() => _torchOn = !_torchOn);
            },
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
          Expanded(
            child: Stack(
              alignment: Alignment.center,
              children: [
                MobileScanner(
                  controller: _controller,
                  onDetect: _onDetect,
                ),

                const _ScanOverlay(),

                if (state.isAnalyzing)
                  Container(
                    color: Colors.black54,
                    child: const Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          CircularProgressIndicator(color: Colors.white),
                          SizedBox(height: 16),
                          Text(
                            'Analyzing label...',
                            style: TextStyle(color: Colors.white, fontSize: 16),
                          ),
                          SizedBox(height: 8),
                          Text(
                            'This may take a few seconds',
                            style: TextStyle(
                                color: Colors.white54, fontSize: 13),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),

          Container(
            color: Colors.black,
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
            child: SafeArea(
              top: false,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      _StatusDot(active: hasFrame),
                      const SizedBox(width: 8),
                      if (state.detectedBarcode != null)
                        Flexible(
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 12, vertical: 6),
                            decoration: BoxDecoration(
                              color: Colors.green.shade700,
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(Icons.qr_code_rounded,
                                    color: Colors.white, size: 16),
                                const SizedBox(width: 6),
                                Flexible(
                                  child: Text(
                                    state.detectedBarcode!,
                                    style: const TextStyle(
                                        color: Colors.white, fontSize: 13),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        )
                      else
                        const Text(
                          'Point at barcode to detect & capture frame',
                          style:
                              TextStyle(color: Colors.white54, fontSize: 12),
                        ),
                    ],
                  ),
                  const SizedBox(height: 12),

                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed:
                          state.isAnalyzing ? null : _captureAndAnalyze,
                      icon: const Icon(Icons.auto_awesome_rounded),
                      label: const Text('Capture & Analyze'),
                      style: FilledButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        textStyle: const TextStyle(
                            fontSize: 16, fontWeight: FontWeight.w600),
                      ),
                    ),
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

// ─── Status dot ───────────────────────────────────────────────────────────────

class _StatusDot extends StatelessWidget {
  const _StatusDot({required this.active});

  final bool active;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 8,
      height: 8,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: active ? Colors.green : Colors.white30,
      ),
    );
  }
}

// ─── Scan overlay ─────────────────────────────────────────────────────────────

class _ScanOverlay extends StatelessWidget {
  const _ScanOverlay();

  @override
  Widget build(BuildContext context) {
    return Stack(
      alignment: Alignment.center,
      children: [
        CustomPaint(size: Size.infinite, painter: _OverlayPainter()),
        Container(
          width: 300,
          height: 200,
          decoration: BoxDecoration(
            border: Border.all(color: Colors.transparent),
          ),
          child: const Stack(
            children: [
              Align(alignment: Alignment.topLeft, child: _Corner(topLeft: true)),
              Align(
                  alignment: Alignment.topRight,
                  child: _Corner(topRight: true)),
              Align(
                  alignment: Alignment.bottomLeft,
                  child: _Corner(bottomLeft: true)),
              Align(
                  alignment: Alignment.bottomRight,
                  child: _Corner(bottomRight: true)),
            ],
          ),
        ),
        Positioned(
          bottom: 44,
          child: Text(
            'Frame the product label',
            style:
                TextStyle(color: Colors.white.withAlpha(180), fontSize: 14),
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
    const hw = 150.0;
    const hh = 100.0;

    final path = Path()
      ..addRect(Rect.fromLTWH(0, 0, size.width, size.height))
      ..addRect(Rect.fromLTRB(cx - hw, cy - hh, cx + hw, cy + hh))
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
        ..drawLine(Offset.zero, Offset(w, 0), paint)
        ..drawLine(Offset(w, 0), Offset(w, h), paint);
    } else if (bottomLeft) {
      canvas
        ..drawLine(Offset(0, h), Offset(w, h), paint)
        ..drawLine(Offset.zero, Offset(0, h), paint);
    } else if (bottomRight) {
      canvas
        ..drawLine(Offset(0, h), Offset(w, h), paint)
        ..drawLine(Offset(w, 0), Offset(w, h), paint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

// ─── Result bottom sheet ──────────────────────────────────────────────────────

class _ResultSheet extends ConsumerStatefulWidget {
  const _ResultSheet({
    required this.result,
    required this.tenantId,
    required this.branchCode,
    required this.onScanAnother,
    required this.onAddToStock,
  });

  final ProductScanResult result;
  final String tenantId;
  final String branchCode;
  final VoidCallback onScanAnother;
  final VoidCallback onAddToStock;

  @override
  ConsumerState<_ResultSheet> createState() => _ResultSheetState();
}

class _ResultSheetState extends ConsumerState<_ResultSheet> {
  static final _dateFmt = DateFormat('dd MMM yyyy');

  bool _lookupDone = false;
  bool _itemFound = false;

  @override
  void initState() {
    super.initState();
    final barcode = widget.result.barcode;
    if (barcode != null && barcode.isNotEmpty && widget.branchCode.isNotEmpty) {
      _lookupItem(barcode);
    } else {
      _lookupDone = true;
    }
  }

  Future<void> _lookupItem(String barcode) async {
    try {
      final service = ref.read(itemCreateServiceProvider);
      final item = await service.findByBarcode(
        tenantId: widget.tenantId,
        branchCode: widget.branchCode,
        barcode: barcode,
      );
      if (mounted) {
        setState(() {
          _itemFound = item != null;
          _lookupDone = true;
        });
      }
    } catch (_) {
      // If lookup fails silently, assume not found so user can create.
      if (mounted) setState(() => _lookupDone = true);
    }
  }

  void _openCreateSheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _CreateItemSheet(
        result: widget.result,
        tenantId: widget.tenantId,
        branchCode: widget.branchCode,
        onCreated: widget.onAddToStock,
        onScanAnother: widget.onScanAnother,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final result = widget.result;

    return Container(
      decoration: BoxDecoration(
        color: colorScheme.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Handle
          Container(
            margin: const EdgeInsets.symmetric(vertical: 10),
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: colorScheme.outlineVariant,
              borderRadius: BorderRadius.circular(2),
            ),
          ),

          Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 4),
            child: Row(
              children: [
                const Icon(Icons.auto_awesome_rounded, size: 20),
                const SizedBox(width: 8),
                Text(
                  'AI Scan Result',
                  style: Theme.of(context)
                      .textTheme
                      .titleMedium
                      ?.copyWith(fontWeight: FontWeight.w700),
                ),
                const Spacer(),
                if (_lookupDone && !_itemFound)
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: Colors.orange.shade100,
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      'New Item',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: Colors.orange.shade800,
                      ),
                    ),
                  )
                else if (_lookupDone && _itemFound)
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: Colors.green.shade100,
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      'In System',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: Colors.green.shade800,
                      ),
                    ),
                  ),
              ],
            ),
          ),

          const Divider(height: 1),

          Flexible(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (result.itemName != null) ...[
                    Text(
                      result.itemName!,
                      style: Theme.of(context)
                          .textTheme
                          .titleLarge
                          ?.copyWith(fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 16),
                  ],
                  _FieldRow(
                    icon: Icons.qr_code_rounded,
                    label: 'Barcode',
                    value: result.barcode,
                  ),
                  _FieldRow(
                    icon: Icons.batch_prediction_rounded,
                    label: 'Batch / Lot',
                    value: result.batchCode,
                    bold: true,
                  ),
                  _ExpiryRow(result: result, dateFmt: _dateFmt),
                  _FieldRow(
                    icon: Icons.calendar_today_rounded,
                    label: 'Mfg Date',
                    value: _fmt(result.mfgDate),
                  ),
                  _FieldRow(
                    icon: Icons.factory_rounded,
                    label: 'Manufacturer',
                    value: result.manufacturer,
                  ),
                  if (result.mrp != null)
                    _FieldRow(
                      icon: Icons.currency_rupee_rounded,
                      label: 'MRP',
                      value: '₹${result.mrp!.toStringAsFixed(2)}',
                    ),
                  if (result.additionalInfo != null)
                    _FieldRow(
                      icon: Icons.info_outline_rounded,
                      label: 'Additional Info',
                      value: result.additionalInfo,
                    ),
                ],
              ),
            ),
          ),

          Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
            child: SafeArea(
              top: false,
              child: Column(
                children: [
                  if (!_lookupDone) ...[
                    // Looking up item...
                    const SizedBox(
                      height: 44,
                      child: Center(
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            ),
                            SizedBox(width: 10),
                            Text('Checking item in system...'),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                  ],
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: widget.onScanAnother,
                          icon: const Icon(Icons.qr_code_scanner_rounded),
                          label: const Text('Scan Another'),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _lookupDone && !_itemFound
                            ? FilledButton.icon(
                                onPressed: _openCreateSheet,
                                style: FilledButton.styleFrom(
                                  backgroundColor: Colors.orange.shade700,
                                ),
                                icon: const Icon(Icons.add_circle_outline_rounded),
                                label: const Text('Create Item'),
                              )
                            : FilledButton.icon(
                                onPressed:
                                    _lookupDone ? widget.onAddToStock : null,
                                icon: const Icon(Icons.inventory_2_rounded),
                                label: const Text('Add to Stock'),
                              ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  String? _fmt(String? raw) {
    if (raw == null) return null;
    final d = DateTime.tryParse(raw);
    return d != null ? _dateFmt.format(d) : raw;
  }
}

// ─── Field rows ───────────────────────────────────────────────────────────────

class _FieldRow extends StatelessWidget {
  const _FieldRow({
    required this.icon,
    required this.label,
    required this.value,
    this.bold = false,
  });

  final IconData icon;
  final String label;
  final String? value;
  final bool bold;

  @override
  Widget build(BuildContext context) {
    if (value == null || value!.isEmpty) return const SizedBox.shrink();
    final colorScheme = Theme.of(context).colorScheme;

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: colorScheme.primary),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                      ),
                ),
                const SizedBox(height: 2),
                Text(
                  value!,
                  style: TextStyle(
                    fontWeight: bold ? FontWeight.w700 : FontWeight.w500,
                    fontSize: bold ? 15 : 14,
                    letterSpacing: bold ? 0.5 : null,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ExpiryRow extends StatelessWidget {
  const _ExpiryRow({required this.result, required this.dateFmt});

  final ProductScanResult result;
  final DateFormat dateFmt;

  @override
  Widget build(BuildContext context) {
    if (!result.hasExpiry) return const SizedBox.shrink();

    final Color color;
    final String badge;
    switch (result.expiryStatus) {
      case ExpiryStatus.expired:
        color = Colors.red.shade700;
        badge = 'EXPIRED';
        break;
      case ExpiryStatus.expiringSoon:
        color = Colors.orange.shade700;
        badge = 'Expiring Soon';
        break;
      default:
        color = Colors.green.shade700;
        badge = 'Good';
    }

    final parsed = DateTime.tryParse(result.expiryDate!);
    final displayDate =
        parsed != null ? dateFmt.format(parsed) : result.expiryDate!;

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.event_rounded, size: 18, color: color),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Expiry Date',
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                ),
                const SizedBox(height: 2),
                Row(
                  children: [
                    Text(
                      displayDate,
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 15,
                        color: color,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: color.withAlpha(30),
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Text(
                        badge,
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          color: color,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Create item sheet ────────────────────────────────────────────────────────

class _CreateItemSheet extends ConsumerStatefulWidget {
  const _CreateItemSheet({
    required this.result,
    required this.tenantId,
    required this.branchCode,
    required this.onCreated,
    required this.onScanAnother,
  });

  final ProductScanResult result;
  final String tenantId;
  final String branchCode;
  final VoidCallback onCreated;
  final VoidCallback onScanAnother;

  @override
  ConsumerState<_CreateItemSheet> createState() => _CreateItemSheetState();
}

class _CreateItemSheetState extends ConsumerState<_CreateItemSheet> {
  final _formKey = GlobalKey<FormState>();

  static const _units = ['NOS', 'LTRS', 'KGS', 'PKT', 'BTL', 'GM'];

  late final TextEditingController _nameCtrl;
  late final TextEditingController _barcodeCtrl;
  String? _selectedUnit;
  late final TextEditingController _mrpCtrl;
  late final TextEditingController _taxCtrl;
  late final TextEditingController _batchCtrl;
  late final TextEditingController _expiryCtrl;
  late final TextEditingController _qtyCtrl;

  // Stored as ISO date string for the batch upload
  String? _expiryIso;
  bool _submitting = false;
  String? _error;

  static final _displayFmt = DateFormat('dd MMM yyyy');

  @override
  void initState() {
    super.initState();
    final r = widget.result;
    _nameCtrl = TextEditingController(text: r.itemName ?? '');
    _barcodeCtrl = TextEditingController(text: r.barcode ?? '');
    _mrpCtrl = TextEditingController(
        text: r.mrp != null ? r.mrp!.toStringAsFixed(2) : '');
    _taxCtrl = TextEditingController(text: '0');
    _batchCtrl = TextEditingController(text: r.batchCode ?? '');
    _expiryIso = r.expiryDate;
    _expiryCtrl = TextEditingController(text: _formatExpiry(r.expiryDate));
    _qtyCtrl = TextEditingController(text: '1');
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _barcodeCtrl.dispose();
    _mrpCtrl.dispose();
    _taxCtrl.dispose();
    _batchCtrl.dispose();
    _expiryCtrl.dispose();
    _qtyCtrl.dispose();
    super.dispose();
  }

  String _formatExpiry(String? iso) {
    if (iso == null || iso.isEmpty) return '';
    final d = DateTime.tryParse(iso);
    return d != null ? _displayFmt.format(d) : iso;
  }

  Future<void> _pickExpiryDate() async {
    final initial = (_expiryIso != null && _expiryIso!.isNotEmpty)
        ? DateTime.tryParse(_expiryIso!) ?? DateTime.now()
        : DateTime.now();

    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );

    if (picked != null && mounted) {
      setState(() {
        _expiryIso = picked.toIso8601String().substring(0, 10);
        _expiryCtrl.text = _displayFmt.format(picked);
      });
    }
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() {
      _submitting = true;
      _error = null;
    });

    try {
      final service = ref.read(itemCreateServiceProvider);

      final itemName = _nameCtrl.text.trim();
      final barcode = _barcodeCtrl.text.trim();
      final unitName = _selectedUnit;
      final mrp = double.tryParse(_mrpCtrl.text.trim());
      final taxRate = double.tryParse(_taxCtrl.text.trim()) ?? 0.0;
      final batchCode = _batchCtrl.text.trim();
      final qty = double.parse(_qtyCtrl.text.trim());

      // Step 1: Create item master
      final itemId = await service.createItem(
        tenantId: widget.tenantId,
        itemName: itemName,
        barcode: barcode.isNotEmpty ? barcode : null,
        standardPrice: mrp,
        unitName: unitName,
        taxRate: taxRate > 0 ? taxRate : null,
      );

      // Step 2: Create initial batch/stock record
      if (widget.branchCode.isNotEmpty) {
        await service.createBatch(
          tenantId: widget.tenantId,
          branchCode: widget.branchCode,
          itemId: itemId,
          barcode: barcode.isNotEmpty ? barcode : null,
          unitName: unitName,
          batchCode: batchCode.isNotEmpty ? batchCode : null,
          qtyIn: qty,
          standardPrice: mrp,
          taxRate: taxRate > 0 ? taxRate : null,
          expiryDate: _expiryIso,
        );
      }

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('$itemName created with qty $qty'),
          backgroundColor: Colors.green.shade700,
        ),
      );

      widget.onCreated();
    } catch (e) {
      if (mounted) {
        setState(() {
          _submitting = false;
          _error = e.toString().replaceAll('Exception: ', '');
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Padding(
      padding:
          EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: Container(
        decoration: BoxDecoration(
          color: colorScheme.surface,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Handle
            Container(
              margin: const EdgeInsets.symmetric(vertical: 10),
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: colorScheme.outlineVariant,
                borderRadius: BorderRadius.circular(2),
              ),
            ),

            Padding(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 4),
              child: Row(
                children: [
                  const Icon(Icons.add_circle_outline_rounded, size: 20),
                  const SizedBox(width: 8),
                  Text(
                    'Create New Item',
                    style: Theme.of(context)
                        .textTheme
                        .titleMedium
                        ?.copyWith(fontWeight: FontWeight.w700),
                  ),
                ],
              ),
            ),

            const Divider(height: 1),

            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _FormField(
                        controller: _nameCtrl,
                        label: 'Item Name *',
                        validator: (v) => (v == null || v.trim().isEmpty)
                            ? 'Item name is required'
                            : null,
                      ),
                      const SizedBox(height: 12),
                      _FormField(
                        controller: _barcodeCtrl,
                        label: 'Barcode',
                        keyboardType: TextInputType.number,
                      ),
                      const SizedBox(height: 12),
                      DropdownButtonFormField<String>(
                        value: _selectedUnit,
                        decoration: const InputDecoration(
                          labelText: 'Unit *',
                          border: OutlineInputBorder(),
                        ),
                        items: _units
                            .map((u) => DropdownMenuItem(value: u, child: Text(u)))
                            .toList(),
                        onChanged: (v) => setState(() => _selectedUnit = v),
                        validator: (v) =>
                            v == null ? 'Unit is required' : null,
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: _FormField(
                              controller: _mrpCtrl,
                              label: 'MRP (₹)',
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                      decimal: true),
                              inputFormatters: [
                                FilteringTextInputFormatter.allow(
                                    RegExp(r'^\d*\.?\d*$')),
                              ],
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: _FormField(
                              controller: _taxCtrl,
                              label: 'Tax Rate (%)',
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                      decimal: true),
                              inputFormatters: [
                                FilteringTextInputFormatter.allow(
                                    RegExp(r'^\d*\.?\d*$')),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      _FormField(
                        controller: _batchCtrl,
                        label: 'Batch / Lot Code',
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _expiryCtrl,
                        readOnly: true,
                        decoration: InputDecoration(
                          labelText: 'Expiry Date',
                          border: const OutlineInputBorder(),
                          suffixIcon: IconButton(
                            icon: const Icon(Icons.calendar_today_rounded),
                            onPressed: _pickExpiryDate,
                          ),
                        ),
                        onTap: _pickExpiryDate,
                      ),
                      const SizedBox(height: 12),
                      _FormField(
                        controller: _qtyCtrl,
                        label: 'Physical Quantity *',
                        keyboardType:
                            const TextInputType.numberWithOptions(decimal: true),
                        inputFormatters: [
                          FilteringTextInputFormatter.allow(
                              RegExp(r'^\d*\.?\d*$')),
                        ],
                        validator: (v) {
                          if (v == null || v.trim().isEmpty) {
                            return 'Quantity is required';
                          }
                          if (double.tryParse(v.trim()) == null) {
                            return 'Enter a valid number';
                          }
                          return null;
                        },
                      ),

                      if (_error != null) ...[
                        const SizedBox(height: 12),
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: Colors.red.shade50,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: Colors.red.shade200),
                          ),
                          child: Row(
                            children: [
                              Icon(Icons.error_outline,
                                  color: Colors.red.shade700, size: 18),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  _error!,
                                  style: TextStyle(
                                      color: Colors.red.shade700,
                                      fontSize: 13),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),

            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
              child: SafeArea(
                top: false,
                child: Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: _submitting ? null : () => Navigator.pop(context),
                        child: const Text('Cancel'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      flex: 2,
                      child: FilledButton.icon(
                        onPressed: _submitting ? null : _submit,
                        icon: _submitting
                            ? const SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : const Icon(Icons.check_circle_outline_rounded),
                        label: Text(_submitting ? 'Creating...' : 'Create Item'),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─── Reusable form text field ─────────────────────────────────────────────────

class _FormField extends StatelessWidget {
  const _FormField({
    required this.controller,
    required this.label,
    this.keyboardType,
    this.inputFormatters,
    this.validator,
  });

  final TextEditingController controller;
  final String label;
  final TextInputType? keyboardType;
  final List<TextInputFormatter>? inputFormatters;
  final String? Function(String?)? validator;

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: controller,
      keyboardType: keyboardType,
      inputFormatters: inputFormatters,
      decoration: InputDecoration(
        labelText: label,
        border: const OutlineInputBorder(),
      ),
      validator: validator,
    );
  }
}
