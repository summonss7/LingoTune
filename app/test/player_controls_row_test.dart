import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lingotune/widgets/player_controls_metrics.dart';

/// Регресс-тест ряда кнопок управления плеером (lingotune-020, lingotune-032).
///
/// Старый расчёт в player_screen.dart оценивал ширину ряда как
/// «48px на кнопку + два спейсинга», но IconButton по умолчанию занимает
/// минимум 48×48 (kMinInteractiveDimension) независимо от iconSize —
/// сжатие иконок ряд фактически не сжимало. При 1080×2400 @ 420dpi
/// (ширина 411.43 лог. px; панель управления с паддингом 16 → доступно
/// ~379px) правый край ряда переполнялся: debug-баннер
/// «A RenderFlex overflowed by 3.4 pixels» поверх кнопки A–B.
///
/// Новая схема: размеры считает PlayerControlsMetrics.fit (фиксированная
/// часть — паддинги кнопок и рамки подсветок — не масштабируется), каждая
/// кнопка закрепляет их констрейнтом BoxConstraints.tightFor, метка «A–B»
/// не раздувается системным масштабом шрифта. Структура ниже зеркалит ряд
/// из player_screen.dart, причём shuffle/loop/A–B/«×N» показаны активными
/// (рамки по 2px с каждой стороны — худший случай ширины).
///
/// lingotune-032: в ряду девятый элемент — кнопка «×N» (число
/// прослушиваний трека). Ряд влезает — обычная раскладка; не влезает даже
/// в минимальных размерах (узкий экран) — полоса скроллится пальцем,
/// как верхнее меню плеера (lingotune-025).
///
/// lingotune-033: ряд зеркален относительно FAB: слева shuffle, loop, prev,
/// перемотка назад; справа перемотка вперёд, next, «×N», A–B — кнопка
/// плей ровно по центру.

const _panelPaddingPortrait = 16.0;

Widget _highlighted(bool active, Widget child) {
  return Container(
    decoration: BoxDecoration(
      color: active ? Colors.deepPurple.shade100 : Colors.transparent,
      borderRadius: BorderRadius.circular(12),
      border: active ? Border.all(color: Colors.deepPurple, width: 2) : null,
    ),
    child: child,
  );
}

IconButton _ctrlButton(
    IconData icon, PlayerControlsFit fit, BoxConstraints constraints) {
  return IconButton(
    icon: Icon(icon),
    onPressed: () {},
    iconSize: fit.iconSize,
    padding: const EdgeInsets.all(4.0),
    constraints: constraints,
    // M3 IconButton расширяет кнопку до 48×48 через _InputPadding
    // (MaterialTapTargetSize.padded) — shrinkWrap отдаёт расчётный размер.
    style: IconButton.styleFrom(
      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
    ),
  );
}

/// Зеркалит PlayerScreen._buildControlsRow: static Row, когда влезает,
/// иначе горизонтальная прокрутка.
Widget _row(PlayerControlsFit fit, List<Widget> children) {
  if (fit.fits) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: children,
    );
  }
  return SingleChildScrollView(
    scrollDirection: Axis.horizontal,
    padding: const EdgeInsets.symmetric(horizontal: 2),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final child in children)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 2),
            child: child,
          ),
      ],
    ),
  );
}

/// Текстовая кнопка ряда («A–B», «×N»): метка — графический элемент, не
/// читаемый текст — системный масштаб шрифта её не раздувает.
Widget _labelButton(
  String label,
  PlayerControlsFit fit,
  BoxConstraints constraints,
) {
  return IconButton(
    icon: Text(
      label,
      textScaler: TextScaler.noScaling,
      style: TextStyle(
        fontSize: (fit.iconSize * 0.42).clamp(9.0, 14.0),
        fontWeight: FontWeight.w800,
        letterSpacing: -0.5,
      ),
    ),
    onPressed: () {},
    iconSize: fit.iconSize,
    padding: const EdgeInsets.all(4.0),
    constraints: constraints,
    style: IconButton.styleFrom(
      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
    ),
  );
}

