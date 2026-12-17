import 'dart:async';

import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../app_info.dart';
import '../l10n/app_localizations.dart';
import 'apk_installer.dart';
import 'update_service.dart';

/// Оркестрация проверки обновлений: авто-чек при старте (не чаще раза в час,
/// при сбое источника — повтор при следующем запуске), ручная проверка из
/// настроек, диалог «доступна новая версия», скачивание
/// с прогрессом и запуск установки APK.
///
/// Источник по умолчанию — центр обновлений Aila (манифест v2), GitHub
/// Releases — автоматический резерв (lingotune-006). Ручная проверка честно
/// различает три исхода: обновление (диалог), «✓ У вас последняя версия»
/// (зелёный SnackBar) и «не удалось проверить» (красный SnackBar — все
/// источники молчат).
///
/// Все диалоги — через rootNavigator, чтобы всплывать поверх любого экрана
/// (включая плеер). Семантические цвета SnackBar (зелёный/красный) — как во
/// всём приложении.
class UpdateFlow {
  static bool _dialogOpen = false;

  /// Автоматическая проверка при старте приложения (не чаще раза в час).
  /// Тихая: нет обновления или источник недоступен — ничего не показываем.
  static Future<void> maybeAutoCheck(BuildContext context) async {
    if (!await UpdateService.autoCheckDue()) return;

    final service = UpdateService();
    UpdateCheckResult result;
    try {
      result = await service.checkForUpdate();
    } catch (e) {
      // Источник не ответил — проверку НЕ «сжигаем» (v5.12.1, lingotune-008):
      // раньше метка ставилась до чека, и временный сбой сервера молчал
      // следующие сутки. Теперь повторим при следующем запуске.
      debugPrint('ℹ UpdateFlow: auto check failed: $e');
      return;
    }
    // «Сжигаем» проверку только когда источник ОТВЕТИЛ (обновление есть /
    // версия актуальна) — иначе временный сбой сервера молчал бы до
    // следующего окна (v5.12.1, lingotune-008).
    if (result.status != UpdateCheckStatus.sourceUnavailable) {
      await UpdateService.markAutoCheckDone();
    }
    if (!context.mounted) return;
    if (result.status == UpdateCheckStatus.updateAvailable &&
        result.update != null) {
      _showUpdateDialog(context, result.update!, service);
    }
  }

  /// Ручная проверка из настроек — всегда с видимым результатом.
  static Future<void> manualCheck(BuildContext context) async {
    final l10n = AppLocalizations.of(context)!;
    final messenger = ScaffoldMessenger.of(context);
    messenger.showSnackBar(
      SnackBar(
          content: Text(l10n.updateChecking),
          duration: const Duration(seconds: 30)),
    );

    final service = UpdateService();
    String? error;
    var result =
        const UpdateCheckResult(UpdateCheckStatus.sourceUnavailable);
    try {
      result = await service.checkForUpdate();
    } catch (e) {
      error = e.toString();
      debugPrint('✗ UpdateFlow: manual check failed: $e');
    }
    messenger.hideCurrentSnackBar();

    if (!context.mounted) return;
    if (error == null &&
        result.status == UpdateCheckStatus.updateAvailable &&
        result.update != null) {
      _showUpdateDialog(context, result.update!, service);
      return;
    }
    // upToDate — явная зелёная строка (просил Артём); sourceUnavailable и
    // исключение — честное «не удалось проверить», а не молчаливое «нет».
    final failed = error != null ||
        result.status == UpdateCheckStatus.sourceUnavailable;
    messenger.showSnackBar(
      SnackBar(
        content:
            Text(failed ? l10n.updateCheckFailed : l10n.noUpdatesAvailable),
        backgroundColor: failed ? Colors.red : Colors.green,
      ),
    );
  }

