import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lingotune/widgets/video_view_widget.dart';

/// Регрессия lingotune-030: центральная «▶» поверх паузнутого видео не
/// должна перехватывать тапы — раньше голый Icon (RichText) съедал тап по
/// своему боксу (RenderParagraph.hitTestSelf → true), и тап по иконке не
/// доходил до GestureDetector'а «пауза/продолжить» под ней: пауза
/// нажималась, а play — нет.
void main() {
  testWidgets('тап по центральной «▶» проходит сквозь иконку на слой под ней',
      (tester) async {
    var taps = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Stack(
            fit: StackFit.expand,
            children: [
              GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => taps++,
              ),
              const VideoCenterPlayIcon(size: 96),
            ],
          ),
        ),
      ),
    );

    // Тап ровно в центр иконки — по глифу «▶» (tapAt, а не tap(finder):
    // под IgnorePointer иконка в hit-тест не попадает — это и есть фикс).
    final center = tester.getCenter(find.byType(VideoCenterPlayIcon));
    await tester.tapAt(center);
    await tester.pump(const Duration(milliseconds: 50));
    expect(taps, 1,
        reason: ' IgnorePointer должен пропускать тап на GestureDetector');
  });

  testWidgets('иконка не перехватывает и тапы мимо глифа (весь бокс прозрачен)',
      (tester) async {
    var taps = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Stack(
            fit: StackFit.expand,
            children: [
              GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => taps++,
              ),
              const VideoCenterPlayIcon(size: 96),
            ],
          ),
        ),
      ),
    );

    // Верхний край бокса иконки (96 лог. px от центра при size 96).
    final center = tester.getCenter(find.byType(VideoCenterPlayIcon));
    await tester.tapAt(Offset(center.dx, center.dy - 40));
    await tester.pump(const Duration(milliseconds: 50));
    expect(taps, 1);
  });

  testWidgets('без иконки тап по площади видео срабатывает как раньше',
      (tester) async {
    var taps = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => taps++,
          ),
        ),
      ),
    );

    await tester.tapAt(const Offset(50, 50));
    await tester.pump(const Duration(milliseconds: 50));
    expect(taps, 1);
  });
}
