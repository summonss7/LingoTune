import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show ScrollCacheExtent;
import 'package:flutter_test/flutter_test.dart';
import 'package:lingotune/widgets/drag_auto_scroll.dart';
import 'package:lingotune/widgets/drag_into_target.dart';

const _listKey = Key('list');
const _itemExtent = 56.0;

Widget _row(
  String id, {
  required void Function(String) onAccept,
  bool Function(String)? canAccept,
  VoidCallback? onStarted,
  VoidCallback? onFinished,
}) {
  return DragIntoTarget<String>(
    key: Key('row-$id'),
    data: id,
    canAccept: canAccept ?? (_) => true,
    onAccept: onAccept,
    isDragging: false,
    onDragStarted: onStarted ?? () {},
    onDragFinished: onFinished ?? () {},
    feedback: const Material(
      child: Padding(padding: EdgeInsets.all(8), child: Text('feedback')),
    ),
    child: SizedBox(height: _itemExtent, child: Text('row $id')),
  );
}

Color _borderColor(WidgetTester tester, String id) {
  final container = tester.widget<AnimatedContainer>(
    find.descendant(
      of: find.byKey(Key('row-$id')),
      matching: find.byType(AnimatedContainer),
    ),
  );
  return ((container.decoration as BoxDecoration).border as Border).top.color;
}

bool _highlighted(WidgetTester tester, String id) =>
    _borderColor(tester, id) != Colors.transparent;

/// Долгое нажатие на строку [id] — начинает перенос (как палец на телефоне).
Future<TestGesture> _startDrag(WidgetTester tester, String id) async {
  final gesture = await tester.startGesture(
    tester.getCenter(find.text('row $id')),
  );
  await tester.pump(kLongPressTimeout + const Duration(milliseconds: 20));
  return gesture;
}

