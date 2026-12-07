import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'direct_thermal_printer_service.dart';
import '../utils/order_item_variant.dart';
import '../utils/offer_display_lines.dart';
import '../utils/order_fulfillment.dart';
import '../repositories/prize_management_repository.dart';

class ReceiptPrinterSettings {
  const ReceiptPrinterSettings({
    this.enabled = true,
    this.paperWidth = '80',
    this.customPaperWidthMm = 80,
    this.fontSize = 'medium',
    this.copyCount = 1,
    this.kitchenCopy = true,
    this.cashierCopy = false,
    this.driverCopy = true,
    this.showOrderNumber = true,
    this.showCustomer = true,
    this.showItems = true,
    this.showExtras = true,
    this.showNotes = true,
    this.showPrices = true,
    this.showAddress = true,
    this.hideKitchenPrices = true,
    this.autoPrintAfterAccept = false,
    this.autoCut = true,
    this.beep = false,
    this.printStoreName = true,
    this.printStoreLogo = false,
    this.language = 'store',
    this.connectionMode = 'system',
    this.directTransport = 'bluetooth',
    this.directDeviceId,
    this.directDeviceName,
    this.networkHost,
    this.networkPort = 9100,
    this.printerUrl,
    this.printerName,
  });

  final bool enabled;
  final String paperWidth;
  final double customPaperWidthMm;
  final String fontSize;
  final int copyCount;
  final bool kitchenCopy;
  final bool cashierCopy;
  final bool driverCopy;
  final bool showOrderNumber;
  final bool showCustomer;
  final bool showItems;
  final bool showExtras;
  final bool showNotes;
  final bool showPrices;
  final bool showAddress;
  final bool hideKitchenPrices;
  final bool autoPrintAfterAccept;
  final bool autoCut;
  final bool beep;
  final bool printStoreName;
  final bool printStoreLogo;
  final String language;
  final String connectionMode;
  final String directTransport;
  final String? directDeviceId;
  final String? directDeviceName;
  final String? networkHost;
  final int networkPort;
  final String? printerUrl;
  final String? printerName;

  double get effectivePaperWidthMm {
    if (paperWidth == 'custom') {
      return customPaperWidthMm.clamp(40, 150).toDouble();
    }
    return double.tryParse(paperWidth) ?? 80;
  }

  bool get usesDirectPrinter => connectionMode == 'direct';

  ReceiptPrinterSettings copyWith({
    bool? enabled,
    String? paperWidth,
    double? customPaperWidthMm,
    String? fontSize,
    int? copyCount,
    bool? kitchenCopy,
    bool? cashierCopy,
    bool? driverCopy,
    bool? showOrderNumber,
    bool? showCustomer,
    bool? showItems,
    bool? showExtras,
    bool? showNotes,
    bool? showPrices,
    bool? showAddress,
    bool? hideKitchenPrices,
    bool? autoPrintAfterAccept,
    bool? autoCut,
    bool? beep,
    bool? printStoreName,
    bool? printStoreLogo,
    String? language,
    String? connectionMode,
    String? directTransport,
    String? directDeviceId,
    String? directDeviceName,
    String? networkHost,
    int? networkPort,
    String? printerUrl,
    String? printerName,
    bool clearPrinter = false,
    bool clearDirectDevice = false,
  }) {
    return ReceiptPrinterSettings(
      enabled: enabled ?? this.enabled,
      paperWidth: paperWidth ?? this.paperWidth,
      customPaperWidthMm: customPaperWidthMm ?? this.customPaperWidthMm,
      fontSize: fontSize ?? this.fontSize,
      copyCount: copyCount ?? this.copyCount,
      kitchenCopy: kitchenCopy ?? this.kitchenCopy,
      cashierCopy: cashierCopy ?? this.cashierCopy,
      driverCopy: driverCopy ?? this.driverCopy,
      showOrderNumber: showOrderNumber ?? this.showOrderNumber,
      showCustomer: showCustomer ?? this.showCustomer,
      showItems: showItems ?? this.showItems,
      showExtras: showExtras ?? this.showExtras,
      showNotes: showNotes ?? this.showNotes,
      showPrices: showPrices ?? this.showPrices,
      showAddress: showAddress ?? this.showAddress,
      hideKitchenPrices: hideKitchenPrices ?? this.hideKitchenPrices,
      autoPrintAfterAccept: autoPrintAfterAccept ?? this.autoPrintAfterAccept,
      autoCut: autoCut ?? this.autoCut,
      beep: beep ?? this.beep,
      printStoreName: printStoreName ?? this.printStoreName,
      printStoreLogo: printStoreLogo ?? this.printStoreLogo,
      language: language ?? this.language,
      connectionMode: connectionMode ?? this.connectionMode,
      directTransport: directTransport ?? this.directTransport,
      directDeviceId: clearDirectDevice ? null : (directDeviceId ?? this.directDeviceId),
      directDeviceName: clearDirectDevice ? null : (directDeviceName ?? this.directDeviceName),
      networkHost: networkHost ?? this.networkHost,
      networkPort: networkPort ?? this.networkPort,
      printerUrl: clearPrinter ? null : (printerUrl ?? this.printerUrl),
      printerName: clearPrinter ? null : (printerName ?? this.printerName),
    );
  }

