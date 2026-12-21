import 'package:flutter/foundation.dart';

/// Логика режима «N прослушиваний подряд» (кнопка «×N» на панели плеера,
/// lingotune-032): трек после естественного завершения запускается заново,
/// пока не прозвучит [count] раз, и только тогда очередь переходит к
/// следующему. Без привязки к плееру: AudioService делегирует сюда и лишь
/// исполняет решение (рестарт тем же механизмом, что и LoopMode.one).
/// Покрыто unit-тестами (`test/play_repeat_counter_test.dart`).
class PlayRepeatCounter extends ChangeNotifier {
  static const int minCount = 1;
  static const int maxCount = 5;

  /// Варианты меню кнопки «×N».
  static const List<int> options = [1, 2, 3, 4, 5];

  int _count = 1;

  /// Сколько повторов текущего трека уже сделано (0 — идёт первое
  /// прослушивание).
  int _done = 0;

  /// Решение по последнему завершению трека: true — оно ушло в повтор.
  /// Живёт до следующего завершения или смены трека: по нему экран и его
  /// watchdog отличают «снова текущий» от «следующий».
  bool _pending = false;

  /// Одно завершение учитывается один раз: `completed` приходит пачкой
  /// событий (смена playing и т.п.), а спросить решение могут и стрим
  /// сервиса, и study-детектор экрана — кто первый.
  bool _latched = false;

  Object? _songId;

  int get count => _count;
  int get done => _done;
  bool get pending => _pending;

  /// Выбор числа прослушиваний (1–5). Уже сделанные повторы не трогает:
  /// смена «на лету» действует с ближайшего завершения трека.
  void setCount(int value) {
    final clamped = value.clamp(minCount, maxCount);
    if (clamped == _count) return;
    _count = clamped;
    notifyListeners();
  }

  /// Естественное завершение трека. Возвращает true, если трек нужно
  /// запустить заново (ещё не прозвучал [count] раз), иначе — переход к
  /// следующему. `loopOne` — режим повтора одной песни: он бесконечен,
  /// счётчик в нём не участвует. Идемпотентно в пределах одного завершения:
  /// второй и следующие вызовы возвращают то же решение, не задваивая счётчик.
  bool resolve({required bool loopOne}) {
    if (_latched) return _pending;
    _latched = true;
    _pending = !loopOne && _done + 1 < _count;
    if (_pending) _done++;
    return _pending;
  }

  /// Воспроизведение пошло дальше (событие плеера с состоянием, отличным от
  /// `completed`): следующее завершение снова учитывается.
  void notePlayback() {
    _latched = false;
  }

  /// Сменился текущий трек — счётчик начинается заново. Перезагрузка ТОГО ЖЕ
  /// трека (LoopMode.one, study, watchdog) счётчик сохраняет.
  void noteSong(Object? songId) {
    if (songId == _songId) return;
    _songId = songId;
    _done = 0;
    _pending = false;
  }
}
