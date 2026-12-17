import 'package:shared_preferences/shared_preferences.dart';

/// Режим центральной области экрана плеера (lingotune-025). Кнопка в шапке
/// циклично перебирает доступные режимы: текст → эквалайзер → видео → текст.
/// «Видео» есть в цикле только у видео-уроков (всё, что imported с
/// видеоконтейнером — см. [isVideoFile]); у обычных треков цикл прежний,
/// «текст ↔ эквалайзер» (v5.10.0).
enum PlayerViewMode { lyrics, equalizer, video }

const String _kPrefKey = 'playerViewMode';

/// Ключ персиста старого двухрежимного переключателя (v5.10.0–v5.12.6):
/// при чтении режима мигрирует на [_kPrefKey], записывается только новый.
const String _kLegacyPrefKey = 'playerShowEqualizer';

/// Следующий режим цикла кнопки в шапке плеера.
///
/// [hasLyrics] — есть ли у песни текст (если нет, «текст» и «эквалайзер»
/// рендерятся одинаково — эквалайзером, поэтому в цикле оставляем только
/// «эквалайзер ↔ видео»); [isVideoSong] — видео-урок ли играет сейчас.
PlayerViewMode nextPlayerViewMode(
  PlayerViewMode current, {
  required bool hasLyrics,
  required bool isVideoSong,
}) {
  switch (current) {
    case PlayerViewMode.lyrics:
      return PlayerViewMode.equalizer;
    case PlayerViewMode.equalizer:
      return isVideoSong ? PlayerViewMode.video : PlayerViewMode.lyrics;
    case PlayerViewMode.video:
      if (!isVideoSong) return PlayerViewMode.lyrics;
      return hasLyrics ? PlayerViewMode.lyrics : PlayerViewMode.equalizer;
  }
}

/// Парсит имя режима (`.name`); неизвестное значение → [PlayerViewMode.lyrics].
PlayerViewMode playerViewModeFromName(String? name) {
  if (name == null) return PlayerViewMode.lyrics;
  for (final mode in PlayerViewMode.values) {
    if (mode.name == name) return mode;
  }
  return PlayerViewMode.lyrics;
}

/// Читает сохранённый режим с миграцией со старого bool-ключа
/// [_kLegacyPrefKey]: true → эквалайзер, false/отсутствует → текст.
PlayerViewMode loadPersistedPlayerViewMode(SharedPreferences prefs) {
  final name = prefs.getString(_kPrefKey);
  if (name != null) return playerViewModeFromName(name);
  final legacy = prefs.getBool(_kLegacyPrefKey) ?? false;
  return legacy ? PlayerViewMode.equalizer : PlayerViewMode.lyrics;
}

/// Сохраняет режим; старый bool-ключ не трогаем (миграция читает его,
/// только пока нового ключа нет — после первой записи он не используется).
Future<void> persistPlayerViewMode(
    SharedPreferences prefs, PlayerViewMode mode) {
  return prefs.setString(_kPrefKey, mode.name);
}
