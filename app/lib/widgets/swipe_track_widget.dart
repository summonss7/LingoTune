import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

/// Направление переключения трека, которое распознал свайп (lingotune-028).
enum SwipeTrackDirection { next, previous }

/// Порог срабатывания — смещение пальца в логических пикселях.
const double kSwipeTrackTriggerDistance = 80;

/// Короткий жест считается только если он быстрый («взмах»).
const double kSwipeTrackFlickDistance = 36;
const double kSwipeTrackFlickVelocity = 500;

/// Сопротивление контента, когда в эту сторону переключаться нельзя.
const double kSwipeTrackBlockedResistance = 0.35;

bool _alwaysAllowed() => true;

/// Решение по жесту: чистая функция от накопленного смещения и скорости
/// (вынесена из виджета, чтобы проверяться тестами). Свайп влево (dx < 0) —
/// следующий трек, вправо (dx > 0) — предыдущий, как перелистывание страниц.
/// Вернули палец к точке старта — отмена.
SwipeTrackDirection? resolveSwipeTrack({
  required double dx,
  required double velocity,
  required bool canNext,
  required bool canPrevious,
}) {
  if (dx < 0 && canNext) {
    final far = -dx >= kSwipeTrackTriggerDistance;
    final flick = -dx >= kSwipeTrackFlickDistance &&
        velocity <= -kSwipeTrackFlickVelocity;
    return far || flick ? SwipeTrackDirection.next : null;
  }
  if (dx > 0 && canPrevious) {
    final far = dx >= kSwipeTrackTriggerDistance;
    final flick =
        dx >= kSwipeTrackFlickDistance && velocity >= kSwipeTrackFlickVelocity;
    return far || flick ? SwipeTrackDirection.previous : null;
  }
  return null;
}

/// Слой «свайп влево/вправо — следующий/предыдущий трек» (lingotune-028).
///
/// Оборачивает контентную область плеера (видео, текст песни, эквалайзер) и
/// страницу полноэкранного видео. Контент следует за пальцем, у кромки
/// подсвечивается стрелка направления; отпустили достаточно далеко —
/// вызываются [onSwipeNext] / [onSwipePrevious] (те же обработчики, что у
/// кнопок «⏮ / ⏭», поэтому новый трек стартует как после нажатия кнопки —
/// и на паузе, и во время воспроизведения).
///
/// Горизонтальный жест выигрывает арены у вертикального скролла текста
/// (ListView) и тапов: распознаватель принимает жест только после
/// горизонтального slop, скролл по диагонали до него не доходит.
class SwipeTrackLayer extends StatefulWidget {
  const SwipeTrackLayer({
    super.key,
    required this.child,
    required this.onSwipeNext,
    required this.onSwipePrevious,
    this.canSwipeNext = _alwaysAllowed,
    this.canSwipePrevious = _alwaysAllowed,
  });

  final Widget child;

  /// «Следующий» — свайп влево.
  final VoidCallback onSwipeNext;

  /// «Предыдущий» — свайп вправо.
  final VoidCallback onSwipePrevious;

  /// Вызываются в момент жеста (а не сборки) — всегда свежие.
  final bool Function() canSwipeNext;
  final bool Function() canSwipePrevious;

  @override
  State<SwipeTrackLayer> createState() => _SwipeTrackLayerState();
}

class _SwipeTrackLayerState extends State<SwipeTrackLayer>
    with SingleTickerProviderStateMixin {
  // Смещение контента (лог. px): < 0 — палец тянет влево. Через контроллер,
  // а не setState: Transform при чистом сдвиге не перерисовывает ребёнка.
  late final AnimationController _offset = AnimationController.unbounded(
    vsync: this,
  );

  /// «Сырое» смещение без сопротивления — по нему принимается решение.
  double _raw = 0;
  bool _dragging = false;
  bool _firstUpdate = true;
  double _maxShift = 200;

  double get _dx => _offset.value;

  bool _allowed(bool toNext) =>
      toNext ? widget.canSwipeNext() : widget.canSwipePrevious();

  void _onDragStart(DragStartDetails details) {
    _offset.stop();
    _raw = 0;
    _firstUpdate = true;
    _dragging = true;
    _offset.value = 0;
  }

  void _onDragUpdate(DragUpdateDetails details) {
    var delta = details.delta.dx;
    if (_firstUpdate) {
      // Первый апдейт приходит уже после принятия жеста и может нести
      // пройденный slop целиком — не даём контенту прыгнуть на эти пиксели.
      _firstUpdate = false;
      if (delta.abs() > kTouchSlop) delta -= delta.sign * kTouchSlop;
    }
    _raw += delta;
    final resisted =
        _allowed(_raw < 0) ? _raw : _raw * kSwipeTrackBlockedResistance;
    _offset.value = resisted.clamp(-_maxShift, _maxShift);
  }

  void _onDragEnd(DragEndDetails details) {
    final direction = resolveSwipeTrack(
      dx: _raw,
      velocity: details.primaryVelocity ?? 0,
      canNext: widget.canSwipeNext(),
      canPrevious: widget.canSwipePrevious(),
    );
    _settle();
    switch (direction) {
      case SwipeTrackDirection.next:
        widget.onSwipeNext();
      case SwipeTrackDirection.previous:
        widget.onSwipePrevious();
      case null:
        break;
    }
  }

  void _settle() {
    _dragging = false;
    _raw = 0;
    if (_dx != 0) {
      _offset.animateTo(
        0,
        duration: const Duration(milliseconds: 180),
        curve: Curves.easeOutCubic,
      );
    }
  }

  @override
  void dispose() {
    _offset.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        if (width.isFinite) _maxShift = width * 0.45;
        return GestureDetector(
          behavior: HitTestBehavior.translucent,
          onHorizontalDragStart: _onDragStart,
          onHorizontalDragUpdate: _onDragUpdate,
          onHorizontalDragEnd: _onDragEnd,
          onHorizontalDragCancel: _settle,
          child: AnimatedBuilder(
            animation: _offset,
            builder: (context, child) => Stack(
              fit: StackFit.passthrough,
              children: [
                Transform.translate(offset: Offset(_dx, 0), child: child),
                if (_dragging && _dx != 0)
                  Positioned.fill(child: IgnorePointer(child: _buildHint())),
              ],
            ),
            child: widget.child,
          ),
        );
      },
    );
  }

  /// Стрелка направления у кромки: растёт и ярчеет по мере приближения к
  /// порогу; заблокированное направление — только «запрет».
  Widget _buildHint() {
    final toNext = _dx < 0;
    final allowed = _allowed(toNext);
    final progress = (_raw.abs() / kSwipeTrackTriggerDistance).clamp(0.0, 1.0);
    final IconData icon;
    if (!allowed) {
      icon = Icons.block;
    } else {
      icon = toNext ? Icons.skip_next : Icons.skip_previous;
    }
    return Align(
      alignment: Alignment(toNext ? 0.82 : -0.82, 0),
      child: Opacity(
        opacity: allowed ? 0.25 + 0.75 * progress : 0.35,
        child: Container(
          width: 56,
          height: 56,
          decoration: BoxDecoration(
            color: Colors.black.withValues(alpha: 0.45),
            shape: BoxShape.circle,
          ),
          child: Icon(icon, size: 32, color: Colors.white),
        ),
      ),
    );
  }
}
