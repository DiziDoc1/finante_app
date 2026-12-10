import 'dart:io';

import 'package:flutter/services.dart';

/// O notificare capturată de serviciul nativ Android.
class CapturedNotification {
  final String packageName;
  final String title;
  final String text;
  final DateTime postedAt;
  const CapturedNotification(this.packageName, this.title, this.text, this.postedAt);
}

/// Legătura cu `BankNotificationListener` (Kotlin).
///
/// Serviciul nativ rulează chiar și când aplicația e închisă și pune
/// notificările de la aplicațiile urmărite într-o coadă (fișier). Dart
/// golește coada la pornire, la revenirea în aplicație și periodic.
class NotificationBridge {
  static const _channel = MethodChannel('md.finante/notifications');

  static bool get supported => Platform.isAndroid;

  static Future<bool> isPermissionGranted() async {
    if (!supported) return false;
    return await _channel.invokeMethod<bool>('isPermissionGranted') ?? false;
  }

  static Future<void> openPermissionSettings() async {
    if (!supported) return;
    await _channel.invokeMethod('openPermissionSettings');
  }

  /// Pachetele urmărite (potrivire după prefix). [captureAllUntil] =
  /// diagnostic: până la acest moment se salvează notificările de la orice
  /// aplicație (ca să afli numele pachetului băncii). Serviciul nativ verifică
  /// singur termenul, deci modul se oprește chiar dacă aplicația nu mai e
  /// deschisă.
  static Future<void> configure(List<String> packages, {DateTime? captureAllUntil}) async {
    if (!supported) return;
    await _channel.invokeMethod('configure', {
      'packages': packages,
      'captureAllUntil': captureAllUntil?.millisecondsSinceEpoch ?? 0,
    });
  }

  static Future<List<CapturedNotification>> drain() async {
    if (!supported) return const [];
    final list = await _channel.invokeListMethod<Map>('drainPending') ?? const [];
    return [
      for (final m in list)
        CapturedNotification(
          m['package'] as String? ?? '',
          m['title'] as String? ?? '',
          m['text'] as String? ?? '',
          DateTime.fromMillisecondsSinceEpoch((m['postedAt'] as num?)?.toInt() ?? 0),
        )
    ];
  }
}
