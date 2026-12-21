import 'package:flutter_test/flutter_test.dart';
import 'package:lingotune/services/play_repeat_counter.dart';

/// Режим «N прослушиваний подряд» (lingotune-032): чистая логика счётчика.
///
/// Схема тестов: `resolve` — естественное завершение трека (true — трек
/// запускается заново, false — очередь идёт дальше), `notePlayback` — трек
/// снова пошёл (сбрасывает защиту от двойного учёта того же завершения).
void main() {
  group('PlayRepeatCounter', () {
    test('default count is 1 — track plays once, then the queue moves on', () {
      final c = PlayRepeatCounter();
      expect(c.count, 1);
      expect(PlayRepeatCounter.options, [1, 2, 3, 4, 5]);
      expect(c.resolve(loopOne: false), isFalse);
      c.notePlayback();
      expect(c.resolve(loopOne: false), isFalse);
      expect(c.done, 0);
      expect(c.pending, isFalse);
    });

    test('count 3 — two restarts, the third completion moves on', () {
      final c = PlayRepeatCounter()..setCount(3);
      expect(c.resolve(loopOne: false), isTrue);
      expect(c.done, 1);
      c.notePlayback();
      expect(c.resolve(loopOne: false), isTrue);
      expect(c.done, 2);
      c.notePlayback();
      expect(c.resolve(loopOne: false), isFalse);
      expect(c.done, 2, reason: 'переход дальше повтор не добавляет');
      expect(c.pending, isFalse);
    });

    test('count 5 — four restarts', () {
      final c = PlayRepeatCounter()..setCount(5);
      for (var i = 1; i <= 4; i++) {
        expect(c.resolve(loopOne: false), isTrue, reason: 'repeat #$i');
        c.notePlayback();
      }
      expect(c.done, 4);
      expect(c.resolve(loopOne: false), isFalse);
    });

    test('resolve is idempotent within one completion', () {
      // `completed` приходит пачкой событий, а решение спрашивают и стрим
      // сервиса, и study-детектор экрана — счётчик не должен задваиваться.
      final c = PlayRepeatCounter()..setCount(2);
      expect(c.resolve(loopOne: false), isTrue);
      expect(c.resolve(loopOne: false), isTrue);
      expect(c.done, 1);
      c.notePlayback();
      expect(c.resolve(loopOne: false), isFalse);
      expect(c.resolve(loopOne: false), isFalse);
      expect(c.done, 1);
    });

    test('another song starts the count anew', () {
      final c = PlayRepeatCounter()..setCount(3);
      c.noteSong('a');
      expect(c.resolve(loopOne: false), isTrue);
      c.notePlayback();
      c.noteSong('b');
      expect(c.done, 0);
      expect(c.pending, isFalse);
      expect(c.resolve(loopOne: false), isTrue);
      expect(c.done, 1);
    });

    test('reloading the SAME song keeps the count (loop-one, study, watchdog)',
        () {
      final c = PlayRepeatCounter()..setCount(3);
      c.noteSong('a');
      expect(c.resolve(loopOne: false), isTrue);
      c.notePlayback();
      c.noteSong('a');
      expect(c.done, 1);
      expect(c.resolve(loopOne: false), isTrue);
      expect(c.done, 2);
    });

    test('LoopMode.one is infinite — the counter stays out of it', () {
      final c = PlayRepeatCounter()..setCount(3);
      expect(c.resolve(loopOne: true), isFalse);
      c.notePlayback();
      expect(c.resolve(loopOne: true), isFalse);
      expect(c.done, 0);
      // Loop-one выключили посреди трека — счётчик продолжает с нуля.
      c.notePlayback();
      expect(c.resolve(loopOne: false), isTrue);
      expect(c.done, 1);
    });

    test('count can be changed on the fly', () {
      final c = PlayRepeatCounter()..setCount(2);
      expect(c.resolve(loopOne: false), isTrue);
      c.notePlayback();
      // Повысили до 3 во время повтора — будет ещё один.
      c.setCount(3);
      expect(c.resolve(loopOne: false), isTrue);
      c.notePlayback();
      // Понизили до 1 — следующий переход идёт дальше.
      c.setCount(1);
      expect(c.resolve(loopOne: false), isFalse);
      expect(c.done, 2);
    });

    test('setCount clamps to 1..5 and notifies only on change', () {
      final c = PlayRepeatCounter();
      var notified = 0;
      c.addListener(() => notified++);
      c.setCount(0);
      expect(c.count, 1);
      c.setCount(9);
      expect(c.count, 5);
      c.setCount(5);
      expect(notified, 1);
      expect(c.count, 5);
    });
  });
}
