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
///
/// Синхронизация (lingotune-027, после жалобы «видео рывками»):
/// - старт — сразу с кадра главного плеера, а не с нуля;
/// - мелкое расхождение — «мягкая догонялка» скоростью: отстал — чуть
///   быстрее, убежал — чуть медленнее (звук заглушен, никто не слышит),
///   расхождение плавно сводится к нулю без перезапуска декодера;
/// - жёсткий seekTo — только при крупном расхождении (перемотка, рестарт
///   цикла), где догонялкой не обойтись. Раньше seek бился при
///   расхождении >400 мс каждые 500 мс — на слабых декодерах каждый seek
///   замирал кадр на доли секунды, и видео «шло рывками» при живом звуке.
class VideoShadowService {
  VideoShadowService(this._audio);

  final AudioService _audio;

  /// Период сверки с главным плеером.
  static const Duration syncPeriod = Duration(milliseconds: 500);

  /// Порог грубого расхождения: больше — жёсткий seek (перемотка,
  /// рестарт цикла). Меньше — мягкая догонялка скоростью.
  static const Duration hardSeekTolerance = Duration(milliseconds: 1200);

  /// Зона нечувствительности мягкой догонялки: мельче — скорость не трогаем.
  static const Duration slewDeadband = Duration(milliseconds: 25);

  /// Время, за которое мягкая догонялка сводит расхождение к нулю
  /// (поправка скорости = расхождение / это время).
  static const Duration slewConvergeTime = Duration(seconds: 2);

  /// Потолок поправки скорости мягкой догонялки (доли от базовой).
  static const double maxSlew = 0.10;

  /// Порог, ниже которого смену скорости не применяем (не дёргаем плеер).
  static const double _speedApplyThreshold = 0.003;

  VideoPlayerController? _controller;
  String? _path;
  String? _loadingPath;
  Timer? _syncTimer;
  StreamSubscription<double>? _speedSub;
  bool _syncBusy = false;
  double _appliedSpeed = 1.0;
  Duration _lastDrift = Duration.zero;

  /// Статус для UI (ValueListenableBuilder).
  final ValueNotifier<VideoShadowStatus> status =
      ValueNotifier(VideoShadowStatus.idle);

  VideoPlayerController? get controller => _controller;
  String? get currentPath => _path;
  bool get isReady => status.value == VideoShadowStatus.ready;

  /// Нужен ли жёсткий seek при расхождении [drift] (главный − видео).
  static bool needsHardSeek(Duration drift) => drift.abs() > hardSeekTolerance;

  /// Скорость теневого плеера для мягкой догонялки: базовая скорость
  /// главного [baseSpeed] с поправкой на [drift] — видео отстаёт (drift > 0),
  /// ускоряемся; убежало — притормаживаем. Поправка ограничена [maxSlew],
  /// в пределах [slewDeadband] скорость не трогаем вовсе.
  static double playbackSpeedFor(double baseSpeed, Duration drift) {
    if (drift.abs() <= slewDeadband) return baseSpeed;
    var slew = drift.inMicroseconds / slewConvergeTime.inMicroseconds;
    if (slew > maxSlew) slew = maxSlew;
    if (slew < -maxSlew) slew = -maxSlew;
    return baseSpeed * (1 + slew);
  }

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
          : VideoPlayerController.file(File(path), videoPlayerOptions: options);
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
      // Стартуем сразу с кадра главного плеера (lingotune-027): раньше видео
      // стартовало с нуля и первый же sync-тик дёргал его seek'ом.
      final master = _audio.player;
      var start = master.position;
      final duration = controller.value.duration;
      if (duration > Duration.zero && start > duration) {
        start = duration - const Duration(milliseconds: 40);
      }
      await controller.seekTo(clampDuration(start));
      _lastDrift = Duration.zero;
      await controller
          .setPlaybackSpeed(playbackSpeedFor(master.speed, Duration.zero));
      _appliedSpeed = master.speed;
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
    _appliedSpeed = 1.0;
    _lastDrift = Duration.zero;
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
    _speedSub = _audio.player.speedStream.listen((speed) {
      // Смена скорости у главного — теневой подстраивает базу сразу, не
      // дожидаясь ближайшего тика (догонялка поверх — на тике).
      _applySpeed(playbackSpeedFor(speed, _lastDrift));
    });
  }

  void _stopSync() {
    _syncTimer?.cancel();
    _syncTimer = null;
    _speedSub?.cancel();
    _speedSub = null;
  }

  /// Меняет скорость теневого плеера, если новинка отличается от применённой
  /// больше порога — на месте пустые перемены не дёргают декодер.
  Future<void> _applySpeed(double speed) async {
    final controller = _controller;
    if (controller == null || !controller.value.isInitialized) return;
    if ((speed - _appliedSpeed).abs() <= _speedApplyThreshold) return;
    _appliedSpeed = speed;
    try {
      await controller.setPlaybackSpeed(speed);
    } catch (e) {
      debugPrint('✗ VideoShadowService: setPlaybackSpeed failed: $e');
    }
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
      final drift = target - value.position;
      _lastDrift = drift;
      if (needsHardSeek(drift) || (nearEnd && value.isPlaying)) {
        final clamped =
            value.duration > Duration.zero && target > value.duration
                ? value.duration - const Duration(milliseconds: 40)
                : target;
        await controller.seekTo(clampDuration(clamped));
        value = controller.value;
        _lastDrift = target - value.position;
      }
      if (!value.isPlaying) await controller.play();
      // Мелкое расхождение сглаживаем скоростью, не seek'ом (lingotune-027).
      await _applySpeed(playbackSpeedFor(master.speed, _lastDrift));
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
