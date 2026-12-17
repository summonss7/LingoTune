import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:video_player/video_player.dart';

import 'audio_service.dart';

/// Жизненный цикл теневого видео-плеера: idle → loading → ready | error.
enum VideoShadowStatus { idle, loading, ready, error }

/// «Теневой» видео-плеер режима «просмотр видео» (lingotune-025).
///
/// Звук остаётся у главного плеера — [AudioService] остаётся единственным
/// источником истины (позиция, циклы, study-паузы, звонки, A–B работают как
/// раньше), а этот второй экземпляр играет тот же файл БЕЗ ЗВУКА и картинкой
/// подстраивается под главного: play/pause/seek/скорость/доехал-до-конца.
/// Синхронизация — периодическим тиком [_syncPeriod]: расхождение позиции
/// больше [VideoShadowService.syncTolerance] корректируется seek'ом.
class VideoShadowService {
  VideoShadowService(this._audio);

  final AudioService _audio;

  /// Период сверки с главным плеером.
  static const Duration syncPeriod = Duration(milliseconds: 500);

  /// Допустимое расхождение позиций (сек) до корректирующего seek'а.
  static const Duration syncTolerance = Duration(milliseconds: 400);

  VideoPlayerController? _controller;
  String? _path;
  String? _loadingPath;
  Timer? _syncTimer;
  StreamSubscription<double>? _speedSub;
  bool _syncBusy = false;

  /// Статус для UI (ValueListenableBuilder).
  final ValueNotifier<VideoShadowStatus> status =
      ValueNotifier(VideoShadowStatus.idle);

  VideoPlayerController? get controller => _controller;
  String? get currentPath => _path;
  bool get isReady => status.value == VideoShadowStatus.ready;

  /// Подключает теневой плеер к файлу [path]. Повторный вызов с тем же
  /// путём — no-op; смена пути во время загрузки перезапускает её
  /// (устаревший результат отбрасывается по токену).
  Future<void> switchTo(String path) async {
    if (_path == path || _loadingPath == path) return;
    final token = path;
    _loadingPath = path;
    status.value = VideoShadowStatus.loading;
    _stopSync();
    final old = _controller;
    _controller = null;
    _path = null;
    try {
      // Освобождаем прежний экземпляр до создания нового — два декодера
      // одновременно нам не нужны.
      await old?.dispose();
      // content:// (SAF) идёт через network-тип: DefaultDataSource media3
      // сам разруливает content://; обычный путь — через файловый источник.
      // Ровно как AudioService.loadSong выбирает setUrl/setFilePath.
      //
      // mixWithOthers — критично (lingotune-026): без него теневой ExoPlayer
      // играет с handleAudioFocus=true и по sync-тику ОТБИРАЕТ audio focus у
      // главного плеера — just_audio честно ставит паузу через ~0.5 с после
      // play, видео-урок слушался «по одной секунде».
      final options = VideoPlayerOptions(mixWithOthers: true);
      final controller = path.startsWith('content://')
          ? VideoPlayerController.networkUrl(Uri.parse(path),
              videoPlayerOptions: options)
          : VideoPlayerController.file(File(path),
              videoPlayerOptions: options);
      await controller.initialize();
      if (_loadingPath != token) {
        // Песня уже сменилась, пока грузились — результат не нужен.
        await controller.dispose();
        return;
      }
      _controller = controller;
      _path = path;
      _loadingPath = null;
      await controller.setLooping(false);
      await controller.setVolume(0.0);
      await controller.setPlaybackSpeed(_audio.player.speed);
      status.value = VideoShadowStatus.ready;
      _startSync();
    } catch (e) {
      debugPrint('✗ VideoShadowService: init "$path" failed: $e');
      if (_loadingPath == token) {
        _loadingPath = null;
        status.value = VideoShadowStatus.error;
      }
    }
  }

  /// Останавливает теневой плеер (ушли из видео-режима), сохраняя сервис
  /// живым для следующего захода. Глушим декодер, а не просто pause —
  /// без зрителя он лишь зря жёг бы батарею.
  Future<void> stop() async {
    _loadingPath = null;
    _stopSync();
    final controller = _controller;
    _controller = null;
    _path = null;
    status.value = VideoShadowStatus.idle;
    try {
      await controller?.dispose();
    } catch (e) {
      debugPrint('✗ VideoShadowService: dispose failed: $e');
    }
  }

  /// Полное освобождение (владелец — экран плеера — уничтожен). Синхронный:
  /// вся реальная работа внутри [stop] (dispose видео-контроллера);
  /// status намеренно НЕ dispose'ится — ValueListenableBuilder'ы потомков
  /// демонтируются в том же проходе, и порядок разобранности не гарантирован.
  void dispose() {
    unawaited(stop());
  }

  void _startSync() {
    _stopSync();
    _syncTimer = Timer.periodic(syncPeriod, (_) => _syncTick());
    _speedSub = _audio.player.speedStream.listen((speed) async {
      final controller = _controller;
      if (controller != null &&
          controller.value.isInitialized &&
          (controller.value.playbackSpeed - speed).abs() > 0.01) {
        try {
          await controller.setPlaybackSpeed(speed);
        } catch (e) {
          debugPrint('✗ VideoShadowService: setPlaybackSpeed failed: $e');
        }
      }
    });
  }

  void _stopSync() {
    _syncTimer?.cancel();
    _syncTimer = null;
    _speedSub?.cancel();
    _speedSub = null;
  }

  /// Один шаг синхронизации: видео догоняет главного плеера.
  Future<void> _syncTick() async {
    if (_syncBusy) return;
    final controller = _controller;
    if (controller == null || !controller.value.isInitialized) return;
    _syncBusy = true;
    try {
      final master = _audio.player;
      final masterPlaying = master.playing;
      var value = controller.value;

      // Главный на паузе (пользователь / study / звонок) — видео тоже.
      if (!masterPlaying) {
        if (value.isPlaying) await controller.pause();
        return;
      }

      final target = master.position;
      // Видео у своего конца, а главный играет дальше (цикл/A–B у
      // главного) — прыгаем к позиции главного.
      final nearEnd = value.duration > Duration.zero &&
          value.position >= value.duration - const Duration(milliseconds: 200);
      final diff = (target - value.position).abs();
      if (diff > syncTolerance || (nearEnd && value.isPlaying)) {
        final clamped =
            value.duration > Duration.zero && target > value.duration
                ? value.duration - const Duration(milliseconds: 40)
                : target;
        await controller.seekTo(clampDuration(clamped));
        value = controller.value;
      }
      if (!value.isPlaying) await controller.play();
    } catch (e) {
      debugPrint('✗ VideoShadowService: sync failed: $e');
    } finally {
      _syncBusy = false;
    }
  }
}

/// Duration.clamp для всех версий SDK (без математических сюрпризов).
Duration clampDuration(Duration value) {
  if (value < Duration.zero) return Duration.zero;
  return value;
}
