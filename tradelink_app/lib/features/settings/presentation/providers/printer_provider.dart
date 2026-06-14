import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/printer_repository.dart';
import '../../domain/models/printer_settings.dart';

final printerProvider =
    StateNotifierProvider<PrinterNotifier, PrinterSettings>((ref) {
  return PrinterNotifier(ref.watch(printerRepositoryProvider));
});

class PrinterNotifier extends StateNotifier<PrinterSettings> {
  PrinterNotifier(this._repo) : super(const PrinterSettings()) {
    _load();
  }

  final PrinterRepository _repo;

  Future<void> _load() async {
    state = await _repo.load();
  }

  Future<void> saveDevice({
    required String address,
    required String name,
  }) async {
    state = state.copyWith(deviceAddress: address, deviceName: name);
    await _repo.save(state);
  }

  Future<void> setPaperSize(PaperSize size) async {
    state = state.copyWith(paperSize: size);
    await _repo.save(state);
  }

  Future<void> setAutoPrint(bool value) async {
    state = state.copyWith(autoPrint: value);
    await _repo.save(state);
  }

  Future<void> clearDevice() async {
    state = state.copyWith(clearDevice: true);
    await _repo.save(state);
  }
}
