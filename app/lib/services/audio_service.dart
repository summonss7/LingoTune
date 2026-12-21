import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:just_audio/just_audio.dart' hide LoopMode;
import 'package:audio_service/audio_service.dart' as audio_pkg;
import 'package:audio_session/audio_session.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'ab_repeat_controller.dart';
import 'background_audio_handler.dart';
import 'play_repeat_counter.dart';
import '../models/song.dart';
import '../models/loop_mode.dart';

class AudioService extends ChangeNotifier {
  final AudioPlayer _player = AudioPlayer();
  bool _isPlaying = false;
  bool _isInitialized = false;
  Duration _duration = Duration.zero;
  Duration _position = Duration.zero;
  LoopMode _loopMode = LoopMode.off;
  bool _isShuffleEnabled = false;
  double _playbackSpeed = 1.0;
  // Глобальная скорость (значение «по умолчанию» для всех песен). Хранится
  // отдельно от [_playbackSpeed], чтобы per-song переопределение не затирало
  // глобальную настройку: при смене песни без override мы возвращаем именно её.
  double _globalPlaybackSpeed = 1.0;
  // Per-song переопределение скорости. Когда [_perSongOverride] == true,
  // [setPlaybackRate] пишет в `song_{id}_playbackSpeed`, не трогая глобальный
  // ключ; [_playbackSpeed] при этом отражает per-song значение.
  bool _perSongOverride = false;
  String? _perSongSongId;
  List<int>? _shuffledIndices;
  Function()? onSongComplete;
  BackgroundAudioHandler? _backgroundHandler;
  List<Song>? _currentPlaylist;
  Song? _currentSong;
  final ValueNotifier<String?> currentSongIdNotifier = ValueNotifier(null);

  /// Повтор отрезка A–B (v5.12.0): точки ставит экран (кнопка на панели
  /// плеера), цикл (позиция дошла до B → seek к A) исполняет [_enforceAbRepeat]
  /// по отдельному частому потоку позиций — работает и в фоне, и без handler'а.
  final AbRepeatController _abRepeat = AbRepeatController();
  StreamSubscription? _abPositionSubscription;

  /// Время последнего ЯВНОГО seek'а (слайдер / replay-10 / forward-10).
  /// Пока окно [_abSeekGuardWindow] не истекло, цикл A–B не срабатывает —
  /// иначе он боролся бы с перетаскиванием ползунка за точку B.
  DateTime? _lastExplicitSeekAt;
  static const _abSeekGuardWindow = Duration(milliseconds: 400);

  AbRepeatController get abRepeat => _abRepeat;

  /// Режим «N прослушиваний подряд» (lingotune-032, кнопка «×N» после A–B):
  /// сколько раз трек уже прозвучал и пора ли запустить его заново — решает
  /// счётчик; сервис лишь исполняет решение (рестарт хендлера, как в
  /// LoopMode.one) и оповещает экран ([isTrackRepeatPending]).
  final PlayRepeatCounter _playRepeat = PlayRepeatCounter();

  StreamSubscription? _playbackEventSubscription;
  StreamSubscription? _positionSubscription;
  StreamSubscription? _durationSubscription;
  StreamSubscription? _playerStateSubscription;

  AudioPlayer get player => _player;
  BackgroundAudioHandler? get backgroundHandler => _backgroundHandler;
  bool get isPlaying => _isPlaying;
  bool get isInitialized => _isInitialized;
  bool get hasActiveSong => _currentSong != null && _isInitialized;
  Duration get duration => _duration;
  Duration get position => _position;
  LoopMode get loopMode => _loopMode;
  bool get isShuffleEnabled => _isShuffleEnabled;
  double get playbackSpeed => _playbackSpeed;
  /// Глобальная скорость (дефолт для песен без per-song override).
  double get globalPlaybackSpeed => _globalPlaybackSpeed;
  /// Активно ли per-song переопределение для текущей песни.
  bool get perSongOverride => _perSongOverride;
  List<Song>? get currentPlaylist => _currentPlaylist;
  Song? get currentSong => _currentSong;
  List<int>? get shuffledPlaylist => _shuffledIndices;