  Map<String, dynamic> toJson() => {
        'enabled': enabled,
        'paperWidth': paperWidth,
        'customPaperWidthMm': customPaperWidthMm,
        'fontSize': fontSize,
        'copyCount': copyCount,
        'kitchenCopy': kitchenCopy,
        'cashierCopy': cashierCopy,
        'driverCopy': driverCopy,
        'showOrderNumber': showOrderNumber,
        'showCustomer': showCustomer,
        'showItems': showItems,
        'showExtras': showExtras,
        'showNotes': showNotes,
        'showPrices': showPrices,
        'showAddress': showAddress,
        'hideKitchenPrices': hideKitchenPrices,
        'autoPrintAfterAccept': autoPrintAfterAccept,
        'autoCut': autoCut,
        'beep': beep,
        'printStoreName': printStoreName,
        'printStoreLogo': printStoreLogo,
        'language': language,
        'connectionMode': connectionMode,
        'directTransport': directTransport,
        'directDeviceId': directDeviceId,
        'directDeviceName': directDeviceName,
        'networkHost': networkHost,
        'networkPort': networkPort,
        'printerUrl': printerUrl,
        'printerName': printerName,
      };

  factory ReceiptPrinterSettings.fromJson(Map<String, dynamic> json) {
    bool b(String key, bool fallback) => json[key] is bool ? json[key] as bool : fallback;
    return ReceiptPrinterSettings(
      enabled: b('enabled', true),
      paperWidth: json['paperWidth']?.toString() ?? '80',
      customPaperWidthMm: (json['customPaperWidthMm'] as num?)?.toDouble() ?? 80,
      fontSize: json['fontSize']?.toString() ?? 'medium',
      copyCount: ((json['copyCount'] as num?)?.toInt() ?? 1).clamp(1, 3),
      kitchenCopy: b('kitchenCopy', true),
      cashierCopy: b('cashierCopy', false),
      driverCopy: b('driverCopy', true),
      showOrderNumber: b('showOrderNumber', true),
      showCustomer: b('showCustomer', true),
      showItems: b('showItems', true),
      showExtras: b('showExtras', true),
      showNotes: b('showNotes', true),
      showPrices: b('showPrices', true),
      showAddress: b('showAddress', true),
      hideKitchenPrices: b('hideKitchenPrices', true),
      autoPrintAfterAccept: b('autoPrintAfterAccept', false),
      autoCut: b('autoCut', true),
      beep: b('beep', false),
      printStoreName: b('printStoreName', true),
      printStoreLogo: b('printStoreLogo', false),
      language: json['language']?.toString() ?? 'store',
      connectionMode: json['connectionMode']?.toString() ?? 'system',
      directTransport: json['directTransport']?.toString() ?? 'bluetooth',
      directDeviceId: json['directDeviceId']?.toString(),
      directDeviceName: json['directDeviceName']?.toString(),
      networkHost: json['networkHost']?.toString(),
      networkPort: (json['networkPort'] as num?)?.toInt() ?? 9100,
      printerUrl: json['printerUrl']?.toString(),
      printerName: json['printerName']?.toString(),
    );
  }
}

class ReceiptPrintResult {
  const ReceiptPrintResult({required this.success, required this.message});
  final bool success;
  final String message;
}

class ReceiptPrinterService {
  ReceiptPrinterService._();
  static final ReceiptPrinterService instance = ReceiptPrinterService._();

  // Printer preferences are intentionally scoped to the signed-in store account.
  // The database guarantees one store per owner account, so using the authenticated
  // user id keeps printer/receipt configuration isolated between stores even when
  // multiple merchants use the same Android device.
  static const _legacySettingsKey = 'hala_partner_receipt_printer_settings_v1';
  static const _settingsKeyPrefix = 'hala_partner_receipt_printer_settings_v2_';
  static const _printStatePrefix = 'hala_partner_order_print_state_';

  String _settingsKeyForCurrentAccount() {
    final userId = Supabase.instance.client.auth.currentUser?.id.trim();
    if (userId == null || userId.isEmpty) return '${_settingsKeyPrefix}signed_out';
    return '$_settingsKeyPrefix$userId';
  }

  Future<ReceiptPrinterSettings> loadSettings() async {
    final prefs = await SharedPreferences.getInstance();
    final scopedKey = _settingsKeyForCurrentAccount();
    var raw = prefs.getString(scopedKey);

    // One-time compatibility migration from Stage 208 and earlier. This preserves
    // the current merchant's printer configuration, then all future writes stay
    // isolated under that merchant account.
    if ((raw == null || raw.isEmpty) && scopedKey != '${_settingsKeyPrefix}signed_out') {
      final legacy = prefs.getString(_legacySettingsKey);
      if (legacy != null && legacy.isNotEmpty) {
        raw = legacy;
        await prefs.setString(scopedKey, legacy);
      }
    }

    if (raw == null || raw.isEmpty) return const ReceiptPrinterSettings();
    try {
      return ReceiptPrinterSettings.fromJson(
        Map<String, dynamic>.from(jsonDecode(raw) as Map),
      );
    } catch (_) {
      return const ReceiptPrinterSettings();
    }
  }

