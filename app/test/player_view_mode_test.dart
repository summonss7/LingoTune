import 'package:flutter_test/flutter_test.dart';
import 'package:lingotune/utils/player_view_mode.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group('nextPlayerViewMode', () {
    test('видео-урок с текстом: полный цикл текст → эквалайзер → видео → текст',
        () {
      expect(
        nextPlayerViewMode(PlayerViewMode.lyrics,
            hasLyrics: true, isVideoSong: true),
        PlayerViewMode.equalizer,
      );
      expect(
        nextPlayerViewMode(PlayerViewMode.equalizer,
            hasLyrics: true, isVideoSong: true),
        PlayerViewMode.video,
      );
      expect(
        nextPlayerViewMode(PlayerViewMode.video,
            hasLyrics: true, isVideoSong: true),
        PlayerViewMode.lyrics,
      );
    });

    test(
        'видео-урок без текста: цикл эквалайзер ↔ видео '
        '(текст и так рендерится эквалайзером)', () {
      expect(
        nextPlayerViewMode(PlayerViewMode.lyrics,
            hasLyrics: false, isVideoSong: true),
        PlayerViewMode.equalizer,
      );
      expect(
        nextPlayerViewMode(PlayerViewMode.equalizer,
            hasLyrics: false, isVideoSong: true),
        PlayerViewMode.video,
      );
      expect(
        nextPlayerViewMode(PlayerViewMode.video,
            hasLyrics: false, isVideoSong: true),
        PlayerViewMode.equalizer,
      );
    });

    test('обычный трек: прежний цикл текст ↔ эквалайзер, видео в цикле нет',
        () {
      expect(
        nextPlayerViewMode(PlayerViewMode.lyrics,
            hasLyrics: true, isVideoSong: false),
        PlayerViewMode.equalizer,
      );
      expect(
        nextPlayerViewMode(PlayerViewMode.equalizer,
            hasLyrics: true, isVideoSong: false),
        PlayerViewMode.lyrics,
      );
      // Даже если персистом сохранилось «видео» (следующая песня — не видео).
      expect(
        nextPlayerViewMode(PlayerViewMode.video,
            hasLyrics: true, isVideoSong: false),
        PlayerViewMode.lyrics,
      );
    });
  });

  group('playerViewModeFromName', () {
    test('имя ↔ значение', () {
      for (final mode in PlayerViewMode.values) {
        expect(playerViewModeFromName(mode.name), mode);
      }
    });

    test('мусор и null → текст', () {
      expect(playerViewModeFromName(null), PlayerViewMode.lyrics);
      expect(playerViewModeFromName(''), PlayerViewMode.lyrics);
      expect(playerViewModeFromName('karaoke'), PlayerViewMode.lyrics);
    });
  });

  group('персист и миграция с playerShowEqualizer', () {
    setUp(() => SharedPreferences.setMockInitialValues(<String, Object>{}));

    test('свежая установка → текст', () async {
      final prefs = await SharedPreferences.getInstance();
      expect(
        loadPersistedPlayerViewMode(prefs),
        PlayerViewMode.lyrics,
      );
    });

    test('старый bool-ключ true → эквалайзер (v5.10.0–v5.12.6)', () async {
      SharedPreferences.setMockInitialValues(<String, Object>{
        'playerShowEqualizer': true,
      });
      final prefs = await SharedPreferences.getInstance();
      expect(
        loadPersistedPlayerViewMode(prefs),
        PlayerViewMode.equalizer,
      );
    });

    test('новый ключ сильнее старого', () async {
      SharedPreferences.setMockInitialValues(<String, Object>{
        'playerShowEqualizer': true,
        'playerViewMode': 'video',
      });
      final prefs = await SharedPreferences.getInstance();
      expect(
        loadPersistedPlayerViewMode(prefs),
        PlayerViewMode.video,
      );
    });

    test('запись и чтение round-trip', () async {
      final prefs = await SharedPreferences.getInstance();
      await persistPlayerViewMode(prefs, PlayerViewMode.video);
      expect(prefs.getString('playerViewMode'), 'video');
      expect(
        loadPersistedPlayerViewMode(prefs),
        PlayerViewMode.video,
      );
      // Старый bool-ключ не затирается — миграция читает его только
      // пока нового ключа нет.
      expect(prefs.getBool('playerShowEqualizer'), isNull);
    });
  });
}