Widget _buildApp(TextScaler scaler) {
  return MediaQuery(
    data: MediaQueryData(textScaler: scaler),
    child: MaterialApp(
      theme: ThemeData(useMaterial3: true),
      home: Scaffold(
        body: Align(
          alignment: Alignment.bottomCenter,
          child: Container(
            padding: const EdgeInsets.all(_panelPaddingPortrait),
            color: Colors.black12,
            child: LayoutBuilder(
              builder: (context, constraints) {
                final fit = PlayerControlsMetrics.fit(
                  constraints.maxWidth,
                  isLandscape: false,
                );
                final buttonConstraints = BoxConstraints.tightFor(
                  width: fit.buttonSize,
                  height: fit.buttonSize,
                );
                return _row(fit, [
                  _highlighted(
                    true,
                    _ctrlButton(Icons.shuffle, fit, buttonConstraints),
                  ),
                  _highlighted(
                    true,
                    Stack(
                      alignment: Alignment.center,
                      children: [
                        _ctrlButton(Icons.repeat, fit, buttonConstraints),
                        const Positioned(
                          right: 4,
                          bottom: 4,
                          child: Icon(Icons.list, size: 10),
                        ),
                      ],
                    ),
                  ),
                  _ctrlButton(Icons.skip_previous, fit, buttonConstraints),
                  _ctrlButton(Icons.replay_10, fit, buttonConstraints),
                  SizedBox(
                    width: fit.fabSize,
                    height: fit.fabSize,
                    child: FloatingActionButton(
                      onPressed: () {},
                      child: Icon(Icons.play_arrow, size: fit.fabIconSize),
                    ),
                  ),
                  _ctrlButton(Icons.forward_10, fit, buttonConstraints),
                  _ctrlButton(Icons.skip_next, fit, buttonConstraints),
                  _highlighted(
                    true,
                    _labelButton('×3', fit, buttonConstraints),
                  ),
                  _highlighted(
                    true,
                    _labelButton('A–B', fit, buttonConstraints),
                  ),
                ]);
              },
            ),
          ),
        ),
      ),
    ),
  );
}

/// Прокручивается ли ряд (горизонтальный SingleChildScrollView в дереве).
Finder get _scrollableRow => find.byWidgetPredicate(
      (w) => w is SingleChildScrollView && w.scrollDirection == Axis.horizontal,
    );

