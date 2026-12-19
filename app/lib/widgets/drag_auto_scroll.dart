import 'dart:async';

import 'package:flutter/gestures.dart';
import 'package:flutter/widgets.dart';

/// Зона у кромки списка (лог. px), где перенос начинает его прокручивать.
const double kDragAutoScrollEdge = 72.0;

/// Автопрокрутка списка во время переноса (lingotune-028): палец с
/// визиткой у верхней или нижней кромки — список едет в ту сторону, скорость
/// растёт к краю. LongPressDraggable сам не прокручивает (это умеет только
/// ReorderableListView).
///
/// Питается движениями пальца из `Listener` вокруг списка (Listener получает
/// все движения жеста независимо от того, кто выиграл арену).
class DragAutoScroll {
  DragAutoScroll({required this.controller, this.edge = kDragAutoScrollEdge});

  final ScrollController controller;
  final double edge;

  Timer? _timer;
  double _direction = 0;
  double _speed = 0;
  Offset _position = Offset.zero;
  int _pointer = -1;
  PointerDeviceKind _kind = PointerDeviceKind.touch;
  int _viewId = 0;

  bool get isActive => _timer != null;

  /// Каждое движение пальца при начатом переносе. [viewport] — RenderObject
  /// самого списка (его глобальные границы и есть кромки).
  void update(
    PointerMoveEvent event, {
    required RenderBox viewport,
    required int viewId,
  }) {
    _position = event.position;
    _pointer = event.pointer;
    _kind = event.kind;
    _viewId = viewId;
    final top = viewport.localToGlobal(Offset.zero).dy;
    final bottom = top + viewport.size.height;
    double direction = 0;
    var speed = 0.0;
    if (event.position.dy < top + edge) {
      direction = -1;
      speed = _speedFor(top + edge - event.position.dy);
    } else if (event.position.dy > bottom - edge) {
      direction = 1;
      speed = _speedFor(event.position.dy - (bottom - edge));
    }
    _direction = direction;
    _speed = speed;
    if (direction == 0) {
      _stopTimer();
      return;
    }
    _timer ??= Timer.periodic(const Duration(milliseconds: 16), (_) => _tick());
  }

  /// Палец отпущен / перенос кончился.
  void stop() {
    _direction = 0;
    _stopTimer();
  }

  /// Скорость растёт к кромке: от 2 до 14 px за тик.
  double _speedFor(double depth) => 2 + 12 * (depth / edge).clamp(0.0, 1.0);

  void _tick() {
    if (_direction == 0 || !controller.hasClients) {
      _stopTimer();
      return;
    }
    final position = controller.position;
    final next = (position.pixels + _direction * _speed).clamp(
      position.minScrollExtent,
      position.maxScrollExtent,
    );
    if (next == position.pixels) {
      // Упёрлись в край — дальше список не едет.
      _stopTimer();
      return;
    }
    controller.jumpTo(next);
    // Список уехал из-под неподвижного пальца, а Draggable пересматривает
    // цель только по движению пальца. Дождавшись кадра с новой прокруткой,
    // повторяем его собственный приём: hit-test в позиции пальца и
    // синтетическое PointerMoveEvent по найденному пути — цель под пальцем
    // обновляется (подсветка и то, куда уронят).
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_direction == 0) return;
      redispatchPointerMove(
        position: _position,
        pointer: _pointer,
        kind: _kind,
        viewId: _viewId,
      );
    });
  }

  /// Отправляет «движение» пальца по пути hit-test в [position] —
  /// recognizers (в т.ч. MultiDrag у Draggable) получают его через
  /// PointerRouter, как настоящее движение.
  static void redispatchPointerMove({
    required Offset position,
    required int pointer,
    required PointerDeviceKind kind,
    required int viewId,
  }) {
    final result = HitTestResult();
    WidgetsBinding.instance.hitTestInView(result, position, viewId);
    GestureBinding.instance.dispatchEvent(
      PointerMoveEvent(pointer: pointer, position: position, kind: kind),
      result,
    );
  }

  void _stopTimer() {
    _timer?.cancel();
    _timer = null;
  }
}
