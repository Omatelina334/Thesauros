import 'dart:io' show Platform;

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/services.dart';

class ParsedNotifPreview {
  final bool matched;
  final double amount;
  final String title;
  final String sourceName;
  final String reason;

  const ParsedNotifPreview({
    required this.matched,
    this.amount = 0,
    this.title = '',
    this.sourceName = '',
    this.reason = '',
  });
}

class WidgetSyncService {
  static const MethodChannel _channel =
      MethodChannel('com.thesauros.thesauros/widget');

  static void Function(String periodKey)? _openPeriodHandler;
  static VoidCallback? _autoCaptureUpdatedHandler;

  static void _bindChannelHandler() {
    if (kIsWeb || !Platform.isAndroid) return;
    if (_openPeriodHandler == null && _autoCaptureUpdatedHandler == null) {
      _channel.setMethodCallHandler(null);
      return;
    }
    _channel.setMethodCallHandler((call) async {
      switch (call.method) {
        case 'openPeriod':
          final key = call.arguments as String?;
          if (key != null && key.isNotEmpty) {
            _openPeriodHandler?.call(key);
          }
          break;
        case 'autoCaptureUpdated':
          _autoCaptureUpdatedHandler?.call();
          break;
      }
    });
  }

  static Future<void> refresh() async {
    if (kIsWeb || !Platform.isAndroid) return;
    try {
      await _channel.invokeMethod<bool>('refreshWidget');
    } on MissingPluginException {
      // Ignored in tests or non-Android platforms.
    } on PlatformException {
      // Non-fatal.
    }
  }

  static Future<bool> syncRecapSchedule({bool requestPermission = false}) async {
    if (kIsWeb || !Platform.isAndroid) return false;
    try {
      final result = await _channel.invokeMethod<bool>(
        'syncRecapSchedule',
        {'requestPermission': requestPermission},
      );
      return result ?? false;
    } on MissingPluginException {
      return false;
    } on PlatformException {
      return false;
    }
  }

  static Future<bool> sendTestRecapNotification() async {
    if (kIsWeb || !Platform.isAndroid) return false;
    try {
      final result = await _channel.invokeMethod<bool>(
        'sendTestRecapNotification',
      );
      return result ?? false;
    } on MissingPluginException {
      return false;
    } on PlatformException {
      return false;
    }
  }

  static Future<bool> isNotificationAccessGranted() async {
    if (kIsWeb || !Platform.isAndroid) return false;
    try {
      final result = await _channel.invokeMethod<bool>(
        'isNotificationAccessGranted',
      );
      return result ?? false;
    } on MissingPluginException {
      return false;
    } on PlatformException {
      return false;
    }
  }

  static Future<bool> openNotificationAccessSettings() async {
    if (kIsWeb || !Platform.isAndroid) return false;
    try {
      final result = await _channel.invokeMethod<bool>(
        'openNotificationAccessSettings',
      );
      return result ?? false;
    } on MissingPluginException {
      return false;
    } on PlatformException {
      return false;
    }
  }

  /// Opens Android's App Info screen so sideloaded APK users on Android 13-15
  /// can tap ⋮ -> "Allow restricted settings".
  static Future<bool> openAppDetailsSettings() async {
    if (kIsWeb || !Platform.isAndroid) return false;
    try {
      final result = await _channel.invokeMethod<bool>(
        'openAppDetailsSettings',
      );
      return result ?? false;
    } on MissingPluginException {
      return false;
    } on PlatformException {
      return false;
    }
  }

  /// Non-destructive dry-run parser test: parses arbitrary notification text
  /// without writing to SQLite or touching balance.
  static Future<ParsedNotifPreview> testParseNotification(
    String body, {
    String title = 'Notifikasi Pembayaran',
    String packageName = 'com.gojek.gopay',
  }) async {
    if (kIsWeb || !Platform.isAndroid) {
      return const ParsedNotifPreview(
        matched: false,
        reason: 'Hanya tersedia di perangkat Android.',
      );
    }
    try {
      final raw = await _channel.invokeMapMethod<String, dynamic>(
        'testParseNotification',
        {
          'packageName': packageName,
          'title': title,
          'body': body,
        },
      );
      if (raw == null) {
        return const ParsedNotifPreview(
          matched: false,
          reason: 'Tidak terdeteksi sebagai transaksi pengeluaran.',
        );
      }
      return ParsedNotifPreview(
        matched: raw['matched'] == true,
        amount: ((raw['amount'] as num?) ?? 0).toDouble(),
        title: (raw['title'] as String?) ?? '',
        sourceName: (raw['sourceName'] as String?) ?? '',
        reason: (raw['reason'] as String?) ?? '',
      );
    } on MissingPluginException {
      return const ParsedNotifPreview(
        matched: false,
        reason: 'Plugin parser belum aktif.',
      );
    } on PlatformException {
      return const ParsedNotifPreview(
        matched: false,
        reason: 'Gagal memproses teks uji.',
      );
    }
  }

  static Future<String?> consumeInitialOpenPeriod() async {
    if (kIsWeb || !Platform.isAndroid) return null;
    try {
      return await _channel.invokeMethod<String>('consumeInitialOpenPeriod');
    } on MissingPluginException {
      return null;
    } on PlatformException {
      return null;
    }
  }

  /// Opens Android's Storage Access Framework save dialog (100% offline, zero
  /// storage permissions) and writes UTF-8 CSV content to the chosen document.
  static Future<bool> exportCsvFile({
    required String fileName,
    required String csvContent,
  }) async {
    if (kIsWeb || !Platform.isAndroid) return false;
    try {
      final saved = await _channel.invokeMethod<bool>(
        'exportCsvFile',
        {'fileName': fileName, 'content': csvContent},
      );
      return saved ?? false;
    } on MissingPluginException {
      return false;
    } on PlatformException {
      return false;
    }
  }

  static void setOpenPeriodHandler(void Function(String periodKey)? handler) {
    _openPeriodHandler = handler;
    _bindChannelHandler();
  }

  static void setAutoCaptureUpdatedHandler(VoidCallback? handler) {
    _autoCaptureUpdatedHandler = handler;
    _bindChannelHandler();
  }
}
