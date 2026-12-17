import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// Зеркало шапки плеера с пилюлей языка (lingotune-025).
///
/// Жалоба Артёма: после добавления значка визуализации верхнее меню
/// плеера не влезало в ширину экрана, а «логотип языка выходил за границу»
/// — на крупном системном шрифте (жена, font_scale 2.0) пилюля распирала
/// ряд кнопок. Новая схема (player_screen.dart, _buildAppBarContent):
/// ширина пилюли измеряется TextPainter'ом по масштабу
/// min(пользовательский, 1.3); если остатка на кнопки хватает —
/// Spacer-режим, пилюля справа; если нет — вся полоса шапки едет в
/// SingleChildScrollView (просьба «двигать пальцем»), пилюля целиком.
///
/// Тест воспроизводит ОБЕ ветки и проверяет главное: ни одного
/// RenderFlex overflow, скролл-ветка включается именно тогда, когда
/// места не хватает, и доводит пилюлю до полной видимости.

const _screenLogicalWidth = 411.43; // 1080px @ 420dpi (dpr 2.625)
const _leadingWidth = 40.0;
const _gapWithPill = 12.0;

Widget _pill({required String name, bool showBadge = true}) {
  return Container(
    padding: const EdgeInsets.symmetric(horizontal: 4.0),
    decoration: BoxDecoration(
      color: Colors.deepPurple.shade100,
      borderRadius: BorderRadius.circular(20),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (showBadge) ...[
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
            decoration: BoxDecoration(
              color: Colors.deepPurple,
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Text('5',
                style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold)),
          ),
          const SizedBox(width: 4),
        ],
        Text('🇩🇪', style: const TextStyle(fontSize: 16)),
        const SizedBox(width: 4),
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 240),
          child: Text(
            name,
            overflow: TextOverflow.ellipsis,
            maxLines: 1,
            style: const TextStyle(fontSize: 14),
          ),
        ),
        const Icon(Icons.arrow_drop_down, size: 20),
      ],
    ),
  );
}

IconButton _headerButton() {
  return IconButton(
    icon: const Icon(Icons.settings),
    onPressed: () {},
    iconSize: 24,
    padding: EdgeInsets.zero,
    constraints: const BoxConstraints.tightFor(width: 34, height: 34),
  );
}

Widget _buildApp(Widget header, TextScaler scaler) {
  return MaterialApp(
    theme: ThemeData(useMaterial3: true),
    home: MediaQuery(
      data: MediaQueryData(textScaler: scaler),
      child: Scaffold(
        appBar: AppBar(
          titleSpacing: 0,
          leadingWidth: _leadingWidth,
          title: header,
        ),
      ),
    ),
  );
}

/// Ширина текста в пикселях — та же схема, что _measureText в
/// player_screen.dart (TextPainter + заданный масштаб).
double _measureText(String text, TextStyle style, TextScaler scaler) {
  final painter = TextPainter(
    text: TextSpan(text: text, style: style),
    textScaler: scaler,
    textDirection: TextDirection.ltr,
  )..layout();
  return painter.width;
}

/// Ширина пилюли при масштабе [scaler] — упрощённое зеркало
/// _measureLangPicker: паддинги + бейдж + эмодзи + имя + стрелка.
double _measurePillWidth(TextScaler scaler, String name,
    {bool showBadge = true}) {
  return 8.0 + // паддинги контейнера
      4.0 + // DropdownButton padding
      (showBadge
          ? _measureText(
                  '5',
                  const TextStyle(fontSize: 11, fontWeight: FontWeight.bold),
                  scaler) +
              12.0 + // паддинги бейджа
              4.0 // зазор после бейджа
          : 0.0) +
      _measureText('🇩🇪', const TextStyle(fontSize: 16), scaler) +
      4.0 +
      _measureText(name, const TextStyle(fontSize: 14), scaler) +
      20.0; // стрелка
}

void main() {
  testWidgets('Spacer-режим (текст 1.0): кнопки + пилюля справа без overflow',
      (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio =
        420 / 160; // 420dpi → dpr 2.625, как на эмуляторе
    addTearDown(tester.view.reset);

    final pillW =
        _measurePillWidth(TextScaler.noScaling, 'En', showBadge: false);
    final bsFit =
        (_screenLogicalWidth - _leadingWidth - _gapWithPill - pillW - 4.0) / 7;
    expect(bsFit >= 35.0, isTrue,
        reason: 'при обычном шрифте всё влезает — Spacer-режим '
            '(pillW=$pillW, bsFit=$bsFit)');

    await tester.pumpWidget(_buildApp(
      Row(
        children: [
          for (var i = 0; i < 7; i++)
            SizedBox(width: 34, height: 34, child: _headerButton()),
          const Spacer(),
          ConstrainedBox(
            // В реальной шапке запас +8 идёт сверху; здесь важна сама
            // раскладка «кнопки + Spacer + пилюля», поэтому пилюля
            // свободной ширины (имя короткое — уже некуда эллипсировать).
            constraints: const BoxConstraints(maxWidth: 240),
            child: _pill(name: 'En', showBadge: false),
          ),
        ],
      ),
      TextScaler.noScaling,
    ));

    expect(tester.takeException(), isNull);
  });

  testWidgets(
      'Скролл-режим (textScale 2.0): пилюля целиком, полоса шапки едет пальцем, без overflow',
      (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio =
        420 / 160; // 420dpi → dpr 2.625, как на эмуляторе
    addTearDown(tester.view.reset);

    // Расчёт из _buildAppBarContent: масштаб Spacer-режима =
    // min(пользовательский 2.0, 1.3).
    final pillW = _measurePillWidth(const TextScaler.linear(1.3), 'Немецкий');
    final bsFit =
        (_screenLogicalWidth - _leadingWidth - _gapWithPill - pillW - 4.0) / 7;
    expect(bsFit < 35.0, isTrue,
        reason: 'крупный шрифт: места на кнопки не хватает — должна '
            'включиться скролл-ветка (pillW=$pillW, bsFit=$bsFit)');

    await tester.pumpWidget(_buildApp(
      SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (var i = 0; i < 7; i++)
              SizedBox(width: 34, height: 34, child: _headerButton()),
            const SizedBox(width: _gapWithPill),
            _pill(name: 'Немецкий'),
            const SizedBox(width: 4),
          ],
        ),
      ),
      const TextScaler.linear(2.0),
    ));

    expect(tester.takeException(), isNull);

    // Пилюля в скролл-режиме уходит за правый край (имя не влезает в
    // вьюпорт) — жест пальцем доводит её до полной видимости.
    final name = find.text('Немецкий');
    expect(tester.getTopRight(name).dx, greaterThan(_screenLogicalWidth));
    await tester.drag(
        find.byType(SingleChildScrollView), const Offset(-500, 0));
    await tester.pump();
    expect(tester.takeException(), isNull);
    expect(tester.getTopRight(name).dx, lessThanOrEqualTo(_screenLogicalWidth));
  });
}