  Future<void> saveSettings(ReceiptPrinterSettings settings) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _settingsKeyForCurrentAccount(),
      jsonEncode(settings.toJson()),
    );
  }

  Future<List<Printer>> listPrinters() async {
    try {
      final printers = await Printing.listPrinters();
      printers.sort((a, b) {
        if (a.isDefault != b.isDefault) return a.isDefault ? -1 : 1;
        return a.name.toLowerCase().compareTo(b.name.toLowerCase());
      });
      return printers;
    } catch (_) {
      return const <Printer>[];
    }
  }

  Future<Printer?> selectedPrinter(ReceiptPrinterSettings settings) async {
    final printers = await listPrinters();
    if (printers.isEmpty) return null;
    for (final printer in printers) {
      if (settings.printerUrl != null && printer.url == settings.printerUrl) {
        return printer;
      }
    }
    for (final printer in printers) {
      if (settings.printerName != null && printer.name == settings.printerName) {
        return printer;
      }
    }
    // Some Android print services recreate the printer URL between sessions.
    // When that happens, prefer the current system default (or the only printer)
    // so one-tap printing can still be attempted before opening the print dialog.
    for (final printer in printers) {
      if (printer.isDefault) return printer;
    }
    if (printers.length == 1) return printers.first;
    return null;
  }

  Future<ReceiptPrintResult> testConnection() async {
    final settings = await loadSettings();
    if (!settings.enabled) {
      return const ReceiptPrintResult(success: false, message: 'فعّل الطباعة أولًا');
    }
    if (settings.usesDirectPrinter) {
      final result = await DirectThermalPrinterService.instance.testConnection(
        transport: settings.directTransport,
        deviceId: settings.directDeviceId,
        host: settings.networkHost,
        port: settings.networkPort,
      );
      return ReceiptPrintResult(success: result.success, message: result.message);
    }
    final printer = await selectedPrinter(settings);
    if (printer == null) {
      return const ReceiptPrintResult(
        success: false,
        message: 'اختر طابعة افتراضية من الإعدادات أولًا',
      );
    }
    return ReceiptPrintResult(
      success: true,
      message: 'الطابعة الافتراضية متاحة: ${printer.name}',
    );
  }

  Future<Map<String, dynamic>?> getLastPrintState(String orderId) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString('$_printStatePrefix$orderId');
    if (raw == null) return null;
    try {
      return Map<String, dynamic>.from(jsonDecode(raw) as Map);
    } catch (_) {
      return null;
    }
  }

  Future<void> _setPrintState(
    String orderId, {
    required bool success,
    required String message,
  }) async {
    if (orderId.isEmpty) return;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      '$_printStatePrefix$orderId',
      jsonEncode({
        'success': success,
        'message': message,
        'printedAt': DateTime.now().toIso8601String(),
      }),
    );
  }

  Future<ReceiptPrintResult> printOrder({
    required Map<String, dynamic> order,
    required Map<String, dynamic>? store,
    required String appLanguage,
    bool allowPrinterDialog = true,
    bool testPrint = false,
  }) async {
    final settings = await loadSettings();
    final orderId = order['id']?.toString() ?? '';
    if (!settings.enabled) {
      const result = ReceiptPrintResult(success: false, message: 'الطباعة معطلة من الإعدادات');
      await _setPrintState(orderId, success: false, message: result.message);
      return result;
    }
    try {
      // Optional, read-only enrichment. Preserve the original order and printer
      // workflow if the prize RPC is absent, unavailable, or returns no prize.
      Map<String, dynamic> receiptOrder = order;
      if (!testPrint && orderId.isNotEmpty && order['prize_info'] == null) {
        try {
          final prize = await PrizeManagementRepository.instance
              .orderPrizeMetadata(orderId)
              .timeout(const Duration(seconds: 3));
          if (prize != null) {
            receiptOrder = {...order, 'prize_info': prize};
          }
        } catch (_) {
          // Never block printing an ordinary order due to prize metadata.
        }
      }
      // A status response can omit delivery coordinates. Re-read only the
      // saved destination of this exact store/order, never the store's GPS.
      final storeId = store?['id']?.toString() ?? '';
      if (!testPrint && !isPickupOrder(receiptOrder) && _driverLocationUrl(receiptOrder) == null &&
          orderId.isNotEmpty && storeId.isNotEmpty) {
        try {
          final saved = await Supabase.instance.client
              .from('orders')
              .select('delivery_latitude,delivery_longitude')
              .eq('id', orderId)
              .eq('store_id', storeId)
              .maybeSingle()
              .timeout(const Duration(seconds: 3));
          if (saved != null && _driverLocationUrl(saved) != null) {
            receiptOrder = {...receiptOrder, ...saved};
          }
        } catch (_) {
          // Missing location or connectivity must not block printing.
        }
      }
      final bytes = await _buildReceiptPdf(
        order: receiptOrder,
        store: store,
        settings: settings,
        appLanguage: appLanguage,
        testPrint: testPrint,
      );
      bool printed = false;
      String message = 'تعذرت الطباعة';
      final isIOS = !kIsWeb && defaultTargetPlatform == TargetPlatform.iOS;

      // Use the same direct thermal path on Android and iOS whenever the store
      // selected a direct printer. On iOS the native MethodChannel bridge sends
      // ESC/POS raster data straight to the configured BLE or Wi-Fi/LAN printer
      // (for network printers this is TCP/IP, normally port 9100), so no AirPrint
      // dialog is shown. System/AirPrint remains available only when the store
      // explicitly uses system printing instead of a direct printer.
      if (settings.usesDirectPrinter) {
        final direct = await DirectThermalPrinterService.instance.printPdf(
          pdfBytes: bytes,
          transport: settings.directTransport,
          deviceId: settings.directDeviceId,
          host: settings.networkHost,
          port: settings.networkPort,
          paperWidthMm: settings.effectivePaperWidthMm,
          autoCut: settings.autoCut,
          beep: settings.beep,
        );
        printed = direct.success;
        message = testPrint && direct.success ? 'تم إرسال صفحة الاختبار للطابعة الحرارية مباشرة' : direct.message;
      } else if (isIOS) {
        // System/AirPrint fallback is used only when direct thermal printing is not
        // selected in settings. Direct Wi-Fi/LAN printing above is silent and does
        // not open this sheet.
        if (!allowPrinterDialog) {
          printed = false;
          message = 'على iPhone وiPad استخدم زر طباعة داخل الطلب لاختيار الطابعة من نافذة iOS.';
        } else {
          try {
            printed = await Printing.layoutPdf(
              onLayout: (_) async => bytes,
              name: testPrint ? 'Hala Talab Test' : 'Hala Talab Order',
            );
            message = printed
                ? (testPrint
                    ? 'تم إرسال صفحة الاختبار عبر طباعة iPhone/iPad'
                    : 'تم إرسال الطلب عبر طباعة iPhone/iPad')
                : 'تم إلغاء نافذة الطباعة قبل إرسال الورقة';
          } catch (error) {
            if (kDebugMode) debugPrint('iOS system print dialog failed: $error');
            message = 'تعذرت الطباعة عبر خدمة الطباعة في iPhone/iPad: $error';
          }
        }
      } else {
        // System printing supports general printers (inkjet/laser/thermal drivers).
        // Try the saved printer first. If Android/driver refuses silent direct
        // printing, manual/test printing can safely fall back to the native
        // print dialog instead of reporting a USB/ESC-POS failure.
        final printer = await selectedPrinter(settings);
        printed = false;
        String? directFailureMessage;

        if (printer != null) {
          try {
            printed = await Printing.directPrintPdf(
              printer: printer,
              onLayout: (_) async => bytes,
              name: testPrint ? 'Hala Talab Test' : 'Hala Talab Order',
            );
          } catch (error) {
            directFailureMessage = error.toString();
            if (kDebugMode) {
              debugPrint('Direct system print failed, fallback may be used: $error');
            }
          }
        }

        if (!printed && allowPrinterDialog) {
          try {
            printed = await Printing.layoutPdf(
              onLayout: (_) async => bytes,
              name: testPrint ? 'Hala Talab Test' : 'Hala Talab Order',
            );
            message = printed
                ? (testPrint
                    ? 'تم إرسال صفحة الاختبار عبر خدمة الطباعة في الجهاز'
                    : 'تم إرسال الطلب عبر خدمة الطباعة في الجهاز')
                : 'تم إلغاء نافذة الطباعة قبل إرسال الورقة';
          } catch (error) {
            if (kDebugMode) debugPrint('System print dialog failed: $error');
            message = 'تعذرت الطباعة عبر خدمة الطباعة في الجهاز: $error';
          }
        } else if (printed) {
          message = testPrint
              ? 'تم إرسال صفحة الاختبار للطابعة الافتراضية'
              : 'تم إرسال الطلب للطابعة الافتراضية';
        } else if (printer == null) {
          message = allowPrinterDialog
              ? 'اختر طابعة من نافذة الطباعة في الجهاز'
              : 'لم يتم اختيار طابعة افتراضية؛ استخدم زر الطباعة اليدوي لاختيار الطابعة';
        } else {
          message = directFailureMessage == null
              ? 'تعذرت الطباعة المباشرة على ${printer.name}. استخدم زر الطباعة اليدوي لفتح خدمة الطباعة في الجهاز.'
              : 'تعذرت الطباعة المباشرة على ${printer.name}. استخدم زر الطباعة اليدوي لفتح خدمة الطباعة في الجهاز.';
        }
      }
      await _setPrintState(orderId, success: printed, message: message);
      return ReceiptPrintResult(success: printed, message: message);
    } catch (error, stack) {
      if (kDebugMode) debugPrint('Receipt printing failed: $error\n$stack');
      final message = 'فشلت الطباعة: $error';
      await _setPrintState(orderId, success: false, message: message);
      return ReceiptPrintResult(success: false, message: message);
    }
  }

  Future<Uint8List> _buildReceiptPdf({
    required Map<String, dynamic> order,
    required Map<String, dynamic>? store,
    required ReceiptPrinterSettings settings,
    required String appLanguage,
    required bool testPrint,
  }) async {
    final document = pw.Document();
    final language = settings.language == 'store' ? appLanguage : settings.language;
    final isArabicLike = language != 'en';
    pw.Font? arabicFont;
    pw.Font? latinFont;
    try {
      arabicFont = await PdfGoogleFonts.notoSansArabicRegular();
    } catch (_) {
      arabicFont = null;
    }
    try {
      latinFont = await PdfGoogleFonts.notoSansRegular();
    } catch (_) {
      latinFont = null;
    }
    // Keep Arabic/Kurdish shaping while also supporting English product names,
    // order codes and mixed-language receipts without square placeholder glyphs.
    final baseFont = isArabicLike
        ? (arabicFont ?? latinFont ?? pw.Font.helvetica())
        : (latinFont ?? arabicFont ?? pw.Font.helvetica());
    final fallbackFonts = <pw.Font>[
      if (arabicFont != null && !identical(arabicFont, baseFont)) arabicFont,
      if (latinFont != null && !identical(latinFont, baseFont)) latinFont,
    ];
    pw.ImageProvider? storeLogo;
    final logoUrl = store?['logo_url']?.toString().trim() ?? '';
    if (logoUrl.isNotEmpty) {
      try {
        storeLogo = await networkImage(logoUrl);
      } catch (_) {
        storeLogo = null;
      }
    }
    pw.ImageProvider? halaReceiptLogo;
    try {
      final logoBytes = await rootBundle.load('assets/images/hala_receipt_logo_bw.png');
      halaReceiptLogo = pw.MemoryImage(logoBytes.buffer.asUint8List());
    } catch (_) {
      halaReceiptLogo = null;
    }
    final fontSize = switch (settings.fontSize) {
      'small' => 8.5,
      'large' => 12.0,
      _ => 10.0,
    };
    final widthMm = settings.effectivePaperWidthMm;
    final items = List<Map<String, dynamic>>.from(
      order['order_items'] as List? ?? const [],
    );
    final copiesPerTemplate = settings.copyCount.clamp(1, 3);
    const templates = <String>['unified'];

    for (final template in templates) {
      for (var copy = 0; copy < copiesPerTemplate; copy++) {
        // Compact thermal-roll estimate. Keep the QR fully inside the page,
        // but avoid the large blank tail after it. The height grows with items.
        final hasLocationQr = _receiptQrData(order, testPrint) != null;
        final estimatedMm = 94 +
            (items.length * 7) +
            (settings.showNotes ? 5 : 0) +
            (hasLocationQr ? 48 : 0);

        if (settings.usesDirectPrinter) {
          // Thermal roll: keep a readable font and let the receipt grow vertically.
          // Do not shrink long orders just to force them onto a fixed sheet.
          final pageHeightMm = estimatedMm.clamp(80, 700).toDouble();
          final format = PdfPageFormat(
            widthMm * PdfPageFormat.mm,
            pageHeightMm * PdfPageFormat.mm,
            marginAll: 1.5 * PdfPageFormat.mm,
          );
          document.addPage(
            pw.Page(
              pageFormat: format,
              theme: pw.ThemeData.withFont(base: baseFont, bold: baseFont),
              build: (context) => pw.Directionality(
                textDirection: isArabicLike ? pw.TextDirection.rtl : pw.TextDirection.ltr,
                child: _receiptBody(
                  order: order,
                  store: store,
                  settings: settings,
                  template: template,
                  fontSize: fontSize,
                  testPrint: testPrint,
                  copyIndex: copy + 1,
                  storeLogo: storeLogo,
                  halaReceiptLogo: halaReceiptLogo,
                  language: language,
                  fallbackFonts: fallbackFonts,
                ),
              ),
            ),
          );
        } else {
          // General Android print service / fixed-sheet printers:
          // paginate long orders instead of creating one extremely tall PDF page.
          // A very tall page gets scaled down by drivers such as Canon/Epson,
          // which makes the receipt text tiny. 80x140 mm stays readable and can
          // expand to page 2, 3, ... automatically when the order is long.
          final fixedPageHeightMm = widthMm <= 80 ? 140.0 : 190.0;
          final format = PdfPageFormat(
            widthMm * PdfPageFormat.mm,
            fixedPageHeightMm * PdfPageFormat.mm,
          );
          document.addPage(
            pw.MultiPage(
              pageFormat: format,
              margin: pw.EdgeInsets.all(3 * PdfPageFormat.mm),
              theme: pw.ThemeData.withFont(base: baseFont, bold: baseFont),
              maxPages: 30,
              build: (context) => _receiptWidgets(
                order: order,
                store: store,
                settings: settings,
                template: template,
                fontSize: fontSize,
                testPrint: testPrint,
                copyIndex: copy + 1,
                storeLogo: storeLogo,
                halaReceiptLogo: halaReceiptLogo,
                language: language,
                fallbackFonts: fallbackFonts,
              )
                  .map(
                    (widget) => pw.Directionality(
                      textDirection:
                          isArabicLike ? pw.TextDirection.rtl : pw.TextDirection.ltr,
                      child: widget,
                    ),
                  )
                  .toList(),
            ),
          );
        }
      }
    }
    return document.save();
  }

  List<pw.Widget> _receiptWidgets({
    required Map<String, dynamic> order,
    required Map<String, dynamic>? store,
    required ReceiptPrinterSettings settings,
    required String template,
    required double fontSize,
    required bool testPrint,
    required int copyIndex,
    required pw.ImageProvider? storeLogo,
    required pw.ImageProvider? halaReceiptLogo,
    required String language,
    required List<pw.Font> fallbackFonts,
  }) {
    final items = List<Map<String, dynamic>>.from(
      order['order_items'] as List? ?? const [],
    );
    final orderId = order['id']?.toString() ?? '';
    final number = _cleanReceiptText(order['order_number']?.toString() ??
        (orderId.length >= 6 ? orderId.substring(0, 6) : orderId));
    final storeName = _cleanReceiptText(store?['name']?.toString().trim() ?? 'هلا طلب');
    final customer = _cleanReceiptText((order['customer_name'] ?? '-').toString());
    final total = (order['total'] as num?)?.toDouble() ?? 0;
    final note = _cleanReceiptText(_firstText(order, const ['notes', 'note', 'customer_note', 'order_note']));
    final created = DateTime.tryParse(order['created_at']?.toString() ?? '')?.toLocal();
    final copiesPerTemplate = settings.copyCount.clamp(1, 3);
    String tr(String ar, String en, String ku) => language == 'en' ? en : (language == 'ku' ? ku : ar);
    final showPrices = settings.showPrices;
    final lineColor = PdfColors.grey600;

    pw.Widget text(String value, {double? size, bool bold = false, pw.TextAlign? align}) =>
        pw.Text(
          value,
          textAlign: align,
          style: pw.TextStyle(
            fontSize: size ?? fontSize,
            fontWeight: bold ? pw.FontWeight.bold : pw.FontWeight.normal,
            fontFallback: fallbackFonts,
          ),
        );

    final rows = <pw.Widget>[];
    final headerLogoWidthMm = settings.effectivePaperWidthMm <= 58 ? 15.0 : 18.0;

    rows.add(
      pw.Row(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Expanded(
            child: pw.Column(
              mainAxisSize: pw.MainAxisSize.min,
              children: [
                if (halaReceiptLogo != null)
                  pw.Container(
                    width: headerLogoWidthMm * PdfPageFormat.mm,
                    height: headerLogoWidthMm * PdfPageFormat.mm,
                    child: pw.Image(halaReceiptLogo, fit: pw.BoxFit.contain),
                  )
                else
                  pw.Container(
                    width: headerLogoWidthMm * PdfPageFormat.mm,
                    height: headerLogoWidthMm * PdfPageFormat.mm,
                    alignment: pw.Alignment.center,
                    decoration: pw.BoxDecoration(
                      border: pw.Border.all(color: PdfColors.black, width: 1),
                      shape: pw.BoxShape.circle,
                    ),
                    child: text('HT', size: fontSize + 1, bold: true, align: pw.TextAlign.center),
                  ),
                pw.SizedBox(height: 0.3 * PdfPageFormat.mm),
                text(
                  language == 'en' ? 'Hala Talab' : 'هلا طلب',
                  size: fontSize + 0.3,
                  bold: true,
                  align: pw.TextAlign.center,
                ),
              ],
            ),
          ),
          pw.SizedBox(width: 1 * PdfPageFormat.mm),
          pw.Expanded(
            child: pw.Padding(
              padding: pw.EdgeInsets.only(left: 1 * PdfPageFormat.mm),
              child: pw.Column(
                mainAxisSize: pw.MainAxisSize.min,
                children: [
                  if (storeLogo != null)
                    pw.Container(
                      width: headerLogoWidthMm * PdfPageFormat.mm,
                      height: headerLogoWidthMm * PdfPageFormat.mm,
                      child: pw.Image(storeLogo, fit: pw.BoxFit.contain),
                    )
                  else
                    pw.Container(
                      width: headerLogoWidthMm * PdfPageFormat.mm,
                      height: headerLogoWidthMm * PdfPageFormat.mm,
                      alignment: pw.Alignment.center,
                      decoration: pw.BoxDecoration(
                        border: pw.Border.all(color: PdfColors.black, width: 1),
                        shape: pw.BoxShape.circle,
                      ),
                      child: text('S', size: fontSize + 1, bold: true, align: pw.TextAlign.center),
                    ),
                  pw.SizedBox(height: 0.3 * PdfPageFormat.mm),
                  text(
                    storeName,
                    size: fontSize + 0.8,
                    bold: true,
                    align: pw.TextAlign.center,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
    if (testPrint) {
      rows.add(pw.SizedBox(height: 1.2 * PdfPageFormat.mm));
      rows.add(
        text(
          tr('اختبار طباعة هلا طلب', 'Hala Talab print test', 'تاقیکردنەوەی چاپی هەلا تەلەب'),
          size: fontSize + 1,
          bold: true,
          align: pw.TextAlign.center,
        ),
      );
    }
    if (copiesPerTemplate > 1) {
      rows.add(
        text(
          '${tr('نسخة', 'Copy', 'کۆپی')} $copyIndex',
          size: fontSize - 0.2,
          align: pw.TextAlign.center,
        ),
      );
    }
    rows.add(pw.SizedBox(height: 0.3 * PdfPageFormat.mm));
    rows.add(pw.Divider(color: lineColor));

    final dateText = created == null
        ? ''
        : '${created.year}-${created.month.toString().padLeft(2, '0')}-${created.day.toString().padLeft(2, '0')}';
    final timeText = created == null
        ? ''
        : '${created.hour.toString().padLeft(2, '0')}:${created.minute.toString().padLeft(2, '0')}';
    if (settings.showOrderNumber || created != null) {
      rows.add(
        pw.Row(
          mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
          children: [
            if (settings.showOrderNumber)
              text('${tr('طلب', 'Order', 'داواکاری')} #$number', size: fontSize + 1.8, bold: true),
            if (created != null)
              text('$timeText  $dateText', size: fontSize, bold: true),
          ],
        ),
      );
    }

    if (settings.showCustomer) {
      rows.add(_receiptLabelValue(tr('الزبون', 'Customer', 'کڕیار'), customer, text));
    }
    final customerPhone = _cleanReceiptText(_firstText(order, const [
      'customer_phone',
      'delivery_phone',
      'phone',
      'phone_number',
    ]));
    // Delivery zone and charged fee are read from the saved order, never from
    // the store's current fee settings. The order total already includes the
    // delivery charge; do not add it a second time.
    final zoneRaw = _firstText(order, const [
      'delivery_area_name',
      'delivery_zone_name',
      'delivery_zone',
      'zone_name',
      'delivery_area',
    ]).trim();
    final zone = _cleanReceiptText(zoneRaw);
    final rawDeliveryFee = order['delivery_fee'];
    final deliveryFee = rawDeliveryFee is num
        ? rawDeliveryFee.toDouble()
        : double.tryParse(rawDeliveryFee?.toString().trim() ?? '') ?? 0;
    final pickup = !testPrint && isPickupOrder(order);
    if (pickup) {
      rows.add(_receiptLabelValue(tr('نوع الطلب', 'Order type', 'جۆری داواکاری'),
          tr('استلام من المحل – سفري', 'Store pickup', 'وەرگرتن لە فرۆشگا'), text));
      rows.add(_receiptLabelValue(tr('وقت الاستلام', 'Pickup time', 'کاتی وەرگرتن'),
          pickupOrderTime(order, language: language) ?? '—', text));
    }
    if (!pickup && zone.isNotEmpty) {
      final feeSuffix = deliveryFee > 0
          ? ' | ${deliveryFee.toStringAsFixed(0)} د.ع'
          : '';
      rows.add(_receiptLabelValue(
        tr('منطقة التوصيل', 'Delivery area', 'ناوچەی گەیاندن'),
        '$zone$feeSuffix',
        text,
      ));
    }
    if (customerPhone.isNotEmpty) {
      rows.add(_receiptLabelValue(tr('الهاتف', 'Phone', 'تەلەفۆن'), customerPhone, text));
    }
    final qrData = _receiptQrData(order, testPrint);
    if (settings.showAddress && !pickup) {
      final address = _cleanReceiptText(_firstText(order, const ['delivery_address']));
      rows.add(
        _receiptLabelValue(
          tr('العنوان', 'Address', 'ناونیشان'),
          testPrint
              ? tr('رمز QR تجريبي', 'Test QR code', 'کۆدی QR تاقیکردنەوە')
              : qrData != null
                  ? tr('امسح QR لعرض الموقع', 'Scan QR to view location', 'QR سکان بکە بۆ بینینی شوێن')
                  : address.isNotEmpty
                      ? address
                      : tr('الموقع غير متوفر', 'Location unavailable', 'شوێن بەردەست نییە'),
          text,
        ),
      );
    }
    // Keep the QR near the address, not at the potentially clipped tail.
    // A white quiet zone helps thermal printers and phone cameras.
    if (qrData != null) {
      final qrSizeMm = settings.effectivePaperWidthMm <= 58 ? 27.0 : 32.0;
      rows.add(pw.Center(
        child: pw.Container(
          color: PdfColors.white,
          padding: pw.EdgeInsets.all(3 * PdfPageFormat.mm),
          child: pw.BarcodeWidget(
            barcode: pw.Barcode.qrCode(),
            data: qrData,
            width: qrSizeMm * PdfPageFormat.mm,
            height: qrSizeMm * PdfPageFormat.mm,
            drawText: false,
          ),
        ),
      ));
    }

    rows.add(pw.Divider(color: lineColor));

    if (settings.showItems) {
      rows.add(
        pw.Row(
          children: [
            pw.SizedBox(width: 10 * PdfPageFormat.mm, child: text(tr('الكمية', 'Qty', 'ژمارە'), bold: true)),
            pw.Expanded(child: text(tr('الصنف', 'Item', 'بابەت'), bold: true)),
            if (showPrices)
              pw.SizedBox(width: 25 * PdfPageFormat.mm, child: text(tr('السعر', 'Price', 'نرخ'), bold: true, align: pw.TextAlign.left)),
          ],
        ),
      );
      rows.add(pw.SizedBox(height: 0.2));
      final printedComboIds = <String>{};
      for (final item in items) {
        final comboId = item['product_offer_id']?.toString().trim() ?? '';
        if (comboId.isNotEmpty && printedComboIds.add(comboId)) {
          final comboTitle = _cleanReceiptText(
            (item['combo_title_snapshot'] ?? item['display_combo_title'])?.toString().trim() ?? '',
          );
          final rawCount = item['combo_count'];
          final comboCount = rawCount is num && rawCount > 0 ? rawCount.toInt() : null;
          final displayTitle = comboTitle.isEmpty
              ? tr('عرض كومبو', 'Combo offer', 'ئۆفەری کۆمبۆ')
              : comboTitle;
          rows.add(text(
            comboCount == null ? displayTitle : '$displayTitle ×$comboCount',
            size: fontSize,
            bold: true,
          ));
          // Display discount as information only; never change final totals.
          double comboDiscount = 0;
          double comboTotal = 0;
          for (final comboLine in items) {
            if ((comboLine['product_offer_id']?.toString().trim() ?? '') != comboId) continue;
            final discountedUnit = _comboReceiptNumber(comboLine['unit_price'] ?? comboLine['price']) ?? 0;
            final originalUnit = _comboReceiptNumber(comboLine['original_unit_price']) ?? discountedUnit;
            final lineQuantity = _comboReceiptNumber(comboLine['quantity']) ?? 1;
            comboTotal += discountedUnit * lineQuantity;
            if (originalUnit > discountedUnit) {
              comboDiscount += (originalUnit - discountedUnit) * lineQuantity;
            }
          }
          if (showPrices) {
            rows.add(text(
              '${tr('مجموع العرض', 'Offer total', 'کۆی ئۆفەر')}: ${formatOfferAmount(comboTotal)} د.ع',
              size: fontSize - 1,
              bold: true,
            ));
          }
          if (comboDiscount > 0 && showPrices) {
            rows.add(text(
              '${tr('خصم الكومبو', 'Combo discount', 'داشکاندنی کۆمبۆ')}: ${formatOfferAmount(comboDiscount)} د.ع',
              size: fontSize - 1,
            ));
          }
        }
        final quantity = (item['quantity'] as num?)?.toInt() ?? 1;
        final name = _cleanReceiptText(orderItemDisplayName(item));
        final price = ((item['unit_price'] ?? item['price']) as num?)?.toDouble() ?? 0;
        rows.add(
          pw.Row(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.SizedBox(width: (orderItemIsHalfKg(item) ? 16 : 10) * PdfPageFormat.mm, child: text(orderItemQuantityLabel(item, quantity), size: fontSize + 0.5, bold: true)),
              pw.Expanded(child: text(name, size: fontSize + 0.5, bold: true)),
              if (showPrices)
                pw.SizedBox(
                  width: 25 * PdfPageFormat.mm,
                  child: text('${comboId.isEmpty ? (price * quantity).toStringAsFixed(0) : formatOfferAmount(price * quantity)} د.ع', bold: true, align: pw.TextAlign.left),
                ),
            ],
          ),
        );
        if (settings.showExtras) {
          final extras = _cleanReceiptText(_itemExtras(item));
          if (extras.isNotEmpty) {
            rows.add(pw.Padding(
              padding: const pw.EdgeInsets.only(top: 1, bottom: 1),
              child: text('${tr('الإضافات', 'Extras', 'زیادکراوەکان')}: $extras', size: fontSize - 1),
            ));
          }
        }
        if (settings.showNotes) {
          final itemNote = _cleanReceiptText(_firstText(item, const ['notes', 'note', 'special_instructions']));
          if (itemNote.isNotEmpty) {
            rows.add(text('${tr('ملاحظة', 'Note', 'تێبینی')}: $itemNote', size: fontSize - 1, bold: true));
          }
        }
        rows.add(pw.SizedBox(height: 0.4));
      }
    }

    // Prize metadata is optional. Never infer a free prize from a zero price.
    // This only renders server-verified metadata supplied with the order;
    // ordinary orders and printing transports remain unchanged.
    final rawPrize = order['prize_info'];
    if (!testPrint && rawPrize is Map) {
      final prize = Map<String, dynamic>.from(rawPrize);
      final prizeTitle = _cleanReceiptText(prize['prize_title']?.toString() ?? '');
      final prizeCode = _cleanReceiptText(prize['prize_code']?.toString() ?? '');
      final rawFreeItems = prize['free_items'];
      final freeItems = rawFreeItems is List ? rawFreeItems : const [];
      if (prizeTitle.isNotEmpty || prizeCode.isNotEmpty || freeItems.isNotEmpty) {
        rows.add(pw.Divider(color: lineColor));
        rows.add(text(tr('جائزة مسابقة', 'Contest prize', 'خەڵاتی پێشبڕکێ'), bold: true));
        if (prizeTitle.isNotEmpty) rows.add(text(prizeTitle));
        if (prizeCode.isNotEmpty) {
          rows.add(text('${tr('رمز الكوبون', 'Prize code', 'کۆدی خەڵات')}: $prizeCode', bold: true));
        }
        for (final raw in freeItems) {
          if (raw is! Map) continue;
          final item = Map<String, dynamic>.from(raw);
          final name = _cleanReceiptText(item['product_display_name']?.toString() ?? '');
          if (name.isEmpty) continue;
          final variant = _cleanReceiptText(item['variant_display_name']?.toString() ?? '');
          final quantity = int.tryParse(item['quantity']?.toString() ?? '') ?? 0;
          if (quantity <= 0) continue;
          rows.add(text('$name${variant.isEmpty ? '' : ' / $variant'} ×$quantity — ${tr('مجاني', 'Free', 'بەخۆڕایی')}', size: fontSize - 1));
        }
      }
    }

    if (settings.showNotes && note.isNotEmpty) {
      rows.add(pw.Divider(color: lineColor));
      rows.add(text('${tr('ملاحظة الطلب', 'Order note', 'تێبینی داواکاری')}: $note', size: fontSize + 1, bold: true));
    }
    if (showPrices) {
      rows.add(pw.Divider(color: lineColor));
      rows.add(_receiptLabelValue(tr('المجموع', 'Total', 'کۆی گشتی'), '${total.toStringAsFixed(0)} د.ع', text, bold: true));
    }


    return rows;
  }

  pw.Widget _receiptBody({
    required Map<String, dynamic> order,
    required Map<String, dynamic>? store,
    required ReceiptPrinterSettings settings,
    required String template,
    required double fontSize,
    required bool testPrint,
    required int copyIndex,
    required pw.ImageProvider? storeLogo,
    required pw.ImageProvider? halaReceiptLogo,
    required String language,
    required List<pw.Font> fallbackFonts,
  }) {
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.stretch,
      children: _receiptWidgets(
        order: order,
        store: store,
        settings: settings,
        template: template,
        fontSize: fontSize,
        testPrint: testPrint,
        copyIndex: copyIndex,
        storeLogo: storeLogo,
        halaReceiptLogo: halaReceiptLogo,
        language: language,
        fallbackFonts: fallbackFonts,
      ),
    );
  }

  pw.Widget _receiptLabelValue(
    String label,
    String value,
    pw.Widget Function(String, {double? size, bool bold, pw.TextAlign? align}) text, {
    bool bold = false,
  }) {
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(vertical: 0.5),
      child: pw.Row(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          text('$label:', bold: true),
          pw.SizedBox(width: 4),
          pw.Expanded(child: text(value, bold: bold)),
        ],
      ),
    );
  }

  double? _orderCoordinate(dynamic raw) {
    if (raw is num) return raw.toDouble();
    return double.tryParse(raw?.toString().trim() ?? '');
  }

  String? _receiptQrData(Map<String, dynamic> order, bool testPrint) {
    // Clearly distinguish the printer test from any actual customer location.
    return testPrint ? 'Hala Talab - QR print test'
        : isPickupOrder(order) ? null : _driverLocationUrl(order);
  }

  String? _driverLocationUrl(Map<String, dynamic> order) {
    for (final pair in const [
      ['delivery_latitude', 'delivery_longitude'],
      ['customer_latitude', 'customer_longitude'],
      ['latitude', 'longitude'],
    ]) {
      final latitude = _orderCoordinate(order[pair[0]]);
      final longitude = _orderCoordinate(order[pair[1]]);
      if (latitude == null || longitude == null ||
          !latitude.isFinite || !longitude.isFinite ||
          latitude < -90 || latitude > 90 || longitude < -180 || longitude > 180 ||
          (latitude == 0 && longitude == 0)) {
        continue;
      }
      return Uri.https('waze.com', '/ul', {
        'll': '$latitude,$longitude',
        'navigate': 'yes',
      }).toString();
    }
    return null;
  }

  static double? _comboReceiptNumber(dynamic value) {
    if (value is num) return value.toDouble();
    return double.tryParse(value?.toString().trim() ?? '');
  }

  String _cleanReceiptText(String value) {
    return value
        .replaceAll('\uFFFD', '')
        .replaceAll('□', '')
        .replaceAll('×', ' ')
        .replaceAll('✕', ' ')
        .replaceAll('•', '-')
        .replaceAll(RegExp(r'[\u0000-\u001F\u007F]'), ' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
  }

  String _firstText(Map<String, dynamic> map, List<String> keys) {
    for (final key in keys) {
      final value = map[key]?.toString().trim() ?? '';
      if (value.isNotEmpty && value != 'null') return value;
    }
    return '';
  }

  String _itemExtras(Map<String, dynamic> item) {
    for (final key in const ['extras', 'additions', 'options', 'selected_options', 'variants']) {
      final raw = item[key];
      if (raw is List && raw.isNotEmpty) {
        return raw.map((e) {
          if (e is Map) return (e['name'] ?? e['title'] ?? e['label'] ?? e).toString();
          return e.toString();
        }).join('، ');
      }
      if (raw is Map && raw.isNotEmpty) {
        return raw.entries.map((e) => '${e.key}: ${e.value}').join('، ');
      }
      if (raw != null && raw.toString().trim().isNotEmpty) return raw.toString();
    }
    return '';
  }
}