void main() {
  group('DragIntoTarget', () {
    testWidgets('строку, отпущенную над подходящей целью, принимает цель', (
      tester,
    ) async {
      String? accepted;
      var started = 0;
      var finished = 0;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Column(
              children: [
                _row(
                  'A',
                  onAccept: (v) => accepted = v,
                  onStarted: () => started++,
                  onFinished: () => finished++,
                ),
                _row('B', onAccept: (v) => accepted = v),
              ],
            ),
          ),
        ),
      );

      final gesture = await _startDrag(tester, 'A');
      expect(started, 1);
      expect(find.text('feedback'), findsOneWidget);

      await gesture.moveTo(tester.getCenter(find.text('row B')));
      await tester.pump();
      expect(_highlighted(tester, 'B'), isTrue);
      expect(
        _highlighted(tester, 'A'),
        isFalse,
        reason: 'себя не подсвечивает',
      );

      await gesture.up();
      await tester.pumpAndSettle();
      expect(accepted, 'A');
      expect(finished, 1);
      expect(_highlighted(tester, 'B'), isFalse);
      expect(find.text('feedback'), findsNothing);
    });

    testWidgets('неподходящая цель не подсвечивается и не принимает', (
      tester,
    ) async {
      String? accepted;
      var finished = 0;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Column(
              children: [
                _row(
                  'A',
                  onAccept: (v) => accepted = v,
                  onFinished: () => finished++,
                ),
                _row(
                  'C',
                  onAccept: (v) => accepted = v,
                  canAccept: (_) => false,
                ),
              ],
            ),
          ),
        ),
      );

      final gesture = await _startDrag(tester, 'A');
      await gesture.moveTo(tester.getCenter(find.text('row C')));
      await tester.pump();
      expect(_highlighted(tester, 'C'), isFalse);
      await gesture.up();
      await tester.pumpAndSettle();
      expect(accepted, isNull);
      expect(finished, 1);
    });

    testWidgets('отпустить там же, где взял, — в себя не вкладывается', (
      tester,
    ) async {
      String? accepted;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Column(children: [_row('A', onAccept: (v) => accepted = v)]),
          ),
        ),
      );

      final gesture = await _startDrag(tester, 'A');
      await gesture.moveBy(const Offset(6, 6));
      await tester.pump();
      await gesture.up();
      await tester.pumpAndSettle();
      expect(accepted, isNull);
    });

    testWidgets('обычное нажатие на строку перенос не начинает', (
      tester,
    ) async {
      var started = 0;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Column(
              children: [
                _row('A', onAccept: (_) {}, onStarted: () => started++),
              ],
            ),
          ),
        ),
      );
      await tester.tap(find.text('row A'));
      await tester.pump(kLongPressTimeout * 2);
      expect(started, 0);
      expect(find.text('feedback'), findsNothing);
    });
  });

  group('DragAutoScroll', () {
    testWidgets(
      'палец у нижней кромки прокручивает список, цель — строка под ним',
      (tester) async {
        final controller = ScrollController();
        final auto = DragAutoScroll(controller: controller);
        addTearDown(() {
          auto.stop();
          controller.dispose();
        });
        int? acceptedBy;
        int? dragged;
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: Listener(
                onPointerMove: (event) => auto.update(
                  event,
                  viewport:
                      tester.renderObject(find.byKey(_listKey)) as RenderBox,
                  viewId: tester.view.viewId,
                ),
                onPointerUp: (_) => auto.stop(),
                onPointerCancel: (_) => auto.stop(),
                child: ListView.builder(
                  key: _listKey,
                  controller: controller,
                  scrollCacheExtent: const ScrollCacheExtent.pixels(2500000),
                  padding: EdgeInsets.zero,
                  itemExtent: _itemExtent,
                  itemCount: 60,
                  itemBuilder: (context, i) => _row(
                    '$i',
                    onAccept: (v) {
                      acceptedBy = i;
                      dragged = int.parse(v);
                    },
                  ),
                ),
              ),
            ),
          ),
        );

        final listTop = tester.getTopLeft(find.byKey(_listKey)).dy;
        final listBottom = tester.getBottomLeft(find.byKey(_listKey)).dy;
        final x = tester.getSize(find.byKey(_listKey)).width / 2;
        final finger = Offset(x, listBottom - 10);

        final gesture = await _startDragAt(tester, Offset(x, listTop + 20));
        await gesture.moveTo(finger);
        await tester.pump();
        expect(auto.isActive, isTrue);
        expect(controller.offset, 0);
        final indexBefore = ((finger.dy - listTop) / _itemExtent).floor();
        expect(_highlighted(tester, '$indexBefore'), isTrue);

        // Палец неподвижен у кромки — список едет сам.
        await tester.pump(const Duration(milliseconds: 200));
        expect(controller.offset, greaterThan(40));
        expect(
          tester.getTopLeft(find.text('row 0', skipOffstage: false)).dy,
          lessThan(listTop),
          reason: 'строки реально уехали',
        );
        // Кадр отработал и цель под неподвижным пальцем пересмотрена.
        await tester.pump();
        final indexAfter =
            ((finger.dy - listTop + controller.offset) / _itemExtent).floor();
        expect(indexAfter, greaterThan(indexBefore));
        expect(_highlighted(tester, '$indexBefore'), isFalse);
        expect(_highlighted(tester, '$indexAfter'), isTrue);

        // Отпускаем — принимается та строка, что под пальцем.
        await gesture.up();
        await tester.pumpAndSettle();
        // Аргумент onAccept — перенесённый объект; принявшая строка знает себя.
        expect(dragged, 0);
        expect(acceptedBy, indexAfter);
        expect(auto.isActive, isFalse);
      },
    );

    testWidgets('палец в середине списка не прокручивает', (tester) async {
      final controller = ScrollController();
      final auto = DragAutoScroll(controller: controller);
      addTearDown(() {
        auto.stop();
        controller.dispose();
      });
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Listener(
              onPointerMove: (event) => auto.update(
                event,
                viewport:
                    tester.renderObject(find.byKey(_listKey)) as RenderBox,
                viewId: tester.view.viewId,
              ),
              child: ListView.builder(
                key: _listKey,
                controller: controller,
                padding: EdgeInsets.zero,
                itemExtent: _itemExtent,
                itemCount: 60,
                itemBuilder: (context, i) =>
                    SizedBox(height: _itemExtent, child: Text('row $i')),
              ),
            ),
          ),
        ),
      );

      final gesture = await tester.startGesture(
        tester.getCenter(find.byKey(_listKey)),
      );
      await gesture.moveBy(const Offset(0, 30));
      await tester.pump(const Duration(milliseconds: 200));
      expect(auto.isActive, isFalse);
      expect(controller.offset, 0);
      await gesture.up();
    });
  });
}

Future<TestGesture> _startDragAt(WidgetTester tester, Offset at) async {
  final gesture = await tester.startGesture(at);
  await tester.pump(kLongPressTimeout + const Duration(milliseconds: 20));
  return gesture;
}