  static void _showUpdateDialog(
      BuildContext context, AppUpdate update, UpdateService service) {
    if (_dialogOpen) return;
    _dialogOpen = true;
    final l10n = AppLocalizations.of(context)!;
    final sizeMb = update.sizeBytes != null && update.sizeBytes! > 0
        ? ' (${(update.sizeBytes! / 1024 / 1024).toStringAsFixed(1)} MB)'
        : '';

    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Row(
          children: [
            const Icon(Icons.system_update, size: 28),
            const SizedBox(width: 12),
            Expanded(child: Text(l10n.updateAvailableTitle)),
          ],
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(l10n.updateCurrentVersion(AppInfo.version)),
              const SizedBox(height: 4),
              Text(
                '${l10n.updateNewVersion(update.version)}$sizeMb',
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              if (update.notes.trim().isNotEmpty) ...[
                const Divider(height: 24),
                Text(l10n.whatsNew,
                    style: const TextStyle(fontWeight: FontWeight.bold)),
                const SizedBox(height: 4),
                Text(
                  update.notes.trim(),
                  style: Theme.of(dialogContext).textTheme.bodySmall,
                ),
              ],
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: Text(l10n.later),
          ),
          if (update.releasePageUrl != null &&
              update.releasePageUrl!.isNotEmpty)
            TextButton(
              onPressed: () =>
                  _openInBrowser(update.releasePageUrl!, dialogContext),
              child: Text(l10n.openReleasePage),
            ),
          if (update.downloadUrl != null && update.downloadUrl!.isNotEmpty)
            TextButton(
              onPressed: () {
                Navigator.of(dialogContext).pop();
                _startDownload(context, update, service);
              },
              child: Text(
                l10n.download,
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
            ),
        ],
      ),
    ).whenComplete(() => _dialogOpen = false);
  }

  static Future<void> _startDownload(
      BuildContext context, AppUpdate update, UpdateService service) async {
    final messenger = ScaffoldMessenger.of(context);
    final onDone = (String? path) {
      if (path == null) {
        final l10n = AppLocalizations.of(context)!;
        messenger.showSnackBar(
          SnackBar(
            content: Text(l10n.updateDownloadFailed),
            backgroundColor: Colors.red,
          ),
        );
        return;
      }
      if (!context.mounted) return;
      _installAutomatically(context, path);
    };

    unawaited(
      showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (_) => _UpdateProgressDialog(
          update: update,
          service: service,
          onDone: onDone,
        ),
      ),
    );
  }

  /// Автоматическая установка скачанного обновления (lingotune-026): без
  /// промежуточного вопроса «установить?» — APK уже скачан, приложение
  /// перезагрузится само. Разрешение «установка из этого источника»
  /// проверяется на входе; если его нет — диалог превращается в
  /// подсказку «выдай один раз в настройках» и сам продолжает после
  /// возврата в приложение (как в LeCards, CARDS/020).
  static void _installAutomatically(BuildContext context, String path) {
    if (!ApkInstaller.isSupported) {
      // Не Android — установщика нет; честная плашка вместо молчания.
      final l10n = AppLocalizations.of(context)!;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(l10n.updateInstallFailed),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }
    unawaited(
      showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (_) => _InstallApkDialog(apkPath: path),
      ),
    );
  }

  static Future<void> _openInBrowser(String url, BuildContext context) async {
    final l10n = AppLocalizations.of(context)!;
    try {
      final ok = await launchUrl(Uri.parse(url),
          mode: LaunchMode.externalApplication);
      if (!ok) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(l10n.updateCheckFailed)),
        );
      }
    } catch (e) {
      debugPrint('✗ UpdateFlow: launchUrl error: $e');
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(l10n.updateCheckFailed)),
        );
      }
    }
  }
}

/// Диалог скачивания: сам запускает загрузку, сам себя закрывает по её
/// завершению (единственный путь закрытия — нет гонок «кто первый pop»),
/// отмена лишь прерывает загрузку и дожидается возврата.
class _UpdateProgressDialog extends StatefulWidget {
  const _UpdateProgressDialog({
    required this.update,
    required this.service,
    required this.onDone,
  });

  final AppUpdate update;
  final UpdateService service;
  final void Function(String? path) onDone;

  @override
  State<_UpdateProgressDialog> createState() => _UpdateProgressDialogState();
}

class _UpdateProgressDialogState extends State<_UpdateProgressDialog> {
  final ValueNotifier<(int, int)> _progress = ValueNotifier((0, 0));
  bool _cancelling = false;

  @override
  void initState() {
    super.initState();
    _download();
  }

  Future<void> _download() async {
    final path = await widget.service.downloadUpdate(
      widget.update,
      onProgress: (received, total) {
        final knownTotal =
            total > 0 ? total : (widget.update.sizeBytes ?? 0);
        _progress.value = (received, knownTotal);
      },
    );
    if (!mounted) return;
    Navigator.of(context, rootNavigator: true).pop();
    widget.onDone(path);
  }

