import 'package:flutter_test/flutter_test.dart';
import 'package:lingotune/utils/media_extensions.dart';

void main() {
  group('isPlayableMediaFile', () {
    test('принимает прежние аудиоформаты', () {
      for (final ext in kAudioExtensions) {
        expect(isPlayableMediaFile('Song$ext'), isTrue, reason: ext);
        expect(
          isPlayableMediaFile('Song$ext'.toUpperCase()),
          isTrue,
          reason: ext,
        );
      }
    });

    test('принимает видеоформаты — их звук играет как трек', () {
      for (final ext in kVideoExtensions) {
        expect(isPlayableMediaFile('Урок 3$ext'), isTrue, reason: ext);
      }
    });

    test('отклоняет не-медиа и неподдерживаемые контейнеры', () {
      expect(isPlayableMediaFile('song.txt'), isFalse);
      expect(isPlayableMediaFile('lesson.avi'), isFalse);
      expect(isPlayableMediaFile('clip.wmv'), isFalse);
      expect(isPlayableMediaFile('notes.lrc'), isFalse);
      expect(isPlayableMediaFile('noextension'), isFalse);
      expect(isPlayableMediaFile('song.mp3.bak'), isFalse);
    });
  });

  group('isVideoFile', () {
    test('видео отличается от аудио', () {
      expect(isVideoFile('lesson.mp4'), isTrue);
      expect(isVideoFile('lesson.MKV'), isTrue);
      expect(isVideoFile('song.mp3'), isFalse);
      expect(isVideoFile('notes.lrc'), isFalse);
    });
  });

  group('stripMediaExtension', () {
    test('срезает известное расширение, сохраняя регистр', () {
      expect(stripMediaExtension('Урок 3.mp4'), 'Урок 3');
      expect(stripMediaExtension('song.MP3'), 'song');
      expect(stripMediaExtension('track.flac'), 'track');
    });

    test(
      'многоточечные имена режутся как раньше: только хвостовое расширение',
      () {
        expect(stripMediaExtension('Song.v2.mp3'), 'Song.v2');
        expect(stripMediaExtension('арабский.урок.1.mkv'), 'арабский.урок.1');
      },
    );

    test('без известного расширения имя не меняется', () {
      expect(stripMediaExtension('plain.txt'), 'plain.txt');
      expect(stripMediaExtension('noextension'), 'noextension');
    });
  });

  group('kPlayableMediaPickerExtensions', () {
    test('без точек и покрывает оба списка', () {
      expect(kPlayableMediaPickerExtensions, isNot(contains('.')));
      expect(
        kPlayableMediaPickerExtensions.length,
        kAudioExtensions.length + kVideoExtensions.length,
      );
      expect(kPlayableMediaPickerExtensions, containsAll(['mp3', 'mp4']));
    });
  });
}