  /// Число прослушиваний трека подряд (1–5).
  int get playRepeatCount => _playRepeat.count;

  /// Сам счётчик (варианты меню кнопки «×N» — [PlayRepeatCounter.options]).
  PlayRepeatCounter get playRepeat => _playRepeat;

  /// Последнее завершение трека ушло в повтор по счётчику прослушиваний:
  /// экран и его watchdog в этом случае перезапускают ТЕКУЩИЙ трек вместо
  /// перехода к следующему.
  bool get isTrackRepeatPending => _playRepeat.pending;

  AudioService() {
    _loadPlaybackSettings();
    _initPlayer();
  }

  Future<void> _loadPlaybackSettings() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final loopIndex = prefs.getInt('loopMode') ?? 0;
      _loopMode = LoopMode.values[loopIndex.clamp(0, LoopMode.values.length - 1)];
      // favorites не персистится (transient-режим). На всякий случай
      // сбрасываем, если в prefs осталось устаревшее значение.
      if (_loopMode == LoopMode.favorites) {
        _loopMode = LoopMode.off;
      }
      _isShuffleEnabled = prefs.getBool('isShuffleEnabled') ?? false;
      _playRepeat.setCount(prefs.getInt('playRepeatCount') ?? 1);
      _globalPlaybackSpeed = prefs.getDouble('playbackSpeed') ?? 1.0;
      // На старте (песня ещё не установлена) активная скорость = глобальная.
      _playbackSpeed = _globalPlaybackSpeed;
      // Восстановленные loop/shuffle пушим в background handler, если он уже
      // подключён (setBackgroundHandler мог выполниться ДО завершения этого
      // асинхронного load — тогда handler остался бы на дефолте off и loop-one
      // не сработал бы до первого ручного тапа). Без этого push'а порядок
      // «конструктор AudioService → setBackgroundHandler» гоняется с чтением
      // prefs, и восстановленный режим не доходил до handler'а.
      if (_backgroundHandler != null) {
        _backgroundHandler!.setLoopMode(_loopMode);
        _backgroundHandler!.setShuffleEnabled(_isShuffleEnabled);
      }
      debugPrint('✓ AudioService: Loaded playback settings - loop: $_loopMode, shuffle: $_isShuffleEnabled, speed: $_globalPlaybackSpeed');
    } catch (e) {
      debugPrint('✗ Error loading playback settings: $e');
    }
  }

  Future<void> _savePlaybackSettings() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt('loopMode', _loopMode.index);
      await prefs.setBool('isShuffleEnabled', _isShuffleEnabled);
      await prefs.setInt('playRepeatCount', _playRepeat.count);
      // Сохраняем именно ГЛОБАЛЬНУЮ скорость, чтобы per-song override не
      // затирал дефолтное значение для остальных песен.
      await prefs.setDouble('playbackSpeed', _globalPlaybackSpeed);
    } catch (e) {
      debugPrint('✗ Error saving playback settings: $e');
    }
  }

  /// Применяет per-song настройки скорости для указанной песни. Читает флаг
  /// `song_{id}_override` и, если он включён, выставляет [_playbackSpeed] из
  /// `song_{id}_playbackSpeed`; иначе откатывается к [_globalPlaybackSpeed].
  /// Должен вызываться ДО [loadAudio] при смене/открытии песни — тогда
  /// `_player.setSpeed` в [loadAudio] подставит корректное значение.
  Future<void> applyPerSongSettings(String songId) async {
    try {
      _perSongSongId = songId;
      final prefs = await SharedPreferences.getInstance();
      _perSongOverride = prefs.getBool('song_${songId}_override') ?? false;
      if (_perSongOverride) {
        _playbackSpeed =
            prefs.getDouble('song_${songId}_playbackSpeed') ??
                _globalPlaybackSpeed;
      } else {
        _playbackSpeed = _globalPlaybackSpeed;
      }
      _player.setSpeed(_playbackSpeed);
      _backgroundHandler?.setPlaybackSpeed(_playbackSpeed);
      debugPrint(
          '✓ AudioService: applyPerSongSettings($songId) override=$_perSongOverride speed=$_playbackSpeed (global=$_globalPlaybackSpeed)');
      notifyListeners();
    } catch (e) {
      debugPrint('✗ AudioService applyPerSongSettings error: $e');
    }
  }

  /// Включает/выключает per-song переопределение для текущей песни. При
  /// включении текущая скорость наследуется как стартовая для песни (чтобы
  /// пользователь не начинал с нуля). Не меняет глобальную скорость.
  Future<void> setPerSongOverride(bool value) async {
    if (_perSongOverride == value) return;
    _perSongOverride = value;
    final id = _perSongSongId;
    if (id == null) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('song_${id}_override', value);
      if (value) {
        // Наследуем текущую скорость как стартовую per-song (если ещё не
        // задана — иначе сохраняем ранее выбранное per-song значение).
        final existing = prefs.getDouble('song_${id}_playbackSpeed');
        if (existing == null) {
          await prefs.setDouble('song_${id}_playbackSpeed', _playbackSpeed);
        } else {
          _playbackSpeed = existing;
          _player.setSpeed(_playbackSpeed);
          _backgroundHandler?.setPlaybackSpeed(_playbackSpeed);
        }
      } else {
        // Откат к глобальной.
        _playbackSpeed = _globalPlaybackSpeed;
        _player.setSpeed(_playbackSpeed);
        _backgroundHandler?.setPlaybackSpeed(_playbackSpeed);
      }
      debugPrint(
          '✓ AudioService: setPerSongOverride($value) speed=$_playbackSpeed');
      notifyListeners();
    } catch (e) {
      debugPrint('✗ AudioService setPerSongOverride error: $e');
    }
  }

  void _initPlayer() {
    _playbackEventSubscription = _player.playbackEventStream.listen((event) {
      _isPlaying = _player.playing;
      if (event.processingState == ProcessingState.completed) {
        // Счётчик прослушиваний (lingotune-032): решение — до уведомления
        // экрана, чтобы тот увидел свежий isTrackRepeatPending.
        resolveTrackCompletion();
        _onSongCompleted();
      } else {
        _playRepeat.notePlayback();
      }
      notifyListeners();
    }, onError: (Object e, StackTrace stackTrace) {
      debugPrint('A stream error occurred: $e');
    });

    _positionSubscription = _player.positionStream.listen((position) {
      _position = position;
      notifyListeners();
    });

    _durationSubscription = _player.durationStream.listen((duration) {
      _duration = duration ?? Duration.zero;
      notifyListeners();
    });

    _playerStateSubscription = _player.playerStateStream.listen((state) {
      _isPlaying = state.playing;
      notifyListeners();
    });

    // Отдельный ЧАСТЫЙ поток позиций для цикла A–B (maxPeriod 80 мс против
    // ~200 мс у стандартного positionStream): перелёт за точку B на каждом
    // круге остаётся незаметным для уха. Дешёво — сравнение двух Duration.
    _abPositionSubscription = _player
        .createPositionStream(
      steps: 600,
      minPeriod: const Duration(milliseconds: 20),
      maxPeriod: const Duration(milliseconds: 80),
    )
        .listen(_enforceAbRepeat);
  }

  /// Исполняет цикл A–B: когда позиция дошла до B — прыжок назад к A.
  /// Сырой `_player.seek` (не [seek]): собственный прыжок не должен
  /// обновлять [_lastExplicitSeekAt] и идти через handler — позиция в
  /// уведомлении синхронизируется его же positionStream-подпиской.
  void _enforceAbRepeat(Duration position) {
    if (!_abRepeat.isActive || !_player.playing) return;
    final lastSeek = _lastExplicitSeekAt;
    if (lastSeek != null &&
        DateTime.now().difference(lastSeek) < _abSeekGuardWindow) {
      return;
    }
    if (_abRepeat.shouldLoopBack(position)) {
      final start = _abRepeat.start!;
      debugPrint('🔁 AudioService: A-B repeat → seek back to '
          '${start.inMilliseconds}ms (pos ${position.inMilliseconds}ms)');
      _player.seek(start);
    }
  }

  /// Тап по кнопке A–B: точка A → точка B (цикл включён) → сброс.
  /// Берёт LIVE `_player.position` (wall-clock), а не кэш `_position`
  /// из positionStream — тот отстаёт на интервал потока (~80–200 мс),
  /// и точка ложилась бы раньше места, которое слышит пользователь.
  AbMarkResult tapAbRepeat() {
    final result = _abRepeat.tap(_player.position);
    notifyListeners();
    return result;
  }

  /// Сброс повтора отрезка (смена песни, старт study-режима).
  void clearAbRepeat() {
    if (!_abRepeat.isActive && _abRepeat.start == null) return;
    _abRepeat.clear();
    notifyListeners();
  }

  void _onSongCompleted() {
    // LoopMode.one БОЛЬШЕ не делает ранний return (v5.8.12): раньше экран не
    // получал событие завершения вообще → его completion watchdog никогда не
    // вооружался, и любой сбой рестарта (no-op trap just_audio: play() на
    // completed — тихий no-op; зависший seek после TTS-хендоффа) означал
    // вечную тишину — единственный режим без страховки. Теперь onSongComplete
    // вызывается ВСЕГДА: PlayerScreen в loop-one не делает _playNextSong, а
    // вооружает watchdog-страховку (сам рестарт — `_restartLoopOne` хендлера
    // либо study-путь `onStudyCompleted` → `_playSong`).
    onSongComplete?.call();
  }

  /// Число прослушиваний трека подряд, 1–5 (lingotune-032). Персистится как
  /// loop/shuffle — это режим прослушивания, а не разовое действие.
  void setPlayRepeatCount(int count) {
    if (count == _playRepeat.count) return;
    _playRepeat.setCount(count);
    _savePlaybackSettings();
    notifyListeners();
  }

  /// Естественное завершение трека (lingotune-032): учитывает его в счётчике
  /// прослушиваний и, если трек ещё не прозвучал нужное число раз, запускает
  /// его заново. Возвращает true, если завершение ушло в повтор. Идемпотентно
  /// в пределах одного завершения: вызывается и из стрима плеера, и из
  /// study-пути экрана (его детектор может сработать первым).
  bool resolveTrackCompletion() {
    if (!_playRepeat.resolve(loopOne: _loopMode == LoopMode.one)) {
      return false;
    }
    final handler = _backgroundHandler;
    if (handler != null) {
      // При активной study-сессии переходом владеет экран (onStudyCompleted →
      // _playSong: полная перезагрузка + чистый рестарт study) — сырой рестарт
      // здесь только мешал бы (как и в LoopMode.one, v5.8.12).
      if (handler.isStudySessionActive?.call() ?? false) {
        return true;
      }
      handler.restartForPlayCount();
    } else {
      unawaited(_restartLocalForPlayCount());
    }
    return true;
  }

  /// Рестарт без handler'а (локальный плеер): seek в начало + play.
  Future<void> _restartLocalForPlayCount() async {
    try {
      await _player.seek(Duration.zero);
      await _player.play();
    } catch (e) {
      debugPrint('✗ AudioService: play-count repeat error: $e');
    }
  }

  Future<void> loadAudio(String audioPath) async {
    try {
      debugPrint('=== AudioService: Loading audio: $audioPath ===');
      // Повтор отрезка привязан к конкретной песне — при загрузке новой
      // сбрасываем (точки A/B другой песни здесь бессмысленны).
      clearAbRepeat();
      
      if (_backgroundHandler != null) {
        await _backgroundHandler!.loadSong(audioPath);
        _backgroundHandler!.setPlaybackSpeed(_playbackSpeed);
        debugPrint('✓ AudioService: Loaded audio in BackgroundHandler');
      } else {
        debugPrint('⚠ AudioService: BackgroundHandler is null, loading in local player');
        if (audioPath.startsWith('content://')) {
          await _player.setUrl(audioPath);
        } else {
          await _player.setFilePath(audioPath);
        }
      }
      _isInitialized = true;
      _player.setSpeed(_playbackSpeed);
      notifyListeners();
    } catch (e) {
      debugPrint('✗ Error loading audio: $e');
      _isInitialized = false;
      notifyListeners();
    }
  }

  Future<void> play() async {
    try {
      if (_backgroundHandler != null) {
        await _backgroundHandler!.play();
        debugPrint('✓ AudioService: Play via BackgroundHandler');
      } else if (_isInitialized) {
        await _player.play();
        debugPrint('✓ AudioService: Play via local player');
      }
    } catch (e) {
      debugPrint('✗ Error in play(): $e');
    }
  }

  Future<void> pause() async {
    try {
      if (_backgroundHandler != null) {
        await _backgroundHandler!.pause();
        debugPrint('✓ AudioService: Pause via BackgroundHandler');
      } else if (_isInitialized) {
        await _player.pause();
        debugPrint('✓ AudioService: Pause via local player');
      }
    } catch (e) {
      debugPrint('✗ Error in pause(): $e');
    }
  }

  /// Пауза плеера ИЗ ВНУТРЕННЕЙ логики StudyModeService (TTS-фазы, kick,
  /// stop). В отличие от [pause] — НЕ пользовательское намерение: не дёргает
  /// handler.onUserPause (иначе служебная пауза рекурсивно превращалась бы в
  /// pauseSession) и не трогает user-pause-бухгалтерию handler'а (v5.8.6).
  Future<void> systemPause() async {
    try {
      if (_backgroundHandler != null) {
        await _backgroundHandler!.pauseFromStudy();
      } else if (_isInitialized) {
        await _player.pause();
      }
    } catch (e) {
      debugPrint('✗ Error in systemPause(): $e');
    }
  }

  /// play() ИЗ ВНУТРЕННЕЙ логики StudyModeService (kick-цикл после TTS).
  /// Без handler.onUserPlay — служебный запуск не должен трактоваться как
  /// «пользователь нажал play» (v5.8.6).
  Future<void> systemPlay() async {
    try {
      if (_backgroundHandler != null) {
        await _backgroundHandler!.playFromStudy();
      } else if (_isInitialized) {
        await _player.play();
      }
    } catch (e) {
      debugPrint('✗ Error in systemPlay(): $e');
    }
  }

  Future<void> stop() async {
    try {
      if (_backgroundHandler != null) {
        await _backgroundHandler!.stop();
        debugPrint('✓ AudioService: Stop via BackgroundHandler');
      } else if (_isInitialized) {
        await _player.stop();
      }
    } catch (e) {
      debugPrint('✗ Error in stop(): $e');
    }
  }

  Future<void> seek(Duration position) async {
    _lastExplicitSeekAt = DateTime.now();
    try {
      if (_backgroundHandler != null) {
        await _backgroundHandler!.seek(position);
        debugPrint('✓ AudioService: Seek via BackgroundHandler');
      } else if (_isInitialized) {
        await _player.seek(position);
      }
    } catch (e) {
      debugPrint('✗ Error in seek(): $e');
    }
  }

  Future<void> seekToPosition(double seconds) async {
    _lastExplicitSeekAt = DateTime.now();
    try {
      final position = Duration(milliseconds: (seconds * 1000).toInt());
      if (_backgroundHandler != null) {
        await _backgroundHandler!.seek(position);
        debugPrint('✓ AudioService: SeekToPosition via BackgroundHandler');
      } else if (_isInitialized) {
        await _player.seek(position);
      }
    } catch (e) {
      debugPrint('✗ Error in seekToPosition(): $e');
    }
  }

  /// Ensures playback is ACTUALLY advancing (position moving), not just
  /// reported as "playing". After a song switch — especially right after TTS
  /// speech, which deactivates the Android audio session — a plain `play()`
  /// can leave just_audio in a zombie state (`playing == true`, but the
  /// position never moves). This reactivates the session, calls `play()` and
  /// verifies the position moved within ~400ms; if it didn't, it retries and
  /// nudges the player with a seek to the current position (which forces
  /// just_audio to re-buffer and escape the zombie). No-op when playback is
  /// already healthy (returns on the first advancing check).
  Future<void> ensurePlaybackAdvancing({int maxAttempts = 5}) async {
    const stepTimeout = Duration(seconds: 1);
    for (int attempt = 1; attempt <= maxAttempts; attempt++) {
      try {
        final session = await AudioSession.instance;
        await session.setActive(true).timeout(stepTimeout);
      } catch (e) {
        debugPrint(
            '⚠ AudioService.ensurePlayback: session error (attempt $attempt): $e');
      }
      try {
        await play().timeout(stepTimeout);
      } catch (e) {
        debugPrint(
            '✗ AudioService.ensurePlayback: play error/timeout (attempt $attempt): $e');
      }
      final Duration before = _position;
      await Future.delayed(const Duration(milliseconds: 400));
      final Duration after = _position;
      if (after != before) {
        debugPrint(
            '✓ AudioService.ensurePlayback: advancing on attempt $attempt (${before.inMilliseconds}→${after.inMilliseconds}ms)');
        return;
      }
      // If the song ended naturally, there's nothing to kick — bail out.
      if (_player.processingState == ProcessingState.completed) {
        debugPrint(
            '⚠ AudioService.ensurePlayback: player reached completed, nothing to kick');
        return;
      }
      debugPrint(
            '⚠ AudioService.ensurePlayback: stuck at ${after.inMilliseconds}ms (attempt $attempt)');
      // Zombie-state escape: seek to the current position to force a re-buffer.
      if (attempt >= 2) {
        try {
          await seek(after).timeout(stepTimeout);
        } catch (e) {
          debugPrint(
              '⚠ AudioService.ensurePlayback: zombie-nudge seek error (attempt $attempt): $e');
        }
      }
    }
    debugPrint(
        '✗ AudioService.ensurePlayback: gave up after $maxAttempts attempts');
  }

  void setPlaybackRate(double rate) {
    _playbackSpeed = rate;
    _player.setSpeed(rate);
    _backgroundHandler?.setPlaybackSpeed(rate);
    if (_perSongOverride && _perSongSongId != null) {
      // Per-song: пишем только в ключ конкретной песни, глобальник не трогаем.
      _savePerSongPlaybackSpeed(_perSongSongId!, rate);
    } else {
      // Глобальная: обновляем и дефолт, и persist.
      _globalPlaybackSpeed = rate;
      _savePlaybackSettings();
    }
    notifyListeners();
  }

  Future<void> _savePerSongPlaybackSpeed(String songId, double rate) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setDouble('song_${songId}_playbackSpeed', rate);
    } catch (e) {
      debugPrint('✗ Error saving per-song playback speed: $e');
    }
  }

  void toggleLoop() {
    switch (_loopMode) {
      case LoopMode.off:
        _loopMode = LoopMode.all;
        break;
      case LoopMode.all:
        _loopMode = LoopMode.one;
        break;
      case LoopMode.one:
        _loopMode = LoopMode.allPlaylists;
        break;
      case LoopMode.allPlaylists:
        // Режим «избранное» убран из цикла переключения: избранные песни
        // доступны через отдельную закладку (откроешь плейлист избранного — и
        // играет по кругу как обычный LoopMode.all). Цикл замыкается на off.
        _loopMode = LoopMode.off;
        break;
      case LoopMode.favorites:
        // На всякий случай (устаревшее значение из prefs) — сброс в off.
        _loopMode = LoopMode.off;
        break;
    }
    _backgroundHandler?.setLoopMode(_loopMode);
    _backgroundHandler?.updateNotificationControls();
    // favorites — transient-режим: требует динамической загрузки списка из БД
    // в PlayerScreen, поэтому не персистим его (иначе при холодном старте
    // активный список не будет соответствовать сохранённому режиму).
    if (_loopMode != LoopMode.favorites) {
      _savePlaybackSettings();
    }
    notifyListeners();
  }

  void setLoopMode(LoopMode mode) {
    _loopMode = mode;
    _backgroundHandler?.setLoopMode(_loopMode);
    // favorites — transient-режим (не персистится, см. toggleLoop). Остальные
    // изменения принудительной установки режима (например, сброс в off при
    // пустом списке избранного) сохраняем, иначе prefs рассинхронизированы с
    // активным режимом и после рестарта восстанавливается устаревшее значение.
    if (_loopMode != LoopMode.favorites) {
      _savePlaybackSettings();
    }
    notifyListeners();
  }

  void toggleShuffle() {
    _isShuffleEnabled = !_isShuffleEnabled;
    _backgroundHandler?.setShuffleEnabled(_isShuffleEnabled);
    _backgroundHandler?.updateNotificationControls();
    _savePlaybackSettings();
    notifyListeners();
  }

  void setShuffledPlaylist(List<int> indices) {
    _shuffledIndices = List.from(indices);
  }

  int? getNextShuffledIndex(int currentSongIndex, int totalSongs) {
    if (!_isShuffleEnabled || _shuffledIndices == null) {
      return null;
    }

    final currentIndexInShuffle = _shuffledIndices!.indexOf(currentSongIndex);
    if (currentIndexInShuffle == -1) {
      return null;
    }

    final nextIndexInShuffle = currentIndexInShuffle + 1;
    if (nextIndexInShuffle >= _shuffledIndices!.length) {
      if (_loopMode == LoopMode.all || _loopMode == LoopMode.favorites) {
        return _shuffledIndices!.first;
      }
      return null;
    }

    return _shuffledIndices![nextIndexInShuffle];
  }

  int? getPreviousShuffledIndex(int currentSongIndex) {
    if (!_isShuffleEnabled || _shuffledIndices == null) {
      return null;
    }

    final currentIndexInShuffle = _shuffledIndices!.indexOf(currentSongIndex);
    if (currentIndexInShuffle == -1) {
      return null;
    }

    final previousIndexInShuffle = currentIndexInShuffle - 1;
    if (previousIndexInShuffle < 0) {
      if (_loopMode == LoopMode.all || _loopMode == LoopMode.favorites) {
        return _shuffledIndices!.last;
      }
      return null;
    }

    return _shuffledIndices![previousIndexInShuffle];
  }

  void resetShuffleState() {
    _isShuffleEnabled = false;
    _shuffledIndices = null;
    notifyListeners();
  }

  void setBackgroundHandler(BackgroundAudioHandler handler) {
    _backgroundHandler = handler;
    _backgroundHandler?.setLoopMode(_loopMode);
    _backgroundHandler?.setShuffleEnabled(_isShuffleEnabled);
    _backgroundHandler!.onShuffleToggled = (enabled) {
      _isShuffleEnabled = enabled;
      // Смена shuffle с экрана блокировки должна сохраняться — иначе после
      // рестарта восстанавливается устаревшее значение (симптом «режимы
      // глючат в фоне / не работают после блокировки»).
      _savePlaybackSettings();
      notifyListeners();
    };
    _backgroundHandler!.onLoopToggled = (mode) {
      _loopMode = mode;
      // favorites — transient-режим, не персистим (см. toggleLoop). Остальные
      // смены loop-режима с уведомления сохраняем.
      if (_loopMode != LoopMode.favorites) {
        _savePlaybackSettings();
      }
      notifyListeners();
    };
    debugPrint('✓ AudioService: Background handler set from MainScreen');
  }

  void setCurrentPlaylist(List<Song> playlist) {
    _currentPlaylist = playlist;
    debugPrint('✓ AudioService: Current playlist set with ${playlist.length} songs');
  }

  void setCurrentSong(Song song) {
    _currentSong = song;
    // Другой трек — счётчик прослушиваний начинается заново; перезагрузка
    // того же (loop-one, study, watchdog) счётчик сохраняет.
    _playRepeat.noteSong(song.id);
    currentSongIdNotifier.value = song.id;
    debugPrint('✓ AudioService: Current song set to: ${song.title}');
  }

  int? _getCurrentSongIndex() {
    if (_currentPlaylist == null || _currentPlaylist!.isEmpty || _currentSong == null) {
      return null;
    }
    return _currentPlaylist!.indexWhere((s) => s.id == _currentSong!.id);
  }

  Future<void> _playSongAtIndex(int index, String direction) async {
    debugPrint('=== _playSongAtIndex START ===');
    debugPrint('Index: $index, Direction: $direction');

    if (index < 0 || index >= _currentPlaylist!.length) {
      return;
    }

    final song = _currentPlaylist![index];

    await loadAudio(song.audioPath);
    _currentSong = song;
    _playRepeat.noteSong(song.id);
    currentSongIdNotifier.value = song.id;
    notifyListeners();

    if (_backgroundHandler != null) {
      await _backgroundHandler!.setPlaylist(_currentPlaylist!, index);
      await _backgroundHandler!.playSong(song, index);
    } else {
      await play();
    }

    notifyListeners();
  }

  Future<void> playNextSong() async {
    final currentIndex = _getCurrentSongIndex();
    if (currentIndex == null || currentIndex == -1) {
      debugPrint('⚠ AudioService: Cannot play next song - current song not found');
      return;
    }

    int nextIndex;
    if (_isShuffleEnabled && _shuffledIndices != null) {
      nextIndex = getNextShuffledIndex(currentIndex, _currentPlaylist!.length) ?? currentIndex;
    } else {
      if (_loopMode == LoopMode.one) {
        await seek(Duration.zero);
        await play();
        return;
      }
      if (currentIndex < _currentPlaylist!.length - 1) {
        nextIndex = currentIndex + 1;
      } else if (_loopMode == LoopMode.all || _loopMode == LoopMode.favorites) {
        nextIndex = 0;
      } else {
        debugPrint('⚠ AudioService: No next song available');
        return;
      }
    }

    await _playSongAtIndex(nextIndex, 'next');
  }

  Future<void> playPreviousSong() async {
    final currentIndex = _getCurrentSongIndex();
    if (currentIndex == null || currentIndex == -1) {
      debugPrint('⚠ AudioService: Cannot play previous song - current song not found');
      return;
    }

    int previousIndex;
    if (_isShuffleEnabled && _shuffledIndices != null) {
      previousIndex = getPreviousShuffledIndex(currentIndex) ?? currentIndex;
    } else {
      if (currentIndex > 0) {
        previousIndex = currentIndex - 1;
      } else if (_loopMode == LoopMode.all || _loopMode == LoopMode.favorites) {
        previousIndex = _currentPlaylist!.length - 1;
      } else {
        debugPrint('⚠ AudioService: No previous song available');
        return;
      }
    }

    await _playSongAtIndex(previousIndex, 'previous');
  }

  void updateBackgroundMediaItem(String title, String artist) {
    final handler = _backgroundHandler;
    if (handler != null) {
      handler.mediaItem.add(audio_pkg.MediaItem(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        title: title,
        artist: artist,
      ));
    }
  }

  @override
  void dispose() {
    _playbackEventSubscription?.cancel();
    _positionSubscription?.cancel();
    _durationSubscription?.cancel();
    _playerStateSubscription?.cancel();
    _abPositionSubscription?.cancel();
    _abRepeat.dispose();
    _playRepeat.dispose();
    _player.dispose();
    _backgroundHandler?.stop();
    currentSongIdNotifier.dispose();
    super.dispose();
  }
}
