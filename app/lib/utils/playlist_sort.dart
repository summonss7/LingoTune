import '../models/song.dart';

/// Дата строки для сортировки плейлиста «по дате»: момент добавления песни
/// в ЭТОТ плейлист (playlist_songs.addedAt), а не в библиотеку (lingotune-021).
/// Песня, лежащая в библиотеке давно и добавленная в плейлист сегодня,
/// должна стоять выше при сортировке «Новые». Нет даты связи (старые данные,
/// список не из плейлиста) — откатываемся на дату песни.
DateTime playlistSortDate(Song song) => song.playlistAddedAt ?? song.createdAt;

/// Режимы сортировки песен в плейлисте. Совпадают со значениями меню
/// сортировки PlaylistSongsScreen (SharedPreferences playlistSortBy_*).
const kPlaylistSortDefault = 'default';
const kPlaylistSortAlphabeticalAsc = 'alphabetical_asc';
const kPlaylistSortAlphabeticalDesc = 'alphabetical_desc';
const kPlaylistSortDateAsc = 'date_asc';
const kPlaylistSortDateDesc = 'date_desc';

/// Сортирует список песен плейлиста по выбранному режиму.
///
/// List.sort в Dart нестабильный: у импорта пачкой даты совпадают до
/// миллисекунд, и равные строки перемешивались произвольно — тай-брейком
/// служит исходный порядок списка (position из БД), порядок равных всегда
/// детерминирован.
void sortPlaylistSongs(List<Song> songs, String sortBy) {
  final baseIndex = <String, int>{};
  for (var i = 0; i < songs.length; i++) {
    baseIndex[songs[i].id] = i;
  }

  int tieBreak(Song a, Song b) =>
      (baseIndex[a.id] ?? 0).compareTo(baseIndex[b.id] ?? 0);

  switch (sortBy) {
    case kPlaylistSortAlphabeticalAsc:
      songs.sort((a, b) {
        final cmp =
            a.title.toLowerCase().compareTo(b.title.toLowerCase());
        return cmp != 0 ? cmp : tieBreak(a, b);
      });
      break;
    case kPlaylistSortAlphabeticalDesc:
      songs.sort((a, b) {
        final cmp =
            b.title.toLowerCase().compareTo(a.title.toLowerCase());
        return cmp != 0 ? cmp : tieBreak(a, b);
      });
      break;
    case kPlaylistSortDateAsc:
      songs.sort((a, b) {
        final cmp = playlistSortDate(a).compareTo(playlistSortDate(b));
        return cmp != 0 ? cmp : tieBreak(a, b);
      });
      break;
    case kPlaylistSortDateDesc:
      songs.sort((a, b) {
        final cmp = playlistSortDate(b).compareTo(playlistSortDate(a));
        return cmp != 0 ? cmp : tieBreak(a, b);
      });
      break;
    case kPlaylistSortDefault:
    default:
      break;
  }
}
