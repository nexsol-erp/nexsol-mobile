import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../config/app_config.dart';
import '../domain/models/product_scan_result.dart';

class ProductScanService {
  ProductScanService(String aiBaseUrl)
      : _dio = Dio(BaseOptions(
          baseUrl: aiBaseUrl,
          connectTimeout: const Duration(seconds: 60),
          receiveTimeout: const Duration(seconds: 60),
          sendTimeout: const Duration(seconds: 60),
        ));

  final Dio _dio;

  static String _sniffMime(Uint8List bytes) {
    if (bytes.length >= 4 &&
        bytes[0] == 0x89 && bytes[1] == 0x50 &&
        bytes[2] == 0x4E && bytes[3] == 0x47) return 'png';
    return 'jpeg';
  }

  Future<ProductScanResult> scanLabel({
    required String tenantId,
    required Uint8List imageBytes,
    String? barcodeHint,
  }) async {
    final mime = _sniffMime(imageBytes);
    final formData = FormData.fromMap({
      'file': MultipartFile.fromBytes(
        imageBytes,
        filename: 'label.$mime',
        contentType: DioMediaType('image', mime),
      ),
    });

    final queryParams = <String, dynamic>{};
    if (barcodeHint != null && barcodeHint.isNotEmpty) {
      queryParams['barcode'] = barcodeHint;
    }

    try {
      final response = await _dio.post<Map<String, dynamic>>(
        '/$tenantId/scan-product',
        data: formData,
        queryParameters: queryParams.isNotEmpty ? queryParams : null,
      );
      final data = response.data;
      if (data == null) throw Exception('Empty response from AI service');
      return ProductScanResult.fromJson(data);
    } on DioException catch (e) {
      final msg = e.response?.data is Map
          ? (e.response!.data as Map)['detail'] ?? e.message
          : e.message;
      throw Exception('AI scan failed: $msg');
    }
  }
}

final productScanServiceProvider = Provider<ProductScanService>((ref) {
  return ProductScanService(AppConfig.instance.aiServiceBaseUrl);
});