  @override
  void dispose() {
    widget.service.cancelDownload();
    _progress.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return PopScope(
      canPop: false,
      child: AlertDialog(
        title: Text(l10n.downloadingUpdate),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const CircularProgressIndicator(),
            const SizedBox(height: 16),
            ValueListenableBuilder<(int, int)>(
              valueListenable: _progress,
              builder: (context, value, _) {
                final (received, total) = value;
                final receivedMb = (received / 1024 / 1024).toStringAsFixed(1);
                if (total > 0) {
                  final percent = (received * 100 ~/ total).clamp(0, 100);
                  return Text(
                    '$percent% — $receivedMb / '
                    '${(total / 1024 / 1024).toStringAsFixed(1)} MB',
                    textAlign: TextAlign.center,
                  );
                }
                return Text('$receivedMb MB');
              },
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: _cancelling
                ? null
                : () {
                    // Не закрываем диалог здесь — прерываем загрузку; диалог
                    // закроет единственный путь: возврат downloadUpdate.
                    setState(() => _cancelling = true);
                    widget.service.cancelDownload();
                  },
            child: Text(l10n.cancel),
          ),
        ],
      ),
    );
  }
}

/// Диалог авто-установки скачанного APK (lingotune-026): проверяет
/// системное разрешение, ставит APK через PackageInstaller и следит за
/// результатом. При удачной замене пакета процесс убивает система (и
/// перезапускает нативный приёмник) — диалог просто не доживает.
///
/// Нет разрешения → подсказка + кнопка в системные настройки; после
/// возврата в приложение (didChangeAppLifecycleState resumed) проверка
/// повторяется сама и установка продолжается — как в LeCards (CARDS/020:
/// живое состояние разрешения, а не «мы когда-то просили»).
class _InstallApkDialog extends StatefulWidget {
  const _InstallApkDialog({required this.apkPath});

  final String apkPath;

  @override
  State<_InstallApkDialog> createState() => _InstallApkDialogState();
}

class _InstallApkDialogState extends State<_InstallApkDialog>
    with WidgetsBindingObserver {
  bool _needPermission = false;
  bool _installing = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    ApkInstaller.onInstallResult = _onNativeResult;
    _checkPermissionAndInstall();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    if (ApkInstaller.onInstallResult == _onNativeResult) {
      ApkInstaller.onInstallResult = null;
    }
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Вернулись из системных настроек с выданным разрешением — установка
    // продолжается сама, без повторного нажатия.
    if (state == AppLifecycleState.resumed && _needPermission && !_installing) {
      _checkPermissionAndInstall();
    }
  }

  Future<void> _checkPermissionAndInstall() async {
    final granted = await ApkInstaller.canRequestPackageInstalls();
    if (!mounted) return;
    if (granted) {
      await _startInstall();
    } else {
      setState(() => _needPermission = true);
    }
  }

  Future<void> _startInstall() async {
    setState(() {
      _needPermission = false;
      _installing = true;
    });
    final ok = await ApkInstaller.installApk(widget.apkPath);
    if (!mounted) return;
    if (!ok) {
      _fail(AppLocalizations.of(context)!.updateInstallFailed);
    }
    // ok == true: дальше решает система — или тихая замена и перезапуск,
    // или системный экран подтверждения; результат придёт в
    // _onNativeResult (или процесс перезапустится нативной стороной).
  }

  void _onNativeResult(ApkInstallResult result, String? message) {
    if (!mounted) return;
    if (result == ApkInstallResult.success) {
      Navigator.of(context, rootNavigator: true).pop();
      return;
    }
    _fail(message == null || message.trim().isEmpty
        ? AppLocalizations.of(context)!.updateInstallFailed
        : AppLocalizations.of(context)!
            .updateInstallFailedMsg(message.trim()));
  }

  void _fail(String text) {
    final messenger = ScaffoldMessenger.of(context);
    Navigator.of(context, rootNavigator: true).pop();
    messenger.showSnackBar(
      SnackBar(content: Text(text), backgroundColor: Colors.red),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return PopScope(
      canPop: false,
      child: AlertDialog(
        title: Row(
          children: [
            const Icon(Icons.system_update, size: 28),
            const SizedBox(width: 12),
            Expanded(child: Text(l10n.updateDownloaded)),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (_needPermission) ...[
              Text(l10n.updateNeedPermission),
            ] else ...[
              const CircularProgressIndicator(),
              const SizedBox(height: 16),
              Text(
                l10n.updateInstalling,
                textAlign: TextAlign.center,
              ),
            ],
          ],
        ),
        actions: [
          if (_needPermission) ...[
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: Text(l10n.later),
            ),
            TextButton(
              onPressed: () => ApkInstaller.openInstallPermissionSettings(),
              child: Text(
                l10n.updateOpenPermissionSettings,
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
