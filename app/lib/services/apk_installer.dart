import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Итог нативной установки APK. Строками, а не сырыми int-ами
/// PackageInstaller: значения там исторические и запутанные.
enum ApkInstallResult { success, failure }

/// Установка скачанного APK-обновления системным PackageInstaller'ом
/// (lingotune-026) через MethodChannel `lingotune/update_installer`.
///
/// Канон — LeCards UpdateManager (CARDS/020): ACTION_VIEW-путь open_filex
/// молча падал на ряде ROM (ColorOS/Realme UI) без системного разрешения
/// «установка из этого источника» — установка не начиналась, а подсказки
/// не было. PackageInstaller честно различает «нет разрешения» (можно
/// отправить в настройки и продолжить после возврата) и живой результат
/// установки — он прилетает широковещательным приёмником в [onInstallResult].
///
/// При успешной замене пакета система убивает процесс — тогда результат
/// некому доставить, и нативный приёмник сам перезапускает программу.
class ApkInstaller {
  ApkInstaller._();

  static const MethodChannel _channel =
      MethodChannel('lingotune/update_installer');

  /// Живой результат установки от нативного приёмника. Вызывается, пока
  /// Dart-движок жив: `success` прилетает только при отложенном применении,
  /// обычный сценарий — процесс перезапускается нативной стороной.
  static void Function(ApkInstallResult result, String? message)?
      onInstallResult;

  static bool _handlerBound = false;

  static void _ensureHandler() {
    if (_handlerBound) return;
    _handlerBound = true;
    _channel.setMethodCallHandler((call) async {
      if (call.method == 'onInstallResult') {
        final args = call.arguments;
        if (args is Map) {
          final result = args['status'] == 'success'
              ? ApkInstallResult.success
              : ApkInstallResult.failure;
          onInstallResult?.call(result, args['message'] as String?);
        }
      }
      return null;
    });
  }

  /// Доступен ли нативный установщик на этой платформе (только Android).
  static bool get isSupported => Platform.isAndroid;

  /// Выдано ли системное разрешение «устанавливать пакеты» (Android 8+;
  /// до 8 понятия не существовало — там всегда `true`). На платформе без
  /// установщика канал молчит → честный `false`.
  static Future<bool> canRequestPackageInstalls() async {
    _ensureHandler();
    try {
      return await _channel.invokeMethod<bool>('canRequestPackageInstalls') ??
          false;
    } catch (e) {
      debugPrint('✗ ApkInstaller: canRequestPackageInstalls failed: $e');
      return false;
    }
  }

  /// Открывает системный экран «Установка из этого источника» для
  /// LingoTune — одноразовое разрешение, дальше обновления идут сами.
  static Future<void> openInstallPermissionSettings() async {
    try {
      await _channel.invokeMethod('openInstallPermissionSettings');
    } catch (e) {
      debugPrint('✗ ApkInstaller: openInstallPermissionSettings failed: $e');
    }
  }

  /// Запускает установку APK системным PackageInstaller'ом. `false` —
  /// сессию открыть не удалось (файл пропал / исключение / не Android).
  static Future<bool> installApk(String path) async {
    _ensureHandler();
    try {
      return await _channel.invokeMethod<bool>('installApk', path) ?? false;
    } catch (e) {
      debugPrint('✗ ApkInstaller: installApk failed: $e');
      return false;
    }
  }
}
