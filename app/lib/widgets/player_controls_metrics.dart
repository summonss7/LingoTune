import 'package:flutter/foundation.dart';

/// Метрики ряда кнопок управления плеером (lingotune-020).
///
/// Ряд: 8 IconButton (слева shuffle, loop, prev, −10с; справа +10с, next,
/// «×N» — число прослушиваний трека, lingotune-032, — и A–B) + центральный
/// FloatingActionButton, раскладка `spaceEvenly`; половины зеркальны,
/// поэтому FAB ровно по центру ряда (lingotune-033). IconButton
/// по умолчанию занимает минимум `kMinInteractiveDimension` = 48×48
/// «regardless of the actual iconSize» — поэтому в player_screen.dart
/// размеры кнопок обязательно закрепляются констрейнтами
/// `BoxConstraints.tightFor(buttonSize)`, иначе сжатие иконок ряд не
/// сжимает, и на 1080×2400 @ 420dpi он переполняется (debug-баннер
/// «A RenderFlex overflowed by 3.4 pixels»).
///
/// Активные подсветки shuffle/loop/A–B/«×N» рисуют рамку 2px с каждой
/// стороны (+4px на кнопку; до четырёх активных одновременно) — учтено
/// запасом [activeBorderAllowance], чтобы худший случай не переполнял.
///
/// Сжатие конечное: ниже [minIconSize]/[minFabSize] ряд не ужимается —
/// тогда экран показывает его прокручиваемым пальцем ([PlayerControlsFit.fits]
/// == false, lingotune-032), как верхнее меню плеера (lingotune-025).
@immutable
class PlayerControlsMetrics {
  const PlayerControlsMetrics._();

  /// Число IconButton в ряду (без центрального FAB).
  static const int buttonCount = 8;

  /// Паддинг IconButton: по 4 с каждой стороны.
  static const double buttonPadding = 8.0;

  /// Запас на рамки активных подсветок: 4 кнопки × (2px слева + 2px справа).
  static const double activeBorderAllowance = 16.0;

  /// Фиксированная часть ширины ряда — не масштабируется: паддинги кнопок
  /// (`buttonCount × buttonPadding`) + рамки активных подсветок.
  static const double _fixedWidth =
      buttonCount * buttonPadding + activeBorderAllowance;

  /// Масштабируемая часть ширины ряда: иконки всех кнопок + FAB.
  static double _scalableWidth({required bool isLandscape}) =>
      buttonCount * (isLandscape ? landscapeIconSize : portraitIconSize) +
      baseFabSize;

  /// Минимумы сжатия: иконка и FAB. Ниже — ряд скроллится (lingotune-032).
  static const double minIconSize = 24.0;
  static const double minFabSize = 44.0;

  /// Базовые размеры: иконка в портрете/ландскейпе и центральный FAB.
  static const double portraitIconSize = 32.0;
  static const double landscapeIconSize = 24.0;
  static const double baseFabSize = 56.0;

  /// Иконка внутри FAB — половина его размера в пределах 18–28.
  static const double minFabIconSize = 18.0;
  static const double maxFabIconSize = 28.0;

  /// Подбирает размеры ряда под [availableWidth] (ширина панели минус её
  /// паддинги; обычно даёт LayoutBuilder над рядом). При нехватке места
  /// пропорционально уменьшаются иконки и FAB — но не паддинги кнопок и
  /// не рамки подсветок, поэтому ratio считается от одной лишь
  /// масштабируемой части (иконки + FAB), а фиксированная вычитается
  /// заранее: так сжатый ряд гарантированно не переполняется. Если и
  /// минимальные размеры не влезают — [PlayerControlsFit.fits] false.
  static PlayerControlsFit fit(
    double availableWidth, {
    required bool isLandscape,
  }) {
    final baseIconSize = isLandscape ? landscapeIconSize : portraitIconSize;
    final scalable = _scalableWidth(isLandscape: isLandscape);
    // Ширина на иконки всех кнопок + FAB.
    final room = availableWidth - _fixedWidth;
    double iconSize;
    double fabSize;
    if (room >= scalable) {
      iconSize = baseIconSize;
      fabSize = baseFabSize;
    } else {
      final ratio = room / scalable;
      var icon = baseIconSize * ratio;
      var fab = baseFabSize * ratio;
      // Кто упёрся в минимум — отдаёт свою долю ширины второму (иначе на
      // границе минимумов ряд не влезал, хотя мог: lingotune-032).
      if (icon < minIconSize) {
        icon = minIconSize;
        fab = room - buttonCount * minIconSize;
      } else if (fab < minFabSize) {
        fab = minFabSize;
        icon = (room - minFabSize) / buttonCount;
      }
      iconSize = icon.clamp(minIconSize, baseIconSize);
      fabSize = fab.clamp(minFabSize, baseFabSize);
    }
    return PlayerControlsFit(
      iconSize: iconSize,
      buttonSize: iconSize + buttonPadding,
      fabSize: fabSize,
      fabIconSize: (fabSize * 0.5).clamp(minFabIconSize, maxFabIconSize),
      availableWidth: availableWidth,
    );
  }
}

/// Размеры одного состояния ряда кнопок.
@immutable
class PlayerControlsFit {
  const PlayerControlsFit({
    required this.iconSize,
    required this.buttonSize,
    required this.fabSize,
    required this.fabIconSize,
    required this.availableWidth,
  });

  /// Размер иконки IconButton.
  final double iconSize;

  /// Полная ширина/высота IconButton (иконка + паддинги); именно это
  /// значение передаётся в `BoxConstraints.tightFor`.
  final double buttonSize;

  /// Размер центрального FAB (SizedBox вокруг FloatingActionButton).
  final double fabSize;

  /// Размер иконки внутри FAB.
  final double fabIconSize;

  /// Ширина, под которую подбирались размеры (ширина ряда на экране).
  final double availableWidth;

  /// Худший случай ширины ряда: все кнопки + FAB + рамки активных подсветок.
  double get worstCaseWidth =>
      PlayerControlsMetrics.buttonCount * buttonSize +
      fabSize +
      PlayerControlsMetrics.activeBorderAllowance;

  /// Влезает ли ряд (в худшем случае) без прокрутки. False — упёрлись в
  /// минимальные размеры, экран показывает ряд прокручиваемым.
  bool get fits => worstCaseWidth <= availableWidth + 1e-9;
}
