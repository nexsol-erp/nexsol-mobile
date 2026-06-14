import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/product_scan_service.dart';
import '../../domain/models/product_scan_result.dart';

// ─── Status ───────────────────────────────────────────────────────────────────

enum ExpiryScannerStatus { idle, analyzing, done, error }

// ─── State ────────────────────────────────────────────────────────────────────

class ExpiryScannerState {
  const ExpiryScannerState({
    this.status = ExpiryScannerStatus.idle,
    this.detectedBarcode,
    this.result,
    this.error,
  });

  final ExpiryScannerStatus status;

  /// Barcode read by the hardware scanner (may differ from AI-extracted barcode).
  final String? detectedBarcode;

  final ProductScanResult? result;
  final String? error;

  bool get isAnalyzing => status == ExpiryScannerStatus.analyzing;
  bool get hasDone => status == ExpiryScannerStatus.done;
}

// ─── Notifier ─────────────────────────────────────────────────────────────────

class ExpiryScannerNotifier extends StateNotifier<ExpiryScannerState> {
  ExpiryScannerNotifier(this._service, this._tenantId)
      : super(const ExpiryScannerState());

  final ProductScanService _service;
  final String _tenantId;

  void onBarcodeDetected(String barcode) {
    if (state.isAnalyzing || state.hasDone) return;
    if (state.detectedBarcode == barcode) return;
    state = ExpiryScannerState(detectedBarcode: barcode);
  }

  Future<void> analyzeCapture(Uint8List imageBytes) async {
    if (state.isAnalyzing) return;
    state = ExpiryScannerState(
      status: ExpiryScannerStatus.analyzing,
      detectedBarcode: state.detectedBarcode,
    );
    try {
      final result = await _service.scanLabel(
        tenantId: _tenantId,
        imageBytes: imageBytes,
        barcodeHint: state.detectedBarcode,
      );
      state = ExpiryScannerState(
        status: ExpiryScannerStatus.done,
        detectedBarcode: state.detectedBarcode,
        result: result,
      );
    } catch (e) {
      state = ExpiryScannerState(
        status: ExpiryScannerStatus.error,
        detectedBarcode: state.detectedBarcode,
        error: e.toString().replaceAll('Exception: ', ''),
      );
    }
  }

  void reset() => state = const ExpiryScannerState();
}

// ─── Provider ─────────────────────────────────────────────────────────────────

final expiryScannerProvider =
    StateNotifierProvider.autoDispose<ExpiryScannerNotifier, ExpiryScannerState>(
        (ref) {
  final service = ref.watch(productScanServiceProvider);
  // tenantId is passed at construction from auth — injected by the screen.
  return ExpiryScannerNotifier(service, '');
});

/// Override this provider with the actual tenantId from auth.
final expiryScannerWithTenantProvider = StateNotifierProvider.autoDispose
    .family<ExpiryScannerNotifier, ExpiryScannerState, String>(
        (ref, tenantId) {
  final service = ref.watch(productScanServiceProvider);
  return ExpiryScannerNotifier(service, tenantId);
});