void main() {
  // Эмулятор duopulse-e2e: 1080×2400 @ 420dpi (dpr 2.625): тот же экран,
  // на котором E2E lingotune-019 поймал «overflowed by 3.4 pixels».
  for (final scale in [1.0, 1.3, 1.5, 2.0]) {
    testWidgets('ряд кнопок не переполняется при textScale $scale',
        (tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2.625;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(_buildApp(TextScaler.linear(scale)));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull,
          reason: 'overflow ряда кнопок плеера при textScale $scale');
      // Все девять кнопок влезают — ряд статичный, прокрутка не нужна.
      expect(_scrollableRow, findsNothing);
      final screenW =
          tester.view.physicalSize.width / tester.view.devicePixelRatio;
      expect(tester.getRect(find.text('A–B')).right, lessThanOrEqualTo(screenW),
          reason: 'кнопка A–B обрезана краем экрана');
      // Кнопка плей — ровно по центру ряда (lingotune-033).
      expect(tester.getCenter(find.byType(FloatingActionButton)).dx,
          closeTo(screenW / 2, 0.5),
          reason: 'кнопка плей не по центру при textScale $scale');
    });
  }

  testWidgets('узкий экран (320dp): ряд скроллится пальцем до кнопки A–B',
      (tester) async {
    // 720×1600 @ 420dpi → 274 лог. px: минимальные размеры ряда (~316px)
    // не влезают — включается прокрутка.
    tester.view.physicalSize = const Size(720, 1600);
    tester.view.devicePixelRatio = 2.625;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(_buildApp(TextScaler.linear(1.0)));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull,
        reason: 'overflow прокручиваемого ряда');
    expect(_scrollableRow, findsOneWidget);
    // A–B — последняя кнопка ряда: до прокрутки за краем, после свайпа — под пальцем.
    expect(find.text('A–B'), findsOneWidget);
    expect(find.text('A–B').hitTestable(), findsNothing);
    await tester.drag(_scrollableRow, const Offset(-400, 0));
    await tester.pumpAndSettle();
    expect(find.text('A–B').hitTestable(), findsOneWidget);
  });

  testWidgets('ряд зеркален: кнопка плей ровно по центру (lingotune-033)',
      (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.625;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(_buildApp(TextScaler.linear(1.0)));
    await tester.pumpAndSettle();

    // Центры кнопок слева направо: loop после shuffle, «×N» перед A–B.
    final xs = [
      find.byIcon(Icons.shuffle),
      find.byIcon(Icons.repeat),
      find.byIcon(Icons.skip_previous),
      find.byIcon(Icons.replay_10),
      find.byType(FloatingActionButton),
      find.byIcon(Icons.forward_10),
      find.byIcon(Icons.skip_next),
      find.text('×3'),
      find.text('A–B'),
    ].map((f) => tester.getCenter(f).dx).toList();
    for (var i = 1; i < xs.length; i++) {
      expect(xs[i], greaterThan(xs[i - 1]), reason: 'порядок кнопок #$i');
    }
    final screenW =
        tester.view.physicalSize.width / tester.view.devicePixelRatio;
    // Кнопка плей — в центре экрана, равноудалена от крайних кнопок ряда.
    expect(xs[4], closeTo(screenW / 2, 0.5),
        reason: 'кнопка плей не по центру');
    expect(xs[4] - xs[0], closeTo(xs[8] - xs[4], 0.5));
  });

  test('fit: при 420dpi (доступно ~379px) девять кнопок влезают без прокрутки',
      () {
    final available = 1080 / 2.625 - 2 * _panelPaddingPortrait;
    final fit = PlayerControlsMetrics.fit(available, isLandscape: false);
    // Кнопок стало больше (lingotune-032) — иконки чуть уже базовых, но
    // заметно выше минимума.
    expect(fit.iconSize, lessThan(32.0));
    expect(fit.iconSize, greaterThan(PlayerControlsMetrics.minIconSize + 4));
    expect(fit.fits, isTrue);
    // Худший случай (все рамки активны) влезает с запасом на зазоры.
    expect(fit.worstCaseWidth, lessThanOrEqualTo(available));
  });

  test('fit: распространённые ширины (360dp, 393dp) — ряд статичный', () {
    for (final width in [360.0, 393.0, 412.0]) {
      final fit = PlayerControlsMetrics.fit(width - 2 * _panelPaddingPortrait,
          isLandscape: false);
      expect(fit.fits, isTrue, reason: 'ряд уехал в прокрутку при $width dp');
      expect(fit.iconSize,
          greaterThanOrEqualTo(PlayerControlsMetrics.minIconSize));
    }
  });

  test('fit: худший случай влезает от минимальной ширины ряда и выше', () {
    // Минимальный ряд: 8 кнопок по (24 + 8) + FAB 44 + рамки 16 = 316px.
    // Ниже (320dp-экран и уже) — прокрутка, см. тест выше.
    const minRow = PlayerControlsMetrics.buttonCount *
            (PlayerControlsMetrics.minIconSize +
                PlayerControlsMetrics.buttonPadding) +
        PlayerControlsMetrics.minFabSize +
        PlayerControlsMetrics.activeBorderAllowance;
    expect(minRow, 316.0);
    for (final isLandscape in [false, true]) {
      for (double w = minRow; w <= 1400; w += 0.25) {
        final fit = PlayerControlsMetrics.fit(w, isLandscape: isLandscape);
        expect(fit.fits, isTrue, reason: 'не влез при ширине $w');
        expect(fit.worstCaseWidth, lessThanOrEqualTo(w + 1e-9),
            reason: 'overflow при ширине $w (landscape=$isLandscape)');
      }
      // Уже минимума — размеры упираются в минимум и ряд скроллится.
      final narrow =
          PlayerControlsMetrics.fit(minRow - 1, isLandscape: isLandscape);
      expect(narrow.fits, isFalse);
      expect(narrow.iconSize, PlayerControlsMetrics.minIconSize);
      expect(narrow.fabSize, PlayerControlsMetrics.minFabSize);
    }
  });
}
