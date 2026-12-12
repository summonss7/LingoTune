import 'package:path/path.dart' as path;

/// Аудиоформаты, поддерживавшиеся приложением изначально.
const List<String> kAudioExtensions = ['.mp3', '.wav', '.m4a', '.ogg', '.flac'];

/// Видеоконтейнеры, которые плеер (ExoPlayer внутри just_audio) открывает
/// как «только звук»: без видеоповерхности рендерится лишь аудиодорожка,
/// поэтому уроки-видео слушаются как обычные треки (lingotune-023).
/// Список ограничен контейнерами, которые читает ExoPlayer: AVI/WMV он
/// не поддерживает — их не импортируем, чтобы не плодить нерабочие записи.
const List<String> kVideoExtensions = [
  '.mp4', // MP4-семейство
  '.m4v',
  '.mov',
  '.mkv', // Matroska-семейство
  '.webm',
  '.3gp', // 3GPP
  '.3g2',
  '.ts', // MPEG-TS
  '.mts',
  '.m2ts',
  '.flv',
];

/// Все расширения, которые можно добавлять в плейлисты как треки:
/// аудио + видеоконтейнеры (их звук).
final List<String> kPlayableMediaExtensions = [
  ...kAudioExtensions,
  ...kVideoExtensions,
];

final RegExp _knownExtensionPattern = RegExp(
  '(?:${kPlayableMediaExtensions.map(RegExp.escape).join('|')})\$',
  caseSensitive: false,
);

/// Файл с аудио- или видео-расширением — кандидат в треки плейлиста.
bool isPlayableMediaFile(String filePath) =>
    kPlayableMediaExtensions.contains(path.extension(filePath).toLowerCase());

/// Видеофайл: в плейлист идёт только его аудиодорожка.
bool isVideoFile(String filePath) =>
    kVideoExtensions.contains(path.extension(filePath).toLowerCase());

/// Убирает известное аудио/видео расширение из имени файла:
/// «Урок 3.mp4» → «Урок 3», «Song.v2.mp3» → «Song.v2».
String stripMediaExtension(String fileName) =>
    fileName.replaceAll(_knownExtensionPattern, '');

/// Расширения без точек для FilePicker с FileType.custom —
/// FileType.audio не показывает видеофайлы в системном диалоге.
final List<String> kPlayableMediaPickerExtensions = kPlayableMediaExtensions
    .map((e) => e.substring(1))
    .toList();
