import 'package:flutter_test/flutter_test.dart';
import 'package:lingotune/models/song.dart';
import 'package:lingotune/utils/playlist_sort.dart';

Song _song(
  String id,
  String title, {
  DateTime? createdAt,
  DateTime? playlistAddedAt,
}) {
  return Song(
    id: id,
    title: title,
    artist: 'Test',
    audioPath: '/music/$id.mp3',
    createdAt: createdAt ?? DateTime(2020, 1, 1),
    playlistAddedAt: playlistAddedAt,
  );
}

void main() {
  group('playlist_sort: сортировка «Новые» в плейлисте (lingotune-021)', () {
    test('песня, добавленная в плейлист сегодня, стоит выше старых добавлений',
        () {
      // Сценарий из карточки: файл закинули сегодня, а выше него стоят
      // какие-то песни. Дата песни в библиотеке роли не играет — важна
      // дата добавления в плейлист.
      final oldInLibraryButAddedToday = _song(
        'a',
        'Added today',
        createdAt: DateTime(2024, 1, 1), // в библиотеке давно
        playlistAddedAt: DateTime(2026, 12, 10, 15),
      );
      final newerLibraryButOlderPlaylistLink = _song(
        'b',
        'Added last month',
        createdAt: DateTime(2026, 12, 1),
        playlistAddedAt: DateTime(2026, 11, 5),
      );

      final songs = [
        newerLibraryButOlderPlaylistLink,
        oldInLibraryButAddedToday,
      ];
      sortPlaylistSongs(songs, 'date_desc');

      expect(songs.first.id, 'a',
          reason: 'добавленная сегодня песня должна быть наверху');
    });

    test('без даты связи сортировка откатывается на createdAt', () {
      final songs = [
        _song('old', 'Old', createdAt: DateTime(2026, 1, 1)),
        _song('new', 'New', createdAt: DateTime(2026, 6, 1)),
      ];
      sortPlaylistSongs(songs, 'date_desc');
      expect(songs.first.id, 'new');

      sortPlaylistSongs(songs, 'date_asc');
      expect(songs.first.id, 'old');
    });

    test('равные даты не перемешивают список (тай-брейк по исходному порядку)',
        () {
      final stamp = DateTime(2026, 12, 10, 12);
      final songs = [
        _song('1', 'One', playlistAddedAt: stamp),
        _song('2', 'Two', playlistAddedAt: stamp),
        _song('3', 'Three', playlistAddedAt: stamp),
        _song('4', 'Four', playlistAddedAt: stamp),
      ];
      sortPlaylistSongs(songs, 'date_desc');
      expect(songs.map((s) => s.id).toList(), ['1', '2', '3', '4']);
    });

    test('date_asc — от старых к новым', () {
      final songs = [
        _song('mid', 'M', playlistAddedAt: DateTime(2026, 6, 1)),
        _song('new', 'N', playlistAddedAt: DateTime(2026, 12, 1)),
        _song('old', 'O', playlistAddedAt: DateTime(2026, 1, 1)),
      ];
      sortPlaylistSongs(songs, 'date_asc');
      expect(songs.map((s) => s.id).toList(), ['old', 'mid', 'new']);
    });

    test('алфавитная сортировка сохраняется, равные названия не перемешиваются',
        () {
      final songs = [
        _song('1', 'Beta'),
        _song('2', 'Alpha'),
        _song('3', 'beta'), // тот же ключ после lowerCase — тай-брейк
        _song('4', 'Alpha'),
      ];
      sortPlaylistSongs(songs, 'alphabetical_asc');
      expect(songs.map((s) => s.title).toList(),
          ['Alpha', 'Alpha', 'Beta', 'beta']);
      expect(songs.map((s) => s.id).toList(), ['2', '4', '1', '3']);

      // Тай-брейк считается от порядка на момент вызова: после asc-сортировки
      // равные названия сохраняют свой относительный порядок.
      sortPlaylistSongs(songs, 'alphabetical_desc');
      expect(songs.map((s) => s.title).toList(),
          ['Beta', 'beta', 'Alpha', 'Alpha']);
    });

    test('default не трогает порядок', () {
      final songs = [
        _song('2', 'Two', playlistAddedAt: DateTime(2026, 12, 1)),
        _song('1', 'One', playlistAddedAt: DateTime(2026, 1, 1)),
      ];
      sortPlaylistSongs(songs, 'default');
      expect(songs.map((s) => s.id).toList(), ['2', '1']);
    });
  });

  group('Song.playlistAddedAt (lingotune-021)', () {
    test('copyWith переносит дату добавления в плейлист', () {
      final added = DateTime(2026, 12, 10, 15);
      final song = _song('a', 'A', playlistAddedAt: added);
      final copy = song.copyWith(title: 'B');
      expect(copy.playlistAddedAt, added);
      expect(copy.title, 'B');
    });

    test('toJson не пишет playlistAddedAt — это свойство связи, не таблицы songs',
        () {
      final song = _song('a', 'A', playlistAddedAt: DateTime(2026, 12, 10));
      expect(song.toJson().containsKey('playlistAddedAt'), isFalse);
    });

    test('fromJson читает playlistAddedAt, если он есть', () {
      final json = songJsonFixture();
      final song = Song.fromJson({
        ...json,
        'playlistAddedAt': '2026-12-10T15:00:00.000',
      });
      expect(song.playlistAddedAt, DateTime(2026, 12, 10, 15));
    });
  });
}

Map<String, dynamic> songJsonFixture() {
  return {
    'id': 'a',
    'title': 'A',
    'artist': 'Test',
    'audioPath': '/music/a.mp3',
    'createdAt': '2026-01-01T00:00:00.000',
  };
}
