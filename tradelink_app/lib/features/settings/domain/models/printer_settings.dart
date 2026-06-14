enum PaperSize { mm58, mm80 }

extension PaperSizeX on PaperSize {
  String get label => this == PaperSize.mm58 ? '58 mm' : '80 mm';
  int get btPrintConfig => this == PaperSize.mm58 ? 1 : 2; // Config.mm58/mm80
  int get charsPerLine => this == PaperSize.mm58 ? 32 : 48;
}

class PrinterSettings {
  const PrinterSettings({
    this.deviceAddress,
    this.deviceName,
    this.paperSize = PaperSize.mm80,
    this.autoPrint = false,
  });

  final String? deviceAddress;
  final String? deviceName;
  final PaperSize paperSize;
  final bool autoPrint;

  bool get hasPrinter =>
      deviceAddress != null && deviceAddress!.isNotEmpty;

  PrinterSettings copyWith({
    String? deviceAddress,
    String? deviceName,
    PaperSize? paperSize,
    bool? autoPrint,
    bool clearDevice = false,
  }) =>
      PrinterSettings(
        deviceAddress:
            clearDevice ? null : (deviceAddress ?? this.deviceAddress),
        deviceName: clearDevice ? null : (deviceName ?? this.deviceName),
        paperSize: paperSize ?? this.paperSize,
        autoPrint: autoPrint ?? this.autoPrint,
      );

  Map<String, dynamic> toJson() => {
        'deviceAddress': deviceAddress,
        'deviceName': deviceName,
        'paperSize': paperSize.index,
        'autoPrint': autoPrint,
      };

  factory PrinterSettings.fromJson(Map<String, dynamic> json) =>
      PrinterSettings(
        deviceAddress: json['deviceAddress'] as String?,
        deviceName: json['deviceName'] as String?,
        paperSize: PaperSize.values[json['paperSize'] as int? ?? 1],
        autoPrint: json['autoPrint'] as bool? ?? false,
      );
}
