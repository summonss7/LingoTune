/// Информация о приложении LingoTune
/// Централизованный класс для управления данными о приложении

class AppInfo {
  static const String appName = 'LingoTune';
  static const String packageName = 'com.lingotune.app';
  static const String version = '5.12.16';

  static const String versionCode = '260';
  static const String developerName = 'Z.AI GLM & Цимбалов Артем';
  static const String developerEmail = 'support@lingotune.com';
  static const String website = 'https://lingotune.app';
  static const String privacyPolicyUrl = 'https://lingotune.app/privacy';

  static const String appDescription =
      'Learn languages through music with synchronized lyrics. '
      'Study your favorite songs while seeing the original lyrics and translations in real-time. '
      'Perfect for language learners and music lovers!';

  static const String longDescription =
      'LingoTune is an innovative language learning application that helps you master new languages through music. '
      'With synchronized song lyrics displaying original text alongside translations, you can understand the meaning behind the words while enjoying your favorite tracks. '
      'Features include audio playback, automatic line highlighting, translation support, and more. '
      'Start learning languages the fun way today!';

  static const List<String> features = [
    '🌐 Playlists screen: menu, sorting and empty state localized (11 languages)',
    '🎬 Tap the ▶ overlay on paused video to resume playback',
    '🎵 Play your favorite songs',
    '📝 View synchronized lyrics in real-time',
    '🌍 Multiple translation languages support',
    '📊 Line-by-line text and translations',
    '⏱️ Accurate timing with LRC files',
    '🎯 Highlight current and next lines',
    '✏️ Edit translations in app',
    '📝 Edit timestamps manually',
    '🌐 Multi-language app interface',
    '🎤 Transcription support',
    '⚡ Batch lyrics generator',
    '🔍 Search lyrics from online databases',
    '🤖 AI-powered translation (DeepSeek)',
    '💾 Export and import settings',
    '📦 Backup your song library',
    '🚗 Car detection via microphone (safety for runners)',
    '🎚️ Per-song study settings (speed, order, speech rate, speech volume)',
    '🎯 Car detector calibration (record your own sound samples)',
    '🗣️ Offline neural TTS (sherpa_onnx VITS, stable on Chinese ROMs)',
    '🔊 TTS speech volume boost up to 3.0x (peak-normalized)',
    '📞 Auto-pause on incoming call (song + study TTS), smart resume after (respects manual pause & idle state)',
    '🔇 Pause on headphone unplug (native detector, immune to audio-focus loss)',
    '🔊 Study TTS survives phone calls (session reactivation + hang watchdog)',
    '🎯 Overlay translation synced with line highlight (no more lost lines)',
    '📐 Highlight timing correction for VBR MP3 (wall-clock interpolation)',
    '❤ Favorites playlist + play-favorites-only loop mode',
    '🎨 Custom line colors (original & translation): presets + per-type palette',
    '🖍️ Custom highlight color for the active (currently playing) line + clearly visible dark-glass default on the Amethyst theme',
    '⏱️ TTS translation timing offset (speak earlier/later than the lyric timestamp)',
    '🔧 Fix: lyric highlight no longer switches early after manual re-timestamping (corrector heals phantom lead, marks share the highlight time base)',
    '🔧 Fix: study-mode voice recovers by itself after a notification sound (cooldown + retry instead of silence till song end)',
    '🔧 Fix: playback reliably resumes after a phone call (stale interruption echo ignored, second resume-kick round, no next-song jump mid-call)',
    '🔀 Play/pause button is now a pure transport control — voice mode is toggled by its own top button (on/off in any state)',
    '🔧 Fix: pause actually pauses in voice mode — lock-screen/notification/mini-player pause no longer gets overridden by auto-recovery (kick loop, watchdogs)',
    '🔊 Turning voice mode OFF no longer pauses the song (overlay keeps playing, transport untouched)',
    '🔀 Shuffle + "all playlists" now draws almost every song from the whole library across all folders (no folder runs, no repeats per cycle)',
    '🔧 Fix: next song now starts by itself after a rejected call or a message notification (stuck-pause self-healing instead of manual pause+play)',
    '🗣️ Fix: voice translation recovers after a call/notification even when the system TTS service hangs (timed-out engine calls)',
    '💜 New "Amethyst" theme: purple gradient design — one full-screen gradient, darker gradient cards, transparent app bars (light = vivid purple, dark = deep purple-black)',
    '🎨 Inactive lyric lines, transcripts and the About screen now follow the theme colors (readable in dark mode and on the gradient)',
    '🔧 Fix: app kept in memory for a long time no longer glitches on next listen (stale TTS connection rebuilt, stuck call-pause cleared before play)',
    '🔧 Fix: stuck notification-beep pause heals even without phone permission (AudioManager audio-mode check) and no longer kills the voice on the next song',
    '🔁 Fix: repeat-one mode reliably restarts the finished song (completion watchdog + full-reload fallback; play button on a finished song replays it instead of silence)',
    '✏️ Rename playlists — from the card menu in the playlist list or inside an open playlist',
    '🎚️ Animated equalizer on the player screen when the song has no lyrics (was an empty screen)',
    '📊 Equalizer dances to the REAL music: native spectrum analysis (rhythm, beat, volume) with glowing beat pulses and falling peak caps',
    '🎚️ Equalizer button on the player header — switch lyrics ↔ visualizer on any song (when you are tired of reading)',
    '⬆️ In-app auto-update: checks the family Aila update center on every app open (at most once an hour), shows what\'s new, downloads the APK and starts the install',
    '🔗 Custom update source: any manifest URL (JSON with version + APK link) instead of the default channel',
    '🛡️ GitHub Releases stays as an automatic backup channel; downloaded APKs are verified by sha256',
    '✓ Explicit "you have the latest version" confirmation on every update check',
    '🔁 A–B section repeat: mark start and end on the player bar and loop just that part of the song (highlighted on the progress bar)',
    '🕒 Track time stamps now show hours for long audio (HH:MM:SS.mss) — meditations and mixes over 1 hour no longer read "minutes over 60"',
    '🛠️ Fix: player button row no longer overflows the screen edge on 420dpi displays',
    '🎼 Line highlight and auto-scroll follow the real playback position — the playing song is found in every list',
    '🔐 Permission requests deduplicated (one dialog instead of a pile); bottom navigation sizes itself to any screen',
    '🆕 "New" sorting in playlists is now truly by when YOU added the song to the playlist — tracks added today always come first',
    '🎬 Video lessons play as audio: point a playlist folder at your videos (MP4, MKV, WEBM, MOV, 3GP, TS, FLV) and listen to their sound tracks like songs',
    '📺 "Watch video" mode: the header button cycles lyrics → equalizer → video — the video lesson plays in a small window, and rotating the phone to landscape opens it fullscreen automatically',
    '↔️ Player header no longer overflows: all buttons get equal compact sizes, the language pill shrinks gracefully, and on very large fonts the whole strip can be dragged with a finger',
    '🔧 Fix: video lessons no longer pause after ~1 second in "watch video" mode (the shadow video decoder was stealing audio focus from the main player)',
    '⬆️ Auto-update is now truly automatic: rechecks on every app open and every return to the app, downloads with progress and installs via the system PackageInstaller; afterwards the app reopens by itself (or by a one-tap "open" notification where the system blocks auto-restart); one-time system permission to install from this source',
    '🎬 Fix: "watch video" mode no longer stutters while the sound stays smooth — the player no longer decodes the same video twice, and the picture now glides to keep up with the sound instead of freezing into place with seeks',
    '👉 Swipe left/right in the player = next/previous track (video, lyrics, full screen)',
    '🗂️ Nested playlists: drag a playlist onto another to build a tree, collapse/expand branches, play a whole section',
    '🔢 Playlist folders show the total song count of the whole branch (own + nested, no duplicates)',
    '🔁 Listen count «×N» (next to A–B): play each track 2–5 times in a row before moving on — and the player button row now scrolls sideways with a finger on narrow screens instead of shrinking',
    '▶️ Play button dead-centre in the player bar: shuffle, repeat, previous track and back 10s on the left; forward 10s, next track, «×N» and A–B on the right',
  ];

  static const List<String> supportedLanguages = [
    'English',
    'Russian',
    'Romanian',
    'French',
    'German',
    'Spanish',
    'Italian',
    'Portuguese',
    'Chinese',
    'Arabic',
    'Ukrainian',
    'Japanese',
    'Korean',
  ];

  static const List<String> audioFormats = [
    'MP3',
    'WAV',
    'M4A',
    'OGG',
    'FLAC',
    'MP4 (audio)',
    'MKV (audio)',
    'WEBM (audio)',
  ];

  static const List<String> fileFormats = [
    'LRC (Lyrics)',
    'JSON (Translations)',
  ];

  static String getFullName() {
    return '$appName v$version';
  }

  static Map<String, dynamic> toMap() {
    return {
      'appName': appName,
      'packageName': packageName,
      'version': version,
      'versionCode': versionCode,
      'developerName': developerName,
      'developerEmail': developerEmail,
      'website': website,
      'privacyPolicyUrl': privacyPolicyUrl,
      'appDescription': appDescription,
      'longDescription': longDescription,
      'features': features,
      'supportedLanguages': supportedLanguages,
      'audioFormats': audioFormats,
      'fileFormats': fileFormats,
    };
  }
}
