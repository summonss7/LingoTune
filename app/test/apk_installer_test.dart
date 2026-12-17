import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lingotune/services/apk_installer.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const channel = MethodChannel('lingotune/update_installer');
  late TestDefaultBinaryMessenger messenger;

  setUp(() {
    messenger = TestDefaultBinaryMessengerBinding
        .instance.defaultBinaryMessenger;
    // Заглушка исходящих вызовов натива — по умолчанию «нет разрешения».
    messenger.setMockMethodCallHandler(channel, (call) async {
      switch (call.method) {
        case 'canRequestPackageInstalls':
          return false;
        case 'installApk':
          return true;
        case 'openInstallPermissionSettings':
          return true;
      }
      return null;
    });
    ApkInstaller.onInstallResult = null;
  });

  tearDown(() {
    messenger.setMockMethodCallHandler(channel, null);
    ApkInstaller.onInstallResult = null;
  });

  group('исходящие вызовы натива (lingotune-026)', () {
    test('canRequestPackageInstalls отражает ответ натива', () async {
      messenger.setMockMethodCallHandler(channel, (call) async => true);
      expect(await ApkInstaller.canRequestPackageInstalls(), isTrue);

      messenger.setMockMethodCallHandler(channel, (call) async => false);
      expect(await ApkInstaller.canRequestPackageInstalls(), isFalse);
    });

    test('installApk передаёт путь и возвращает результат сессии', () async {
      String? receivedPath;
      messenger.setMockMethodCallHandler(channel, (call) async {
        if (call.method == 'installApk') {
          receivedPath = call.arguments as String?;
          return true;
        }
        return null;
      });

      final ok = await ApkInstaller.installApk('/data/updates/x.apk');

      expect(ok, isTrue);
      expect(receivedPath, '/data/updates/x.apk');
    });

    test('installApk честно возвращает false при ошибке натива', () async {
      messenger.setMockMethodCallHandler(channel, (call) async {
        if (call.method == 'installApk') return false;
        return null;
      });

      expect(await ApkInstaller.installApk('gone.apk'), isFalse);
    });

    test('нативное исключение не роняет вызов', () async {
      messenger.setMockMethodCallHandler(channel, (call) async {
        if (call.method == 'canRequestPackageInstalls') {
          throw PlatformException(code: 'BOOM');
        }
        return null;
      });

      expect(await ApkInstaller.canRequestPackageInstalls(), isFalse);
    });
  });

  group('результат установки от нативного приёмника', () {
    Future<void> sendNativeResult(Map<Object?, Object?> args) async {
      final data = const StandardMethodCodec()
          .encodeMethodCall(MethodCall('onInstallResult', args));
      await messenger.handlePlatformMessage(
        'lingotune/update_installer',
        data,
        (ByteData? data) {},
      );
    }

    test('failure доходит до подписчика с сообщением', () async {
      // Хендлер регистрируется лениво — дёрнем любой вызов первым.
      await ApkInstaller.canRequestPackageInstalls();

      ApkInstallResult? gotResult;
      String? gotMessage;
      ApkInstaller.onInstallResult = (result, message) {
        gotResult = result;
        gotMessage = message;
      };

      await sendNativeResult(
          {'status': 'failure', 'message': 'INSTALL_FAILED_ABORTED'});

      expect(gotResult, ApkInstallResult.failure);
      expect(gotMessage, 'INSTALL_FAILED_ABORTED');
    });

    test('success доходит до подписчика', () async {
      await ApkInstaller.canRequestPackageInstalls();

      ApkInstallResult? gotResult;
      String? gotMessage;
      ApkInstaller.onInstallResult = (result, message) {
        gotResult = result;
        gotMessage = message;
      };

      await sendNativeResult({'status': 'success'});

      expect(gotResult, ApkInstallResult.success);
      expect(gotMessage, isNull);
    });
  });
}
