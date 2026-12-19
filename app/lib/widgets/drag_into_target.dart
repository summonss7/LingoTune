import 'package:flutter/material.dart';

/// Строка-источник и строка-цель переноса «вложить в» (lingotune-028).
///
/// LongPressDraggable + DragTarget в одном виджете: строку держат пальцем и
/// тащат на другую подходящую — та подсвечивается рамкой, отпускание вызывает
/// [onAccept]. Пока строку тащат, она сама приглушена.
///
/// Цель ищется ровно под пальцем (feedbackOffset нулевой — Draggable ищет
/// цель в точке «палец + feedbackOffset»), а визитка летит выше пальца за
/// счёт [anchor] и не закрывает собой строки.
class DragIntoTarget<T extends Object> extends StatelessWidget {
  const DragIntoTarget({
    super.key,
    required this.data,
    required this.child,
    required this.feedback,
    required this.canAccept,
    required this.onAccept,
    required this.isDragging,
    required this.onDragStarted,
    required this.onDragFinished,
    this.anchor = const Offset(24, 52),
    this.highlightColor,
  });

  /// Объект, который переносит эта строка, и объект, который она принимает.
  final T data;

  /// Сама строка; на себя её не наводят — в себя вложить нельзя.
  final Widget child;
  final Widget feedback;
  final bool Function(T candidate) canAccept;

  /// Вызывается на строке-цели, когда на неё отпустили перенос.
  /// Аргумент — перенесённый объект; строка-цель знает свой [data].
  final ValueChanged<T> onAccept;

  /// Эту строку сейчас тащат — приглушить.
  final bool isDragging;
  final VoidCallback onDragStarted;

  /// Перенос закончен любым исходом (успех, отказ, отпускание мимо).
  final VoidCallback onDragFinished;

  /// Точка визитки, стоящая под пальцем (в координатах визитки).
  final Offset anchor;
  final Color? highlightColor;

  @override
  Widget build(BuildContext context) {
    final highlight = highlightColor ?? Theme.of(context).colorScheme.primary;
    return DragTarget<T>(
      onWillAcceptWithDetails: (details) =>
          details.data != data && canAccept(details.data),
      onAcceptWithDetails: (details) => onAccept(details.data),
      builder: (context, candidates, _) => LongPressDraggable<T>(
        data: data,
        feedbackOffset: Offset.zero,
        dragAnchorStrategy: (draggable, context, position) => anchor,
        onDragStarted: onDragStarted,
        onDragEnd: (_) => onDragFinished(),
        feedback: feedback,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 120),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: candidates.isNotEmpty ? highlight : Colors.transparent,
              width: 2,
            ),
          ),
          child: Opacity(opacity: isDragging ? 0.35 : 1, child: child),
        ),
      ),
    );
  }
}
