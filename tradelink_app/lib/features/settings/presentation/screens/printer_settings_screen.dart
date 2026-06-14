import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:print_bluetooth_thermal/print_bluetooth_thermal.dart';
import '../../../../features/pos/services/print_service.dart';
import '../../../../theme/app_colors.dart';
import '../../domain/models/printer_settings.dart';
import '../providers/printer_provider.dart';

class PrinterSettingsScreen extends ConsumerStatefulWidget {
  const PrinterSettingsScreen({super.key});

  @override
  ConsumerState<PrinterSettingsScreen> createState() =>
      _PrinterSettingsScreenState();
}

class _PrinterSettingsScreenState
    extends ConsumerState<PrinterSettingsScreen> {
  List<BluetoothInfo> _devices = [];
  bool _isScanning = false;
  bool _isTesting = false;

  Future<void> _startScan() async {
    setState(() {
      _isScanning = true;
      _devices = [];
    });

    final devices = await PrintBluetoothThermal.pairedBluetooths;

    if (mounted) {
      setState(() {
        _devices = devices;
        _isScanning = false;
      });
    }
  }

  Future<void> _selectDevice(BluetoothInfo device) async {
    await ref.read(printerProvider.notifier).saveDevice(
          address: device.macAdress,
          name: device.name.isNotEmpty ? device.name : 'Unknown Printer',
        );
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Default printer set: ${device.name}'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  Future<void> _testPrint() async {
    setState(() => _isTesting = true);
    final service = ref.read(printServiceProvider);
    final result = await service.printTest();
    if (mounted) {
      setState(() => _isTesting = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(result.isSuccess
              ? 'Test page printed successfully'
              : result.error ?? 'Print failed'),
          backgroundColor:
              result.isSuccess ? Colors.green : AppColors.error,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(printerProvider);
    final notifier = ref.read(printerProvider.notifier);

    return Scaffold(
      appBar: AppBar(title: const Text('Printer Settings')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // ── Current printer ──────────────────────────────────────
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Default Printer',
                      style: Theme.of(context).textTheme.titleSmall),
                  const SizedBox(height: 8),
                  if (settings.hasPrinter) ...[
                    Row(
                      children: [
                        const Icon(Icons.print_rounded,
                            color: Colors.green, size: 20),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(settings.deviceName ?? 'Printer',
                                  style: Theme.of(context)
                                      .textTheme
                                      .bodyMedium
                                      ?.copyWith(
                                          fontWeight: FontWeight.w600)),
                              Text(settings.deviceAddress ?? '',
                                  style: Theme.of(context)
                                      .textTheme
                                      .bodySmall),
                            ],
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.delete_outline_rounded),
                          color: AppColors.error,
                          tooltip: 'Remove printer',
                          onPressed: () => notifier.clearDevice(),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    OutlinedButton.icon(
                      icon: _isTesting
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(
                                  strokeWidth: 2))
                          : const Icon(Icons.print_rounded),
                      label: const Text('Test Print'),
                      onPressed: _isTesting ? null : _testPrint,
                    ),
                  ] else
                    Text('No printer selected',
                        style: Theme.of(context)
                            .textTheme
                            .bodyMedium
                            ?.copyWith(
                              color: Theme.of(context)
                                  .colorScheme
                                  .onSurfaceVariant,
                            )),
                ],
              ),
            ),
          ),

          const SizedBox(height: 16),

          // ── Paper size ───────────────────────────────────────────
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Paper Size',
                      style: Theme.of(context).textTheme.titleSmall),
                  const SizedBox(height: 8),
                  Row(
                    children: PaperSize.values.map((size) {
                      final selected = settings.paperSize == size;
                      return Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ChoiceChip(
                          label: Text(size.label),
                          selected: selected,
                          onSelected: (_) =>
                              notifier.setPaperSize(size),
                        ),
                      );
                    }).toList(),
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 16),

          // ── Auto-print toggle ────────────────────────────────────
          Card(
            child: SwitchListTile(
              title: const Text('Auto-print after saving bill'),
              subtitle: const Text(
                  'Automatically print when a bill is saved'),
              value: settings.autoPrint,
              onChanged: notifier.setAutoPrint,
            ),
          ),

          const SizedBox(height: 24),

          // ── Paired devices section ───────────────────────────────
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Paired Bluetooth Devices',
                  style: Theme.of(context).textTheme.titleSmall),
              FilledButton.tonal(
                onPressed: _isScanning ? null : _startScan,
                child: _isScanning
                    ? const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          SizedBox(
                            width: 14,
                            height: 14,
                            child: CircularProgressIndicator(
                                strokeWidth: 2),
                          ),
                          SizedBox(width: 6),
                          Text('Loading…'),
                        ],
                      )
                    : const Text('Load Devices'),
              ),
            ],
          ),

          const SizedBox(height: 8),

          if (_devices.isEmpty && !_isScanning)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 24),
              child: Center(
                child: Column(
                  children: [
                    Icon(Icons.bluetooth_searching_rounded,
                        size: 48,
                        color: Theme.of(context).colorScheme.outlineVariant),
                    const SizedBox(height: 8),
                    Text('Tap Load Devices to list paired printers',
                        style: Theme.of(context)
                            .textTheme
                            .bodyMedium
                            ?.copyWith(
                              color: Theme.of(context)
                                  .colorScheme
                                  .onSurfaceVariant,
                            )),
                  ],
                ),
              ),
            )
          else
            ..._devices.map(
              (device) => _DeviceTile(
                device: device,
                isDefault:
                    device.macAdress == settings.deviceAddress,
                onSelect: () => _selectDevice(device),
              ),
            ),
        ],
      ),
    );
  }
}

class _DeviceTile extends StatelessWidget {
  const _DeviceTile({
    required this.device,
    required this.isDefault,
    required this.onSelect,
  });

  final BluetoothInfo device;
  final bool isDefault;
  final VoidCallback onSelect;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        leading: Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: isDefault
                ? colorScheme.primaryContainer
                : colorScheme.surfaceContainerHighest,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(
            Icons.print_rounded,
            color: isDefault
                ? colorScheme.onPrimaryContainer
                : colorScheme.onSurfaceVariant,
          ),
        ),
        title: Text(
          device.name.isNotEmpty ? device.name : 'Unknown Device',
          style: const TextStyle(fontWeight: FontWeight.w500),
        ),
        subtitle: Text(device.macAdress),
        trailing: isDefault
            ? Icon(Icons.check_circle_rounded,
                color: colorScheme.primary)
            : FilledButton.tonal(
                onPressed: onSelect,
                child: const Text('Select'),
              ),
      ),
    );
  }
}
