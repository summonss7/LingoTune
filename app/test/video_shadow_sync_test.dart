import 'package:flutter_test/flutter_test.dart';
import 'package:lingotune/services/video_shadow_service.dart';

/// Математика мягкой синхронизации теневого видео-плеера (lingotune-027):
/// жёсткий seek — только при крупном расхождении, мелкое сводится скоростью.
void main() {
  group('VideoShadowService: мягкая догонялка скоростью', () {
    test('нулевое и мелкое расхождение — базовая скорость без поправки', () {
      expect(VideoShadowService.playbackSpeedFor(1.0, Duration.zero), 1.0);
      expect(
        VideoShadowService.playbackSpeedFor(
            1.0, const Duration(milliseconds: 10)),
        1.0,
      );
      expect(VideoShadowService.playbackSpeedFor(0.75, Duration.zero), 0.75);
    });

    test('отстающее видео ускоряется пропорционально отставанию', () {
      // 100 мс расхождения / окно 2 с = +5%.
      expect(
        VideoShadowService.playbackSpeedFor(
            1.0, const Duration(milliseconds: 100)),
        closeTo(1.05, 0.0001),
      );
      // База — скорость главного (study-режим), поправка поверх неё.
      expect(
        VideoShadowService.playbackSpeedFor(
            0.75, const Duration(milliseconds: 100)),
        closeTo(0.7875, 0.0001),
      );
    });

    test('опережающее видео притормаживает', () {
      expect(
        VideoShadowService.playbackSpeedFor(
            1.0, const Duration(milliseconds: -100)),
        closeTo(0.95, 0.0001),
      );
    });

    test('поправка ограничена maxSlew', () {
      expect(
        VideoShadowService.playbackSpeedFor(1.0, const Duration(seconds: 2)),
        closeTo(1.10, 0.0001),
      );
      expect(
        VideoShadowService.playbackSpeedFor(1.0, const Duration(seconds: -5)),
        closeTo(0.90, 0.0001),
      );
    });
  });

  group('VideoShadowService: жёсткий seek — только за порогом', () {
    test('мелкое и среднее расхождение обходимся без seek', () {
      expect(
        VideoShadowService.needsHardSeek(const Duration(milliseconds: 200)),
        isFalse,
      );
      expect(
        VideoShadowService.needsHardSeek(const Duration(milliseconds: -800)),
        isFalse,
      );
      expect(
        VideoShadowService.needsHardSeek(const Duration(milliseconds: 1200)),
        isFalse,
      );
    });

    test('перемотка и рестарт цикла — жёсткий seek', () {
      expect(
        VideoShadowService.needsHardSeek(const Duration(milliseconds: 1201)),
        isTrue,
      );
      expect(
        VideoShadowService.needsHardSeek(const Duration(seconds: -3)),
        isTrue,
      );
      expect(
        VideoShadowService.needsHardSeek(const Duration(seconds: 30)),
        isTrue,
      );
    });
  });

  test('clampDuration не отдаёт отрицательных позиций', () {
    expect(clampDuration(const Duration(milliseconds: -50)), Duration.zero);
    expect(
        clampDuration(const Duration(seconds: 5)), const Duration(seconds: 5));
  });
}
