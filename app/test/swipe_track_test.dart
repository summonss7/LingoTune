import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lingotune/widgets/swipe_track_widget.dart';

Widget _host({
  required VoidCallback onNext,
  required VoidCallback onPrevious,
  bool canNext = true,
  bool canPrevious = true,
  Widget? child,
}) {
  return MaterialApp(
    home: Scaffold(
      body: Center(
        child: SizedBox(
          width: 320,
          height: 480,
          child: SwipeTrackLayer(
            onSwipeNext: onNext,
            onSwipePrevious: onPrevious,
            canSwipeNext: () => canNext,
            canSwipePrevious: () => canPrevious,
            child: child ?? Container(color: Colors.red),
          ),
        ),
      ),
    ),
  );
}

/// Смещение контента по X во время жеста (< 0 — палец тянет влево).
double _contentShiftX(WidgetTester tester) {
  final transform = tester
      .widget<Transform>(
        find.descendant(
          of: find.byType(SwipeTrackLayer),
          matching: find.byType(Transform),
        ),
      )
      .transform;
  return transform.getTranslation().x;
}

void main() {
  group('resolveSwipeTrack', () {
    test('влево — следующий, вправо — предыдущий', () {
      expect(
        resolveSwipeTrack(
          dx: -100,
          velocity: 0,
          canNext: true,
          canPrevious: true,
        ),
        SwipeTrackDirection.next,
      );
      expect(
        resolveSwipeTrack(
          dx: 100,
          velocity: 0,
          canNext: true,
          canPrevious: true,
        ),
        SwipeTrackDirection.previous,
      );
    });

    test('короткий медленный сдвиг — отмена', () {
      for (final dx in [-79.0, -30.0, 30.0, 79.0]) {
        expect(
          resolveSwipeTrack(
            dx: dx,
            velocity: 0,
            canNext: true,
            canPrevious: true,
          ),
          isNull,
          reason: 'dx=$dx',
        );
      }
    });

    test('короткий, но резкий взмах — срабатывает', () {
      expect(
        resolveSwipeTrack(
          dx: -50,
          velocity: -900,
          canNext: true,
          canPrevious: true,
        ),
        SwipeTrackDirection.next,
      );
      expect(
        resolveSwipeTrack(
          dx: 50,
          velocity: 900,
          canNext: true,
          canPrevious: true,
        ),
        SwipeTrackDirection.previous,
      );
      // Скорость навстречу жесту взмахом не считается.
      expect(
        resolveSwipeTrack(
          dx: -50,
          velocity: 900,
          canNext: true,
          canPrevious: true,
        ),
        isNull,
      );
    });

    test('заблокированное направление не срабатывает', () {
      expect(
        resolveSwipeTrack(
          dx: -200,
          velocity: -2000,
          canNext: false,
          canPrevious: true,
        ),
        isNull,
      );
      expect(
        resolveSwipeTrack(
          dx: 200,
          velocity: 2000,
          canNext: true,
          canPrevious: false,
        ),
        isNull,
      );
    });
  });

  group('SwipeTrackLayer', () {
    testWidgets('свайп влево — следующий, вправо — предыдущий', (tester) async {
      var next = 0;
      var previous = 0;
      await tester.pumpWidget(
        _host(onNext: () => next++, onPrevious: () => previous++),
      );

      await tester.drag(find.byType(SwipeTrackLayer), const Offset(-150, 0));
      await tester.pumpAndSettle();
      expect(next, 1);
      expect(previous, 0);

      await tester.drag(find.byType(SwipeTrackLayer), const Offset(150, 0));
      await tester.pumpAndSettle();
      expect(next, 1);
      expect(previous, 1);
    });

    testWidgets('контент следует за пальцем со стрелкой и возвращается', (
      tester,
    ) async {
      var next = 0;
      await tester.pumpWidget(_host(onNext: () => next++, onPrevious: () {}));
      final layer = find.byType(SwipeTrackLayer);

      final gesture = await tester.startGesture(tester.getCenter(layer));
      await gesture.moveBy(const Offset(-60, 0));
      await tester.pump();
      expect(_contentShiftX(tester), lessThan(0));
      expect(find.byIcon(Icons.skip_next), findsOneWidget);
      expect(find.byIcon(Icons.skip_previous), findsNothing);

      // Развернули палец обратно и утащили вправо: стрелка сменилась.
      await gesture.moveBy(const Offset(140, 0));
      await tester.pump();
      expect(_contentShiftX(tester), greaterThan(0));
      expect(find.byIcon(Icons.skip_previous), findsOneWidget);
      expect(find.byIcon(Icons.skip_next), findsNothing);

      await gesture.up();
      await tester.pumpAndSettle();
      // Следующего не вызывали (двигались вправо), подсказка снята.
      expect(next, 0);
      expect(_contentShiftX(tester), 0);
      expect(find.byIcon(Icons.skip_previous), findsNothing);
    });

    testWidgets('недокрученный свайп — отмена без вызова', (tester) async {
      var calls = 0;
      await tester.pumpWidget(
        _host(onNext: () => calls++, onPrevious: () => calls++),
      );
      await tester.drag(find.byType(SwipeTrackLayer), const Offset(-45, 0));
      await tester.pumpAndSettle();
      expect(calls, 0);
      expect(_contentShiftX(tester), 0);
    });

    testWidgets('короткий резкий взмах — срабатывает', (tester) async {
      var next = 0;
      await tester.pumpWidget(_host(onNext: () => next++, onPrevious: () {}));
      await tester.fling(
        find.byType(SwipeTrackLayer),
        const Offset(-70, 0),
        1500,
      );
      await tester.pumpAndSettle();
      expect(next, 1);
    });

    testWidgets('запрещённое направление: знак запрета и сопротивление', (
      tester,
    ) async {
      var next = 0;
      await tester.pumpWidget(
        _host(onNext: () => next++, onPrevious: () {}, canNext: false),
      );
      final gesture = await tester.startGesture(
        tester.getCenter(find.byType(SwipeTrackLayer)),
      );
      await gesture.moveBy(const Offset(-150, 0));
      await tester.pump();
      expect(find.byIcon(Icons.block), findsOneWidget);
      expect(find.byIcon(Icons.skip_next), findsNothing);
      expect(_contentShiftX(tester), greaterThan(-150));
      await gesture.up();
      await tester.pumpAndSettle();
      expect(next, 0);
    });

    testWidgets('вертикальный скролл текста не переключает трек', (
      tester,
    ) async {
      var calls = 0;
      await tester.pumpWidget(
        _host(
          onNext: () => calls++,
          onPrevious: () => calls++,
          child: ListView.builder(
            itemCount: 60,
            itemExtent: 40,
            itemBuilder: (context, i) => SizedBox(
              height: 40,
              child: Text('line $i', textDirection: TextDirection.ltr),
            ),
          ),
        ),
      );
      final before = tester.getTopLeft(find.text('line 5')).dy;
      await tester.drag(find.byType(ListView), const Offset(0, -200));
      await tester.pumpAndSettle();
      expect(calls, 0);
      expect(tester.getTopLeft(find.text('line 5')).dy, lessThan(before));
    });

    testWidgets('тап по ребёнку проходит как раньше', (tester) async {
      var taps = 0;
      var calls = 0;
      await tester.pumpWidget(
        _host(
          onNext: () => calls++,
          onPrevious: () => calls++,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => taps++,
          ),
        ),
      );
      await tester.tap(find.byType(SwipeTrackLayer));
      await tester.pumpAndSettle();
      expect(taps, 1);
      expect(calls, 0);
    });
  });
}
