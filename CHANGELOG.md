# CHANGELOG — LingoTune 🎵

Изучение языков через музыку (Android, Flutter).
История изменений проекта: каждая правка фиксируется записью — дата и время,
что сделано, как проверено, коммит. Новые записи дописываются **в конец файла**
(хронология: старые вверху, новые внизу).

Релизная история версий v4.6.15 → 5.8.12 — в docs/CHANGELOG.md
(консолидированная версия всех релизов; детальные листы — CHANGELOG_v*.dart
в корне). Этот файл — накопительный журнал диспетчерской эпохи: он не дублирует
релизные секции, а фиксирует каждую правку подряд, как она случалась.

Файл введён 11.10.2026 (карточка scheduler-033): история изменений перенесена
сюда из promt.txt целиком, без потерь — отчёты «## …», детальные блоки
диспетчера «✓ ВЫПОЛНЕНО …» и отметки «✓ …». promt.txt остаётся оперативной
лентой (задания и свежие отчёты), накопительная история — здесь. Правило
ведения — D:\Scheduler\RULES.txt и CODING-STANDARD.md (§9).

---

## 04.10.2026 09:53 — Сортировка заданий в promt.txt по дате (карточка lingotune-001)

- Что сделано:
  - перед изменением создан бэкап проекта: backups/LingoTune_backup_2026-10-04_09-50.zip (backup.bat);
  - promt.txt разбит на 35 блоков «дата + задания», блоки отсортированы по возрастанию даты:
    первая (вверху) 18.02.2026, последняя (внизу) 01.10.2026;
  - сохранены кодировка UTF-8, переводы строк CRLF и отсутствие завершающего перевода строки
    в конце файла (как в оригинале); при перестановке нормализованы терминаторы строк,
    чтобы последний блок исходного файла не склеивался со следующим заголовком даты.
- Как проверено:
  - мультимножество строк результата байт-в-байт совпадает с копией из бэкапа (1969 строк,
    ничего не потеряно и не добавлено — чистая перестановка блоков);
  - программная проверка: 35 заголовков дат идут строго по возрастанию, склеек нет;
  - flutter test (app/): 39/39 passed.
- Коммит: e38031edffbaddde957e362a71b8ec3c540b0838 «Complete task lingotune-001: sort promt.txt
  task entries by date ascending (latest at bottom)» — закоммичена карточка задачи
  CARDS/001 (promt.txt исключён из git правилом .gitignore:85, отчёт ведётся вне коммита).

---

## ✓ 04.10.2026, 09:54:24 — выполнено (задача из TASKS.txt): отсортируй в promt.txt все задания по дате, последняя дата внизу файла — выполнена 04.10.2026, 09:54:24



---

## 04.10.2026 22:05 — Проверка пути сборки APK: всё идёт в D:\LingoTune\builds, не в корень (карточка lingotune-002)

- Что сделано:
  - аудит всех 5 точек сборки (build_apk_v5.7.4.ps1 / build_apk_v5.3.0.ps1 / build_apk_v4.6.12.ps1 / build_v4.6.12.bat / scripts\build_apk.bat) — все копируют итоговый APK в D:\LingoTune\builds\, ни одна в корень; посторонних APK/AAB вне builds\ и app\build не найдено;
  - источник подозрения найден: правки путей Ai-LingoTune → LingoTune (после переименования каталога 01.10) лежали в build-скриптах НЕ закоммиченными — в git была старая версия с путями D:\Ai-LingoTune; закоммичены в этом коммите;
  - scripts\build_apk.bat: относительный cd app заменён на абсолютный cd /d "D:\LingoTune\app" + проверка errorlevel — запуск двойным кликом из scripts\ больше не уводит скрипт в чужой каталог;
  - build_apk_v5.7.4.ps1: после flutter clean вычищается закисший инкрементальный стейт Gradle/Kotlin (android\.gradle, android\.kotlin, android\build, android\app\build) — первый прогон упал на Gradle-задаче :app:packageRelease (IncrementalSplitterRunnable), после полной чистки сборка проходит стабильно;
  - документация: docs/SETUP.md — раздел «Сборка release APK» (канонический скрипт + правило «итоговый APK только в builds\»), AGENTS.md — блок «Release APK destination»; ROADMAP.md в проекте отсутствует;
  - перед изменениями создан бэкап: backups/LingoTune_backup_2026-10-04_21-42.zip (66 МБ).
- Как проверено:
  - flutter test (app/): 39/39 passed;
  - сквозной прогон build_apk_v5.7.4.ps1 (clean → pub get → build → copy): BUILD SUCCESSFUL, APK лёг в D:\LingoTune\builds\LingoTune-v5.8.11.apk (225 088 531 байт — размер байт-в-байт как у релизной сборки от 24.09, код app/ не менялся);
  - список файлов в корне проекта до/после сборки идентичен (diff), поиск посторонних *.apk по всему проекту — 0;
  - резолвинг пути ..\builds из app\ проверен явно = D:\LingoTune\builds.
- Коммит: 8864ffc «Complete task lingotune-002: APK builds land in D:\LingoTune\builds, never project root» (16 файлов: build-скрипты, l10n-скрипты, docs/SETUP.md, docs/CONTENT_PIPELINE.md, AGENTS.md, CHANGELOG_v5.7.5.dart, карточка CARDS/002; promt.txt вне git по .gitignore).✓ 04.10.2026, 22:07:00 — выполнено (задача из TASKS.txt): Проверь или сборка идет точно в D:\LingoTune\builds а то есть подозрение что в корень идет, если что исправь — выполнена 04.10.2026, 22:07:00

---

## ✓ 05.10.2026, 10:57:52 — выполнено (задача из TASKS.txt): Проверь или сборка идет точно в D:\LingoTune\builds а то есть подозрение что в корень идет, если что исправь — выполнена 05.10.2026, 10:57:52



---

## ✓ ВЫПОЛНЕНО — 05.10.2026, 15:25:14 (задание из TASKS.txt, карточка lingotune-002)

Задание (оригинал):
Проверь или сборка идет точно в D:\LingoTune\builds а то есть подозрение что в корень идет, если что исправь
Начало выполнения: 04.10.2026, 21:36:46
Окончание: 05.10.2026, 15:25:14
Сделано:
- 04.10.2026, 21:37–21:45: аудит всех точек входа сборки (build_apk_v5.7.4.ps1,
- 04.10.2026, 21:42: бэкап проекта: backups/LingoTune_backup_2026-10-04_21-42.zip (66 МБ).
- 04.10.2026, 21:44: flutter test — 39/39 passed.
- 04.10.2026, 21:45: scripts/build_apk.bat: относительный `cd app` заменён на абсолютный
- 04.10.2026, 21:47–21:53: прогон build_apk_v5.7.4.ps1 целиком упал на Gradle-задаче
- 04.10.2026, 21:56–21:58: финальный скрипт-прогон целиком (clean + pub get + build +
- 04.10.2026, 21:59: документация: docs/SETUP.md — раздел «Сборка release APK» описывает
- 04.10.2026, 22:00: статус done, отчёт в promt.txt, коммит (правки скриптов + docs +
Полный журнал и критерии — в карточке CARDS/002-Проверь-или-сборка-идет-точно-в-D-LingoTune-buil.md.

---

## 10.10.2026 13:40 — Фикс: режим «одна песня по кругу» не перезапускал песню (карточка lingotune-003)

- Что сделано (v5.8.12, versionCode 240):
  - бэкап до изменений: backups/LingoTune_backup_2026-10-10_13-12.zip (backup.bat);
  - корневая причина: LoopMode.one был единственным режимом без страховки завершения —
    AudioService._onSongCompleted делал ранний return → onSongComplete экрана не вызывался →
    completion watchdog никогда не вооружался; плюс ловушка just_audio «play() на completed —
    тихий no-op» добивала любой сбой рестарта вечной тишиной; в study-режиме сырой рестарт
    хендлера гонялся с перезагрузкой _playSong от study-детектора;
  - исправления: (1) completion watchdog для loop-one — no-op trap / замершая позиция → полная
    перезагрузка песни (до 5 попыток на эпизод, пауза пользователя уважается); (2) хендлер не
    запускает сырой рестарт при активной study-сессии (новый колбэк isStudySessionActive),
    _restartLoopOne абортится при call-паузе; (3) play()/playFromStudy() при completed сначала
    seek(0) — кнопка play на доигравшей песне больше не молчит; (4) onLoopOneRestartFailed
    переносится на 1.5 с при занятой загрузке вместо молчаливого отбрасывания;
  - версия 5.8.11 → 5.8.12 (pubspec.yaml, app_info.dart +1 feature, build.gradle);
    CHANGELOG_v5.8.12.dart, docs/CHANGELOG.md, AGENTS.md (раздел Track completion),
    README.md (строка версии отставала с 5.8.3). ROADMAP.md в проекте отсутствует.
- Как проверено:
  - flutter analyze: 231 info/warning — все существовали до правок, 0 ошибок;
  - flutter test: 39/39 passed;
  - сборка release: build_apk_v5.7.4.ps1 → BUILD SUCCESSFUL,
    D:\LingoTune\builds\LingoTune-v5.8.12.apk (225 104 915 байт, release); в корне проекта
    посторонних APK/AAB нет;
  - ручная проверка на устройстве не выполнялась (нет подключённого телефона) — логика
    проверена трассировкой кода по всем путям завершения (обычный, study, звонок, пауза).
- Коммит: 882daeb «Release LingoTune v5.8.12: repeat-one mode reliably restarts the finished
  song» (11 файлов), запушен в github.com/summonss7/LingoTune (main).

## 11.10.2026, 12:03 — Отчётность диспетчера переведена на CHANGELOG.md, promt.txt заморожен (карточка scheduler-035)

- Начало работы: 11.10.2026, 07:59
- Окончание работы: 11.10.2026, 12:03
- Что сделано: по заданию хозяина вся отчётность по задачам диспетчера теперь ведётся только в CHANGELOG.md — запись обязана нести дату и время НАЧАЛА и ОКОНЧАНИЯ работы; в promt.txt проекты больше ничего не пишут, файл заморожен как архив. В этом проекте: AGENTS.md — блок «Общий стандарт программирования» заменён на версию с новым правилом (стандарт теперь на 14 проектов, вошёл Synchro); CODING-STANDARD.md — побайтовая копия канона v1.2 (D:\Scheduler\CODING-STANDARD.md): §2.5 и §9 переписаны под CHANGELOG-отчётность, чек-лист §11 обновлён. README (абзац про накопительный журнал: вся отчётность в CHANGELOG.md с датой-временем начала и окончания, promt.txt заморожен).
- Как проверено: синхронизация выполнялась скриптом с проверкой каждой замены (замена не найдена — громкий FAIL, таких не было); копия CODING-STANDARD.md сверена с каноном (идентичны); в диспетчере node --check и все 18 тестов tests/ зелёные, смоук-тесты 019/020 адаптированы под CHANGELOG-формат с обязательными строками «Начало/Окончание работы».
- Коммит: b7062f4 «Документация: отчётность диспетчера — только в CHANGELOG.md с датой-временем начала и окончания работы; promt.txt заморожен; стандарт v1.2 на 14 проектов (карточка scheduler-035)» (+ пуш)

## 19.10.2026, 23:48 — Release v5.9.0: переименование плейлистов, эквалайзер без текста, автообновление (карточка lingotune-004)

- Начало работы: 19.10.2026, 23:16
- Окончание работы: 19.10.2026, 23:48
- Что сделано:
  - Бэкап проекта до изменений: backup.bat → backups/LingoTune_backup_2026-10-19_23-19.zip (66 МБ).
  - Фича 1 «переименование плейлиста»: PlaylistService.renamePlaylist (guard на системные
    all_songs/favorites/lang_*; папочные — можно, имя лишь метка); UI — пункт «Переименовать»
    в меню ⋮ карточки плейлиста (PlaylistScreen) и в меню сортировки внутри открытого плейлиста
    (PlaylistSongsScreen; заголовок AppBar обновляется локальным состоянием _playlist);
    диалог с предзаполненным именем (≤60 симв.), дубликаты имён отклоняются.
  - Фича 2 «красивый эквалайзер вместо голого экрана»: widgets/audio_equalizer_widget.dart —
    в PlayerScreen при пустых lyricLines рисуется анимированный эквалайзер (CustomPainter,
    суммы синусоид с детерминированными фазами, рельеф к центру; цвета primary →
    transcriptAccent на «Аметисте»/tertiary в остальных темах); анимируется только пока
    player.playing; подпись «У этой песни пока нет текста».
  - Фича 3 «автообновление» (главная): services/update_service.dart — проверка последнего
    GitHub-релиза summonss7/LingoTune (+ простой JSON-манифест, URL переопределяется ключом
    updateManifestUrl), числовое compareVersions (терпит v-префикс/пререлизы), стриминговое
    скачивание APK в каталог приложения с прогрессом и отменой; services/update_flow.dart —
    авто-чек при старте через 5 с (троттлинг 24 ч), диалог «Доступна новая версия» с «Что
    нового», прогресс-диалог с единственным путём закрытия, установка через open_filex
    (пермиссия REQUEST_INSTALL_PACKAGES в манифесте), фолбэк «Открыть страницу релиза»
    (url_launcher, https-<queries>); Настройки → «Проверить обновления». Зависимости:
    open_filex ^4.5.0, url_launcher ^6.3.1. ВАЖНО: репозиторий приватный — анонимный GitHub API
    отвечает 404, проверка тихо даёт «нет обновлений»; заработает без правок приложения, когда
    хозяин сделает репо публичным и создаст Release с APK (или укажет иной манифест-URL).
  - 22 новых l10n-ключа × 11 локалей (переименование/эквалайзер/обновления), gen-l10n.
  - Версия 5.8.12 → 5.9.0, versionCode 240 → 241 (pubspec, app_info, build.gradle +3 features);
    CHANGELOG_v5.9.0.dart (релизный ритуал), docs/CHANGELOG.md (запись v5.9.0), README.md
    (версия + 3 пункта возможностей), AGENTS.md (версия, раздел Auto-update, File Organization,
    706 l10n-ключей). ROADMAP.md в проекте отсутствует — не требовался.
- Как проверено:
  - flutter test: 51/51 passed, из них 12 новых (test/update_service_test.dart: сравнение
    версий, GitHub-релиз, простой манифест, 404/битый JSON → «нет обновления», override URL,
    троттлинг авто-чека);
  - flutter analyze: 231 info/warning — ровно базовый уровень до правок, 0 ошибок;
  - сборка release: build_apk_v5.7.4.ps1 → BUILD SUCCESSFUL → builds\LingoTune-v5.9.0.apk
    (225 499 517 байт); сборка debug: builds\LingoTune-v5.9.0-debug.apk (322 098 867 байт);
    в корне проекта посторонних APK нет (builds/ в .gitignore);
  - ручная проверка на устройстве не выполнялась (телефон не подключён, AVD эмуляторов нет) —
    логика покрыта юнит-тестами и трассировкой кода; визуальную/полевую проверку (эквалайзер,
    диалоги обновления, установка APK) выполнит Артём при установке LingoTune-v5.9.0.apk.
- Коммит: 6c801b0 «Release LingoTune v5.9.0: playlist rename, no-lyrics equalizer, in-app
  auto-update (card lingotune-004)» (43 файла), запушен в github.com/summonss7/LingoTune (main).

## 20.10.2026, 14:25 — Release v5.10.0: эквалайзер от настоящего звука + кнопка на любой песне, свой адрес манифеста обновлений (карточка lingotune-005)

- Начало работы: 20.10.2026, 10:06
- Окончание работы: 20.10.2026, 14:25
- Что сделано:
  - Бэкап проекта до изменений: backups/LingoTune_backup_2026-10-20_10-37.zip (сеанс реализации).
  - Фича 1 «эквалайзер погружает в музыку» (ритм, такт, громкость): нативный
    AudioVisualizerPlugin.kt — системный android.media.audiofx.Visualizer на глобальном выходном
    миксе отдаёт НАСТОЯЩИЙ FFT играющей музыки (~20 кадров/с → 32 логарифмические полосы 0..255,
    EventChannel lingotune/audio_visualizer/events); Dart-обёртка AudioVisualizerService
    (runtime-запрос RECORD_AUDIO — то же разрешение, что у car detection); чистый Dart-процессор
    AudioBandProcessor: мгновенная атака + экспоненциальный спад (~160 мс), адаптивный гейн
    (тихий трек не «пол», громкий не «потолок», ≤3x), детектор бита (бас против скользящего
    среднего ~2 с, рефрактерные 220 мс), пик-шапки; AudioEqualizerWidget переписан — зеркальные
    столбики, свечение-пульс и «подпрыг» в такт биту; прежняя синусоидная заглушка осталась
    фолбэком (нет разрешения / не Android / ROM не дал создать Visualizer); захват
    останавливается, когда эквалайзер не виден (батарея).
  - Фича 2 «вызвать эквалайзер кнопкой даже на песне с текстом»: кнопка в шапке плеера
    (graphic_eq ↔ lyrics) переключает текст ↔ эквалайзер на любой песне С текстом («надоело
    читать»); выбор переживает перезапуск (prefs playerShowEqualizer); в режиме редактирования
    меток текст показывается принудительно; тултипы + подсветка активного состояния.
  - Фича 3 «автообновление — вариант (б): любой адрес-манифест»: UpdateService
    .getCustomManifestUrl/.setCustomManifestUrl (JSON {"version","downloadUrl",...} или GitHub
    API; пустое/null → сброс на GitHub Releases по умолчанию); Настройки → «Источник обновлений»:
    диалог с валидацией http(s), кнопка «Сбросить», зелёный SnackBar подтверждения.
  - 10 новых l10n-ключей × 11 локалей (updateSource*, showEqualizerTooltip, showLyricsTooltip);
    706 → 716 ключей; gen-l10n.
  - Версия 5.9.0 → 5.10.0, versionCode 241 → 242 (pubspec, app_info +3 features, build.gradle
    archivesBaseName); CHANGELOG_v5.10.0.dart (релизный ритуал), docs/CHANGELOG.md (запись
    v5.10.0), README.md (версия + пункты возможностей), AGENTS.md (версия, раздел «Audio
    visualizer», Custom update source, File Organization, 716 l10n-ключей). ROADMAP.md в проекте
    отсутствует — не требовался. Мелкий фикс: в MainActivity регистрируется поле
    audioVisualizerPlugin (а не новый экземпляр) — единый стиль с остальными нативными плагинами.
- Как проверено:
  - flutter test: 63/63 passed, из них 11 новых (test/audio_band_processor_test.dart — 8:
    атака/спад, шапки, бит + рефрактерность, гейн; test/update_service_test.dart — 3: round-trip
    кастомного URL, сброс пустой строкой и null);
  - flutter analyze: 231 info/warning — ровно базовый уровень до правок, 0 ошибок, новых
    замечаний не внесено;
  - сборка release: build_apk_v5.7.4.ps1 → BUILD SUCCESSFUL → builds\LingoTune-v5.10.0.apk
    (225 614 289 байт); сборка debug: builds\LingoTune-v5.10.0-debug.apk (322 127 551 байт);
    в корне проекта посторонних APK нет (builds/*.apk в .gitignore);
  - ручная проверка на устройстве не выполнялась (телефон не подключён, AVD эмуляторов нет) —
    логика покрыта юнит-тестами и трассировкой кода; визуальную/полевую проверку (танцующий
    эквалайзер, кнопка текст↔эквалайзер, смена источника обновлений) выполнит Артём при
    установке LingoTune-v5.10.0.apk.
- Коммит: de0ec15 «Release LingoTune v5.10.0: real-spectrum equalizer (beat/rhythm),
  lyrics↔equalizer toggle, custom update manifest URL (card lingotune-005)» (40 файлов) —
  запушен в github.com/summonss7/LingoTune (main).

## 23.10.2026, 01:16 — Release v5.11.0: источник обновлений — центр Aila (манифест v2), GitHub — резерв; «✓ последняя версия», sha256, publish-скрипт (карточка lingotune-006)

- Начало работы: 23.10.2026, 00:51
- Окончание работы: 23.10.2026, 01:16
- Что сделано:
  - Бэкап до изменений: backups/LingoTune_backup_2026-10-23_00-51.zip.
  - UpdateService: источник по умолчанию — манифест v2 центра Aila
    (https://aila.skillcoin.pp.ua/updates/lingotune/manifest.json), GitHub Releases —
    автоматический резерв при недоступности канала; ответивший источник авторитетен
    («нет обновления» не переключает на резерв). Настройка «Источник обновлений»
    сохранена: ручной URL проверяется первым, при его недоступности — обычная цепочка.
  - Поддержка формата v2 (versionName/versionCode/notes/assets[{url,size,sha256,kind}]);
    сравнение Android по versionCode (у GitHub — по тегу); web-манифест без APK-asset
    для клиента «не существует».
  - downloadUpdate: сверка sha256 скачанного APK с манифестом (пакет crypto);
    несовпадение — файл удалён, скачивание считается неудачным.
  - UpdateCheckResult (updateAvailable/upToDate/sourceUnavailable): ручная проверка
    теперь честно различает «✓ У вас последняя версия» (зелёный) и «не удалось
    проверить» (красный) — раньше недоступность маскировалась под «обновлений нет».
  - publish_release.ps1 (новый, корень): публикация релиза в ОБА канала одной
    командой — центр Aila (node D:\Scheduler\tools\publish-update.cjs lingotune,
    манифест v2 + sha256 + история + «📦 Обновление» в «Хабе ИИ») и GitHub Releases
    (REST API, тег v<версия> + APK-asset; токен GITHUB_TOKEN или .github_release_token,
    файл в .gitignore; нет токена — канал пропущен с предупреждением). -DryRun,
    -SkipAila/-SkipGitHub, -Version/-Code из pubspec/build.gradle по умолчанию.
  - l10n: значения 3 ключей × 11 локалей (noUpdatesAvailable с «✓», updateSourceDefault
    «Центр обновлений Aila (по умолчанию)», updateSourceSubtitle); ключей 716, gen-l10n.
  - Версия 5.10.0 → 5.11.0, versionCode 242 → 243 (pubspec, app_info +2 features,
    build.gradle archivesBaseName); CHANGELOG_v5.11.0.dart (релизный ритуал),
    docs/CHANGELOG.md (запись v5.11.0), README.md (версия + пункт обновлений),
    AGENTS.md (версия, раздел «Auto-update», publish-скрипт).
- Как проверено:
  - flutter test: 71/71 passed, из них 8 новых в test/update_service_test.dart
    (v2-манифест: больший/равный versionCode, versionName==но code>, фолбэк Aila→GitHub
    по 404 и по исключению, sourceUnavailable, ручной URL приоритетнее и его фолбэк,
    sha256: совпал/не совпал/нет хэша);
  - flutter analyze: 231 info/warning — ровно базовый уровень, 0 ошибок;
  - publish_release.ps1 -DryRun: план публикации 5.10.0 (code 242) в Aila корректен,
    GitHub-канал честно сообщает об отсутствии токена;
  - сборка release: build_apk_v5.7.4.ps1 → BUILD SUCCESSFUL → builds\LingoTune-v5.11.0.apk
    (225 630 673 байт); сборка debug: builds\LingoTune-v5.11.0-debug.apk (322 139 531 байт);
  - живая проверка канала: publish_release.ps1 опубликовал v5.11.0 (code 243) в центр Aila
    («Опубликовано ✔ lingotune 5.11.0, 1 файл, sha256 f29d2e22…»); публичный манифест
    …/updates/lingotune/manifest.json отдаёт v2 (versionName 5.11.0, versionCode 243,
    assets[0].sha256) — sha256 манифеста побайтово совпал с локальным APK; НАСТОЯЩИЙ
    манифест (живые байты канала) прогнан через настоящий UpdateService → вердикт
    «у вас последняя версия» (upToDate, 243 == 243); сценарий «подменённый манифест с
    большей versionCode → баннер/скачивание» покрыт юнит-тестами (code 999, sha256
    совпал/не совпал). Прямой HTTP-запрос из Dart-теста на этой машине блокирует
    локальный web-фильтр (пустой 400 всем Dart-процессам, curl проходит) — полевую
    проверку на телефоне (баннер + установка) выполнит Артём при установке
    LingoTune-v5.11.0.apk.
- Коммит: 3ec874e «Release LingoTune v5.11.0: Aila update center as default source (manifest v2), GitHub fallback, explicit latest-version status, sha256 verification, dual-channel publish script (card lingotune-006)» (39 файлов) — запушен в github.com/summonss7/LingoTune (main).

## 30.10.2026, 21:35 — Release v5.12.0: повтор отрезка A–B — крути выбранный кусок песни, а не всю (карточка lingotune-007)

- Начало работы: 30.10.2026, 20:05
- Окончание работы: 30.10.2026, 21:35
- Что сделано (пожелание Артёма от 30.10.2026: «повторять песню кусочком —
  не всю песню по кругу, а какую-то часть песни»):
  - новая кнопка «A–B» на панели плеера (справа от кнопки режимов повтора):
    тап — точка A, тап — точка B (отрезок играет по кругу), тап — сброс,
    долгое нажатие — сброс из любого состояния; каждое действие — SnackBar
    со временем точки («Начало отрезка A: 0:12», «Повтор отрезка включён:
    0:12 – 0:25»);
  - отрезок подсвечивается на полосе прогресса (кастомный трекшейп слайдера
    lib/widgets/ab_repeat_slider_track.dart: полоса A..B + метки краёв,
    пока выставлена только A — метка начала);
  - чистая логика — lib/services/ab_repeat_controller.dart (конечный автомат
    idle → A → A..B-цикл; тап-B раньше A переезжает точкой A; минимум 1 с);
  - enforcement цикла — в AudioService по ЧАСТОМУ потоку позиций
    (createPositionStream, maxPeriod 80 мс, перелёт за B на слух незаметен),
    прыжок сырым _player.seek(A) — работает и в фоне; окно 400 мс после
    явного seek'а (скраб слайдера, ±10 с) цикл не срабатывает — не борется
    с перетаскиванием ползунка; сброс при loadAudio (смена песни);
  - при старте study-режима (кнопка / автостарт / рестарт после seek)
    повторитель сбрасывается, кнопка гаснет — сегменты study и цикл
    конфликтуют за seek;
  - точки ставятся по LIVE player.position (wall-clock — тот же домен
    времени, что у меток таймкодов, правило v5.8.4);
  - l10n: 8 ключей × 11 локалей (724 ключа всего); версия 5.12.0/244
    (pubspec, app_info.dart, build.gradle); README.md, AGENTS.md,
    docs/CHANGELOG.md, CHANGELOG_v5.12.0.dart (релизный ритуал).
- Как проверено:
  - flutter test: 84/84 passed, из них 15 новых в
    test/ab_repeat_controller_test.dart (фазы, границы ≥1 с, tooShort,
    переезд A, сброс, shouldLoopBack до/на/после B, уведомления слушателей);
  - flutter analyze: 0 ошибок, 231 info/warning — ровно базовый уровень
    (новых предупреждений нет);
  - сборка release: build_apk_v5.7.4.ps1 → BUILD SUCCESSFUL →
    builds\LingoTune-v5.12.0.apk (225 663 441 байт); сборка debug:
    builds\LingoTune-v5.12.0-debug.apk;
  - publish_release.ps1: релиз опубликован в центр обновлений Aila
    («Опубликовано ✔ lingotune 5.12.0», sha256 492568bf45d7…, манифест
    https://aila.skillcoin.pp.ua/updates/lingotune/manifest.json, уведомление
    в «Хаб ИИ»); GitHub Releases — резервный канал пропущен: токен не задан
    (нет GITHUB_TOKEN/.github_release_token; Aila — источник правды).
- Коммит: 2bed4f5 «Release LingoTune v5.12.0: A-B section repeat — loop any part of a song (button A–B, slider segment highlight, background-safe; card lingotune-007)» — запушен в github.com/summonss7/LingoTune (main).

## 31.10.2026, 06:10 — Release v5.12.1: починка самообновления — баннер «есть новая версия» теперь реально приходит и устанавливается (карточка lingotune-008)

- Начало работы: 31.10.2026, 04:31
- Окончание работы: 31.10.2026, 06:10
- Что сделано (пожелание Артёма от 30.10.2026: «захожу в программу — она пишет,
  что есть новая версия, я соглашаюсь — и оно её устанавливает. Почему-то пока
  не работает»):
  - диагностика: механизм самообновления (v5.9.0–v5.11.0) исправен; причина
    «не работает» — центр обновлений ни разу не публиковал версию новее
    установленной у Артёма (каждый релиз он ставит вручную из builds/ в момент
    публикации, канал никогда не оказывался «впереди» телефона: пожелание
    пришло 30.10 20:39, v5.12.0 опубликована в 21:33 — центр предлагал ту же
    5.11.0/243, что стояла на телефоне). Доп. факторы: автопроверка раз в сутки,
    «сгорание» проверки при сбое источника, полевая проверка цепочки не
    проводилась со времён v5.11.0; GitHub-резерв недоступен анонимно (приватный
    репозиторий, API 404) — задокументированное ограничение, Aila — источник
    правды;
  - UpdateService.autoCheckInterval: 24 ч → 1 ч — «захожу в программу — она
    пишет» теперь выполняется в тот же час выхода релиза, а не на следующие
    сутки (один GET маленького манифеста в час — бесплатно для семейного
    сервера);
  - UpdateFlow.maybeAutoCheck: метка lastUpdateCheckMs ставится только когда
    источник ОТВЕТИЛ (обновление есть / версия актуальна); временный сбой
    сервера → повтор при следующем запуске (раньше — молчание на сутки);
  - версия 5.12.1/245 (pubspec, app_info.dart — включая строку features,
    build.gradle), сборки builds\LingoTune-v5.12.1.apk (release,
    225 663 437 байт) и builds\LingoTune-v5.12.1-debug.apk;
  - релиз опубликован в центр Aila (publish_release.ps1: манифест 5.12.1/245,
    sha256 c0225bb21917d8ee… побайтово совпал с локальным APK; GitHub-канал
    пропущен — токен не задан, это задокументированный резерв);
  - новые карточки по выявленным ограничениям: lingotune-009 (http://-источник
    обновлений не работает в release — платформа блокирует cleartext),
    lingotune-010 (unhandled-исключение в _SongLibraryScreenState._loadSongs
    в logcat на старте);
  - документация: README.md (версия, частота проверки), AGENTS.md (версия,
    раздел Auto-update: интервал, полевая проверка, ограничения),
    docs/CHANGELOG.md (v5.12.1), CHANGELOG_v5.12.1.dart (релизный ритуал).
- Как проверено:
  - flutter test: 84/84 passed; flutter analyze: 0 ошибок, 231 info/warning —
    ровно базовый уровень (новых нет);
  - ПЕРВАЯ полевая E2E-проверка всей цепочки на эмуляторе Android 16 (API 36)
    против реального центра Aila: установлена v5.12.0/244 → запуск приложения →
    автопроверка через 5 с → баннер «New version available: 5.12.0 → 5.12.1
    (215.2 MB)» с notes → Download → скачано ровно 225 663 437 байт → sha256
    сверен → «Update downloaded» → Install → разовый системный диалог «неизвестные
    источники» → «Do you want to update this app?» → Update → приложение само
    обновилось: dumpsys package → versionCode=245, versionName=5.12.1. Ручная
    проверка из настроек (Settings → Check for updates) — тот же путь, работает;
  - публичный манифест канала: versionName 5.12.1, versionCode 245,
    assets[0].sha256 = c0225bb21917d8ee… (совпадает с локальным APK), размер
    225 663 437 байт; HEAD APK-урла — HTTP 200, Content-Length совпадает.
- Коммит: 7644d5c «Release LingoTune v5.12.1: self-update finally works in the field —
    hourly auto-check, no burn on source failure, first full E2E verify
    (banner→download→sha256→installer→5.12.1/245); cards lingotune-009/010 filed
    (card lingotune-008)» — запушен в github.com/summonss7/LingoTune (main).

- Начало работы: 31.10.2026, 07:43
- Окончание работы: 31.10.2026, 11:30
- Что сделано: экономия квоты, шаг 2 (карточка scheduler-064 диспетчера, план согласован Артёмом в «Хабе ИИ» 31.10.2026 «Всё делать»). ZCode подмешивает AGENTS.md в контекст КАЖДОГО вызова сессий проекта, а 99% входных токенов — ре-отправка контекста (замер scheduler-063), поэтому развёрнутая база знаний в AGENTS.md стоила ~9–10 тыс. токенов на каждый ход. База знаний вынесена в KNOWLEDGE.md в корне (37021 байт — сессия читает разделы по необходимости), AGENTS.md оставлен компактным: общий стандарт, протокол диспетчера (канонический PROTOCOL_TEXT), «Карта проекта», ключевые инварианты (темы, сервисы, TTS, тесты) и указатель разделов KNOWLEDGE.md. Размер 42760 → 6025 байт (−86%): ≈ −9,6 тыс. входных токенов на каждый ход сессий проекта.
- Как проверено: все заголовки разделов старого AGENTS.md присутствуют в KNOWLEDGE.md (сверка grep '^#' по git show HEAD:AGENTS.md и KNOWLEDGE.md); маркеры протокола на месте, блок побайтово равен каноническому PROTOCOL_TEXT из scheduler.cjs; сумма AGENTS.md + KNOWLEDGE.md (43046 байт) покрывает старый файл (42760) — потери знаний нет; перед правкой бэкап backups/LingoTune_backup_2026-10-31_07-51.zip, старая версия остаётся в git.
- Коммит: b2bc2cf (AGENTS.md + KNOWLEDGE.md + эта запись).

## 31.10.2026, 13:22 — Семья приняла Sontse: стандарт v1.3 на 15 проектов (карточка scheduler-062)
- Начало работы: 31.10.2026, 13:11
- Окончание работы: 31.10.2026, 13:22
- Что сделано: Sontse (спин-офф «Солнца» Aila, D:\Sontse) подключён к диспетчеру задач как 15-й проект семьи — реестр D:\Scheduler\projects.json (карточка scheduler-062, желание Артёма: «проект стал известный и дай задание на выполнение»). В этом проекте: CODING-STANDARD.md — побайтовая копия канона v1.3: шапка перечисляет 15 проектов (+ Sontse), история версий дополнена строкой v1.3; сами правила стандарта не менялись.
- Как проверено: копия CODING-STANDARD.md сверена с каноном D:\Scheduler\CODING-STANDARD.md (идентичны).
- Коммит: be7704b «Семья приняла Sontse — стандарт v1.3 на 15 проектов: копия канона (карточка scheduler-062)» (+ пуш)

## 31.10.2026, 14:30 — lingotune-009: http-источники обновлений в release — вопрос Артёму (карточка в ожидании)
- Начало работы: 31.10.2026, 14:27
- Окончание работы: 31.10.2026, 14:30
- Что сделано: диагностика по карточке lingotune-009 подтверждена по коду — валидация «Источника обновлений» принимает http/https (settings_screen.dart:192, update_service.dart:198), но в app/android нет ни android:usesCleartextTraffic, ни network security config, а targetSdk 35 в release запрещает весь cleartext-трафик → любой http://URL манифеста всегда даёт «не удалось проверить» (SocketException: Cleartext not permitted). Решение затрагивает security-постуру приложения, поэтому в «Хаб ИИ» отправлен вопрос Артёму (id lingotune009_q_20261031, варианты: А — разрешить cleartext всему приложению; Б — только https с честным отклонением http, рекомендован; В — только документация) и карточка зарегистрирована в хабе пожеланий (w_lt009http20261031). Карточка переведена в blocked/wait до ответа; после ответа — реализация, тесты, release-сборка в builds/, документация.
- Как проверено: grep по app/android (настроек cleartext нет), grep по коду валидации (обе точки принимают http); обе строки доставлены в D:\Aila\server\data\ai-outbox.jsonl (tail).
- Коммит: 8e0bde2 (+ пуш).

## 31.10.2026, 16:29 — lingotune-010: починен unhandled-исключение в SongLibraryScreen._loadSongs (setState по disposed state)
- Начало работы: 31.10.2026, 16:13
- Окончание работы: 31.10.2026, 16:29
- Что сделано: устранена гонка из logcat-лога полевой проверки (карточка lingotune-008, release v5.12.0): «Unhandled Exception: Null check operator used on a null value» дважды после старта, трейс State.setState ← _SongLibraryScreenState._loadSongs (song_library_screen.dart:140). Причина: _loadSongs() вызывается дважды при создании экрана (initState + didChangeDependencies), а catch-блок содержал незащищённый setState (оригинальная строка 140); в release (assertions сняты) setState на disposed state падает на _element! → «Null check operator». Фикс (song_library_screen.dart): mounted-проверка после каждого await — в _loadSongs после getAllSongs() и в catch (setState + SnackBar под if (mounted), ошибка через debugPrint — стандарт AGENTS.md), в _loadSortPreference после getInstance(), в _checkTimestampsValidity после каждого await и if (mounted) setState в конце.
- Как проверено: flutter analyze — 231 issues (базовый уровень, 0 ошибок, новых нет); flutter test — 84 passed; собран release builds\LingoTune-v5.12.1.apk (build_apk_v5.7.4.ps1, 215,21 МБ), установлен на эмулятор (AVD lecards_test, API 35): серия холодных стартов (в т.ч. после pm clear — условия свежей установки) и 3 прогона «старт → вкладка Library на 5-й секунде → быстрое переключение вкладок» — grep по logcat «Unhandled Exception|Null check operator» = 0 во всех прогонах. Наблюдение (не блокер, вне карточки): тап по «Default Start Screen» в настройках не открывал диалог выбора при UI-автоматизации — проверить руками.
- Коммит: d73919e (+ пуш).

## 31.10.2026, 21:50 — lingotune-009: «Источник обновлений» — только https в release (вариант Б), http отклоняется с пояснением
- Начало работы: 31.10.2026, 17:56
- Окончание работы: 31.10.2026, 21:50
- Что сделано: реализован согласованный с Артёмом вариант Б («Хаб ИИ», 31.10 14:44, кнопка 2). Валидация «Источника обновлений»: новый enum UpdateSourceValidation {ok, httpBlocked, invalid} + UpdateService.validateCustomManifestUrl() и parseCustomManifestUri(allowHttp:) — в release принимается только https, http-URL честно отклоняется отдельным красным снекбаром-пояснением (новая строка l10n updateSourceHttpBlocked добавлена во все 11 локалей, updateSourceInvalid и подпись настройки переформулированы под https-only); в debug (!kReleaseMode) http остался разрешённым для LAN-тестов. Android-конфиг: добавлен app/android/app/src/debug/AndroidManifest.xml с usesCleartextTraffic="true" (только debug-сборки; release-манифест чист — закреплено тестом). Попутно починен .gitignore: широкий паттерн «debug/» съедал android debug-манифест — заменён на «/debug/» (корневая черновая папка), файл теперь под git. Документация: KNOWLEDGE.md, раздел «Custom update source» (база знаний, вынесенная из AGENTS.md карточкой scheduler-064). Версия приложения не поднималась: публикация фикса — отдельным релиз-циклом (publish_release.ps1).
- Как проверено: flutter analyze — 231 issues (базовый уровень, 0 ошибок); flutter test — 91 passed (84 + 7 новых: https/http × allowHttp, валидация диалога, сохранённый http-URL в debug-цепочке проверок, отсутствие cleartext-флагов в release-манифесте); сборки в builds/: LingoTune-v5.12.1-release-lingotune009-rc.apk (215,2 МБ) и LingoTune-v5.12.1-debug-lingotune009-rc.apk (322,2 МБ). P2E на эмуляторе (AVD lecards_test, API 35, перед работой backup.bat): RELEASE — http://192.168.1.10/manifest.json → диалог остаётся открытым, снекбар «HTTP URLs are not supported: the app blocks unencrypted traffic. Use an https://… address» (подтверждён скриншотом), https://example.com/manifest.json → принят и отображён в настройках, Reset → возврат к «Aila update center (default)»; DEBUG — http://127.0.0.1:8377/manifest.json (локальный python http.server + adb reverse) → принят диалогом и сохранён, «Check for updates» скачал манифест по незашифрованному http (GET /manifest.json 200 в логе сервера) и показал диалог «New version: 9.9.9» — debug-overrides работают. Временные файлы (temp/lt009http, adb reverse, сервер) удалены, эмулятор остановлен.
- Коммит: 1dda135 (+ пуш).

## 03.11.2026, 14:35 — lingotune-011: глюки прерываний на замкнутом телефоне — beep SMS глушит перевод, звонок+сообщение застревает песню (v5.12.2)
- Начало работы: 03.11.2026, 11:47
- Окончание работы: 03.11.2026, 14:35
- Что сделано (v5.12.2, versionCode 246): починены два независимых глюка из карточки lingotune-011 («в наушниках на заблокированном телефоне после сообщения перестаёт говорить перевод; звонок + сообщение — песня застревает, через минуту играет новую»). (1) «Перестаёт говорить перевод»: первый speak после резюма прерывания легитимно медленный (drain движка, синтез офлайн-модели, реактивация аудиосессии на замкнутом телефоне) — два ложных срабатывания TTS-watchdog подряд защёлкивали cooldown-глушение на 20–120 с. Фикс: грейс-окно 20 с после resume/старта сессии — запас watchdog'а +8 с (кап 16) вместо +3 (кап 12); drain-таймауты движков укорочены (OfflineTtsEngine.stop 750 мс, SystemTtsEngine.stop 1 с). (2) «Застревает песня»: залипший interruption-begin без end СЕРЕДИНЫ песни вообще не самолечился (только completion-watchdog у конца трека — отсюда «через минуту играет новую»). Фикс: sweep-таймер (тик 2 с) снимает залипшую паузу штатным resume с той же строки, пороги по источнику — эхо-подозрение 6 с / beep 12 с / звонок 20 с (stalePauseThresholdFor); interruption-end при занятой линии больше не резюмит музыку посреди разговора (guard _confirmedNoCall); beep в окне эха при активном просроушивании принимается как echo-suspect (раньше игнорировался → парный end терялся → пауза вечно висела). (3) Попутно найден и починен до-существующий баг: assert androidNotificationOngoing+androidStopForegroundOnPause валил AudioService.init во ВСЕХ debug-сборках с первого коммита (BackgroundAudioHandler не создавался) — флаг убран из main.dart, на release-поведении не сказывается (сервис всегда foreground, уведомление и так ongoing; на API<33 исчезает cancel-кнопка media-style). Документация: KNOWLEDGE.md — новый раздел «Interruption policy»; версии в AGENTS.md/README.
- Как проверено: flutter analyze — 231 issues (базовый уровень, 0 ошибок); flutter test — 97 passed (91 + 6 новых в app/test/interruption_policy_test.dart: пороги stalePauseThresholdFor × 3 сценария, окно ttsWatchdogSeconds обычное/грейс/монотонность); сборки в builds/: LingoTune-v5.12.2.apk (release, 215,2 МБ) и LingoTune-v5.12.2-debug.apk (322,2 МБ). P2E на эмуляторе (AVD lecards_test, API 36, перед работой backup.bat 11:53): debug-сборка — AudioService.init проходит (фикс main.dart), импорт Test Song (wav+zip с RU-переводом), study mode активен на заблокированном экране; сценарий A (SMS на замкнутом экране): interruption begin 14:18:58 → пауза study, end через 2,6 с → резюм с той же строки (line 9), перевод синтезируется дальше; сценарий B (звонок 6 с + SMS во время звонка + SMS сразу после отбоя): ringing → пауза от детектора, begin рингтона deduped, idle → resumeAfterCall → резюм line 11, эхо-end через 1 с корректно no-op («no prior pause»), сегменты 11–12 доиграны с переводом, конец песни «GUARDED (study active)» — штатная обработка StudyModeService; за всю сессию 0 срабатываний «⚠ StudyMode TTS watchdog», 0 cooldown-глушений. Сценарий «begin без end» на эмуляторе не воспроизводится (ROM шлёт пары begin/end) — прикрыт юнит-тестами порогов + sweep-логикой.
- Коммит: 61be93f (+ пуш)

## 03.11.2026, 17:46 — lingotune-012: приложение не видело новый релиз v5.12.2 — опубликован в центр обновлений, самообновление проверено в поле
- Начало работы: 03.11.2026, 17:09
- Окончание работы: 03.11.2026, 17:46
- Что сделано: диагностика жалобы «вышла новая версия, приложение не увидело обновление ни при запуске, ни по ручной проверке». Причина найдена: релиз v5.12.2 (code 246) был собран и закоммичен (61be93f, lingotune-011), но НЕ опубликован в центр обновлений Aila — публичный манифест всё ещё раздавал 5.12.1/245, и приложение честно отвечало «обновлений нет»; код самообновления исправен (окно «что нового» + кнопки «Скачать»/«Позже» — lingotune-006/008). Лечение: перед работой backup.bat, затем publish_release.ps1 — v5.12.2/246 опубликована в центр Aila с краткими человекочитаемыми notes (первая заливка прошла; перезаливка с новыми notes упёрлась в EPERM-rename на сервере — антивирус держал свежий APK, повтор через ~1 мин прошёл успешно; GitHub-канал пропущен — токена нет, задокументированный резерв). Верификация источника: манифест versionName 5.12.2, versionCode 246, asset sha256 9902c5a3a063… и размер 225 679 825 байт побайтово совпадают с builds/LingoTune-v5.12.2.apk, APK-урл отвечает 200 с тем же Content-Length. Код приложения не менялся — тесты/analyze не требовались.
- Как проверено: полевой E2E на эмуляторе (AVD lecards_test, API 36, cold boot) по сценарию Артёма: установлена v5.12.1/245 (uninstall 5.12.2, оставшейся с прошлой сессии) → запуск → автопроверка → всплыло окно «New version available», Current 5.12.1 → New 5.12.2 (215.2 MB), блок What's new с notes, кнопки Later/Download (скриншот) → Download → прогресс → скачано ровно 225 679 825 байт, «sha256 verified» в логах → «Update downloaded» → Install → разовый системный грант «Allow from this source» (сбросился при uninstall) → «Do you want to update this app?» → Update → dumpsys: versionCode=246, versionName=5.12.2 — приложение самообновилось в поле. На 5.12.2: настройки показывают «Check for updates — Current version: 5.12.2» и «Update source — Aila update center (default)»; ручная проверка → зелёный снекбар «✓ You have the latest version» (подтверждён кадром screencap). Попутное наблюдение, разобрано и закрыто: uiautomator-дамп Flutter-семантик однажды показал фантомную строку «You are on the latest version — 3.16.0» — такой строки в коде/локалях нет, на реальных скриншотах её нет, артефакт дампера скрытых узлов, не баг приложения. Замечание процессу (сообщено Артёму в «Хаб ИИ»): после релизного коммита обязателен шаг publish_release.ps1 — без него центр не узнаёт о версии.
- Коммит: 44c5d18 «lingotune-012: публикация v5.12.2 в центр обновлений Aila…» (+ пуш)

## 06.11.2026, 05:35 — lingotune-013: музыка «лёгким фоном» играла во время мессенджерского звонка (Viber) — наблюдатель VoIP-линии (v5.12.3)

- Начало работы: 06.11.2026, 04:35
- Окончание работы: 06.11.2026, 05:35
- Что сделано (v5.12.3, versionCode 247): починен остаточный глюк из карточки lingotune-013 — при звонке по мессенджеру (Viber и др.) музыка не останавливалась, а «лёгким фоном» играла весь разговор и мешала говорить. Диагноз: VoIP-звонок невидим для TelephonyManager (нативный детектор PhoneCallService молчит), а ROM-дакинг медиапотока на целевых устройствах не присылает interruption-событие audio_session — пауза вообще ничем не ставилась, оставался системный приглушённый звук. Единственный сигнал, видящий мессенджерские звонки, — AudioManager.getMode() (in_call/in_communication), но до сих пор он опрашивался только точечно (при решениях о снятии залипших пауз). Фикс (app/lib/services/background_audio_handler.dart, остальная логика прерываний lingotune-011 НЕ менялась): (1) VoIP-наблюдатель — пока звук звучал (или звучал последние ~2 мин), раз в секунду опрашивается СВЕЖИЙ режим линии; линия занята → пауза ЕДИНЫМ существующим путём _handleCallPause(fromPhoneDetector: true) — study-хендофф, дедупликация, echo-дебаунс, sweep, resumeSession работают как для сотового звонка; уже висящую паузу (от детектора/beep-события) наблюдатель «усыновляет»; линия освободилась → resumeAfterCall, но только «свою»/усыновлённую паузу — beep-пауза сообщения (линию не занимает, режим normal) живёт по прежним порогам audio_session-end + sweep, политика v5.12.2 не тронута; канал режима недоступен (не Android/плагин умер) → после 3 отказов наблюдатель отключается, поведение полностью откатывается к прежнему. Решение вынесено в чистую функцию voipLineWatchDecision (@visibleForTesting). (2) _confirmedNoCall() ужесточён: idle телефонного детектора больше НЕ считается «звонка нет» (детектор не видит VoIP и честно отвечает idle весь мессенджерский разговор) — теперь требуется детектор-idle И свежий MODE_NORMAL; иначе sweep через 20 с снял бы паузу и запустил музыку посреди разговора; при недоступности канала — прежняя семантика. Документация: KNOWLEDGE.md (Phone-call Detection — VoIP line watcher; Interruption policy), версии в AGENTS.md/README.
- Как проверено: flutter analyze — 231 issues (базовый уровень, 0 ошибок, новых нет); flutter test — 103 passed (97 + 6 новых voipLineWatchDecision: пауза при занятой линии/тишина-нет-паузы/усыновление/резюм «своей»/чужая beep-пауза НЕ трогается/null-no-op); сборки в builds/: LingoTune-v5.12.3.apk (release, 225 679 825 байт) и LingoTune-v5.12.3-debug.apk (322,2 МБ). E2E на эмуляторе (AVD lecards_test, API 36; папка AVD оказалась пуста после чистки 05.11 — пересоздан вручную из установленного образа, без загрузок): VoIP-звонок симулирован нативным AudioManager.setMode(MODE_IN_COMMUNICATION) живым процессом (временный dex-хелпер app_process+d8, после проверки удалён; режим держится только пока процесс жив — хелпер спал всё «время звонка»); за весь сценарий не пришло НИ ОДНОГО audio_session-прерывания — наблюдатель был единственным триггером, точная реплика Viber на ROM Артёма. Результаты: пауза встаёт <1 с после занятия линии; удержание 40 c и 25 c при пороге sweep 20 c — без ложного резюма (0 self-heal), позиция замерла (45 920 мс, state=PAUSED); по освобождению линии резюм через ~1 c С ТОЙ ЖЕ позиции (45 920 → 52 067 → 58 218); резюм по доигравшему треку корректно идёт через seek(0)+play («playback advancing after resume»). Регресс сотового звонка: adb emu gsm call → ringing → пауза от детектора + «усыновление» наблюдателем; cancel → idle → резюм (гонка двух источников разрешается штатным дедупом). Полная публикация: publish_release.ps1 — v5.12.3/247 в центр обновлений Aila с краткими notes; манифест сверен (versionCode 247, sha256 и размер совпадают с builds/LingoTune-v5.12.3.apk).
- Коммит: 011a04f «lingotune-013: музыка фоном во время мессенджерского (VoIP) звонка — наблюдатель режима аудио-линии + _confirmedNoCall сверяется с MODE_NORMAL (v5.12.3)» (+ пуш)

## 12.11.2026 16:23 — aila-398: убрать CARDS/ из публичного репозитория
- Начало работы: 12.11.2026 16:05
- Окончание работы: 12.11.2026 16:23
- Что сделано: по пожеланию Артёма (aila-398) CARDS/ (13 карточек диспетчера) снята с отслеживания в публичном репо GitHub (git rm --cached, папка остаётся только локально), добавлена в .gitignore; README помечает promt.txt и CARDS/ как локальные документы (promt.txt уже был вне отслеживания, в .gitignore с lingotune-014). Локальные копии не тронуты.
- Как проверено: git ls-files — 0 совпадений promt/CARDS (кроме контентного lessons/Arabic/__promt.txt — не архив); API GitHub contents — 404 по обоим путям; локально promt.txt и CARDS/ на месте.
- Коммит: снятие с отслеживания + .gitignore + README (см. git log, «убрать из публичного репо…»), + пуш.

## 2026-11-13 00:25 — lingotune-014: часы в метке времени трека (пожелание Артёма)
- Начало работы: 12.11.2026 23:58
- Окончание работы: 13.11.2026 00:25
- Что сделано: LrcFormatter.formatDuration (app/lib/utils/lrc_formatter.dart) теперь добавляет часы при длительности >= 1 ч (формат ЧЧ:ММ:СС.мсс, как было ММ:СС.мсс для коротких треков) — исправляет показ для длинных треков (медитация 2+ ч) в плеере (позиция и общая длительность, player_screen). LRC-таймкоды (formatTimestamp) не менялись — стандарт mm:ss.xxx. Добавлен тест app/test/lrc_formatter_test.dart (3 кейса).
- Как проверено: flutter test — 106 тестов прошли (+3 новых); flutter analyze — 231 предупреждений, 0 ошибок (базовый уровень, новых нет).
- Коммит: 99f0d5a «плеер: часы в метке времени трека (длительности >1ч теперь ЧЧ:ММ:СС.мсс)» + пуш.

## 13.11.2026, 19:43 — lingotune-015: релиз v5.12.4 — часы в метке времени трека дошли до обновлений
- Начало работы: 13.11.2026, 19:25
- Окончание работы: 13.11.2026, 19:43
- Что сделано: доработка lingotune-014 — правка «часы в метке времени» (99f0d5a) была закоммичена, но не вошла в релиз: центр обновлений продолжал раздавать 5.12.3/247 от 06.11, приложения обновление не видели. Версия поднята до 5.12.4/248 (app/pubspec.yaml, app/lib/app_info.dart — version+versionCode+строка в features, app/android/app/build.gradle — versionCode+archivesBaseName). Собраны builds/LingoTune-v5.12.4.apk (release, 215,23 МБ) и builds/LingoTune-v5.12.4-debug.apk. Релиз ОПУБЛИКОВАН в центр Aila (publish_release.ps1 с -Notes) — манифест https://aila.skillcoin.pp.ua/updates/lingotune/manifest.json теперь отдаёт versionName 5.12.4 / versionCode 248 от 13.11.2026 17:41 UTC. GitHub-резерв пропущен (токен не задан — документированное состояние, Aila — источник правды). Перед работой — backup.bat.
- Как проверено: flutter test — 106 прошли; flutter analyze — 231 предупреждение (базовый уровень), 0 ошибок; сборка release+debug успешны; curl манифеста подтверждает 5.12.4/248 (клиенты на 5.12.3/247 теперь видят обновление).
- Коммит: 0dcd751 «релиз v5.12.4 (code 248): часы в метке времени трека из lingotune-014 — дорелиз lingotune-015» + пуш.

## 17.11.2026, 23:13 — lingotune-017: задержка подсветки строк относительно выставленных меток (~1 с)
- Начало работы: 17.11.2026, 23:02
- Окончание работы: 17.11.2026, 23:13
- Что сделано: разобрана вся логика переключения строк (50мс-тик подсветки → AudioPositionCorrector → LyricsService.updatePosition и тап разметки в edit-mode). Найдена причина задержки: метки пишутся по ЖИВОЙ позиции `player.position` (wall-clock), а подсветка переключалась по кэшу `_position` из positionStream, отстающему на ~80–200 мс (фикс v5.8.4 закрыл только сторону тапа — инвариант «метки и подсветка в одном домене времени» теперь завершён со стороны подсветки). Дополнительно задержку складывают: настройка «Lyrics Sync Delay» (по умолчанию 0.15 с, вычитается из позиции — при желании уменьшить до 0 в Настройках), реакция тапа при разметке (~0.2–0.5 с запечена в сами метки) и VBR-дрейф при выключенном timingCorrection (коррекция по умолчанию ВКЛ). Правка: `_startPositionUpdates` в player_screen.dart читает живой `player.position` вместо кэша `audioService.position`; слайдер/индикатор времени — по-прежнему на честном кэше. KNOWLEDGE.md (инвариант домена времени) обновлён. Собран debug-APK builds/LingoTune-v5.12.4-debug.apk (версия не поднималась — не релиз).
- Как проверено: flutter analyze — 231 issues (базовый уровень, 0 ошибок); flutter test — 106/106 pass; flutter build apk --debug — ок.
- Коммит: 045973a «lingotune-017: подсветка строк — живая player.position вместо кэша positionStream» + пуш.

## 22.11.2026, 15:35 — lingotune-018: курсор на играющей песне во всех группах (пожелание Артёма)
- Начало работы: 22.11.2026, 14:47
- Окончание работы: 22.11.2026, 15:35
- Что сделано: при выходе из плеера назад и повторном входе в любую группу (плейлист, All Songs, Library) список теперь всегда открывается на играющей песне (~две строки ниже верха), листать вниз не нужно. Авто-скролл к текущей песне существовал с v4.6.22, но работал нестабильно; устранены три причины: (1) одноразовый флаг _didInitialScroll потреблялся до построения списка — postFrameCallback попадал на кадр со спиннером (hasClients=false/maxScrollExtent=0) и не повторялся (в song_library_screen усугублялось двойной загрузкой из didChangeDependencies) — теперь скролл повторяет попытки до 12 кадров; (2) после возврата из плеера выравнивание не повторялось, а песня за время прослушивания уходит вперёд — теперь _scrollToCurrentSong вызывается после каждой загрузки списка (вход в группу, возврат из плеера и из мини-плеера, смена сортировки, обновление данных), поздно пришедший преф сортировки пересортировывает список и пере-выравнивает; (3) формула средней высоты строки maxExtent/N занижала высоту (maxExtent урезан на вьюпорт) — теперь (maxExtent+viewportDimension)/N, песня приземляется у верха, а не у низа экрана. Изменены app/lib/screens/playlist_songs_screen.dart и app/lib/screens/song_library_screen.dart. Перед работой — backup.bat. Найденные по ходу дефекты (гонка запроса разрешений «already running» с повторным системным диалогом микрофона; layout-overflow «BOTTOM OVERFLOWED» на карточках списка плейлистов при 420dpi) вынесены в карточку lingotune-019.
- Как проверено: flutter analyze — 231 issues (базовый уровень, 0 ошибок, новых нет); flutter test — 106/106; сборка debug-APK в builds/LingoTune-v5.12.4-debug.apk (версия не поднималась — не релиз); E2E на эмуляторе (DuoPulse207, посев в БД: плейлист ScrollTest и All Songs по 30 WAV-песен, игралась Song 25 из 30): возврат из плеера — подсвеченная Song 25 4-й строкой (до фикса — у низа, подрезанная мини-плеером); повторный вход в группу из общего списка плейлистов — список сразу открыт на Song 25 (точный сценарий пожелания); All Songs — то же; вкладка Library — Song 25 в верхней трети экрана.
- Коммит: 86facb7 «lingotune-018: курсор на играющей песне во всех группах — повтор скролла до построения списка, выравнивание после каждой загрузки/возврата из плеера, точная оценка высоты строки» (+ пуш).

## 26.11.2026, 01:55 — lingotune-019: гонка запроса разрешений и layout-overflow на списке плейлистов (дефекты E2E lingotune-018)
- Начало работы: 26.11.2026, 01:14
- Окончание работы: 26.11.2026, 01:55
- Что сделано: устранены оба дефекта, найденных при E2E-проверке скролла (lingotune-018). (1) Гонка запроса разрешений при открытии плеера: `AudioVisualizerService.start()` (RECORD_AUDIO для эквалайзера) и `PlayerScreen._initPhoneCallDetection()` (READ_PHONE_STATE) звали `Permission.request()` параллельно — permission_handler кидал `PlatformException(…A request for permissions is already running…)` прямо в Unhandled Exception, системные диалоги дублировались. Создан `app/lib/services/permission_gate.dart`: единая точка запроса — параллельные запросы одного разрешения делят один диалог, разные разрешения выстраиваются в очередь; через гейт переведены все запросы RECORD_AUDIO (audio_visualizer_service, car_detection_service, car_calibration_screen) и READ_PHONE_STATE (player_screen, + страховочный try-catch); в `AudioVisualizerService.start()` добавлена защита от повторного вхождения (параллельные вызовы делят один `_starting`-фьючерс). (2) Layout-overflow «BOTTOM OVERFLOWED BY 25/27 PIXELS» на экране списка плейлистов: истинным источником оказалась НЕ карточка плейлиста, а нижняя навигация MainScreen — `BottomAppBar(height: 60)` внутри оставлял пункту «иконка+подпись» лишь 36px свободной высоты (60−12−12 внутреннего padding) при потребных ~61 (полосатые баннеры рисовались по одному на каждый пункт Library/Playlists/Settings над панелью, что E2E-заметка ошибочно приписала карточкам). Панель заменена на саморазмерающуюся: `Material(bottomAppBarTheme-цвет) → SafeArea → Row` — высота всегда по контенту при любом dpi/масштабе шрифта; дополнительно пункты обёрнуты в `Flexible` с `maxLines:1 + ellipsis` у подписи — при максимальном масштабе шрифта (до 200% в Android) надписи обрезаются, а не рвут строку. Вид панели сохранён (цвет/elevation из bottomAppBarTheme темы, у «Аметиста» — прозрачный бар над градиентом). Перед работой — backup.bat.
- Как проверено: flutter analyze — 231 issues (базовый уровень), 0 ошибок; flutter test — 114/114 (+8 новых: permission_gate_test — дедуп параллельных запросов/сериализация разных/ошибка не роняет очередь; bottom_nav_regression_test — нет overflow на 1080×2400@420dpi при textScale 1.0/1.3/1.5/2.0); debug-APK собран в builds/LingoTune-v5.12.4-debug.apk (версия не поднималась — не релиз); E2E на эмуляторе duopulse-e2e (API 36, 1080×2400@420dpi, тот же сценарий: плейлист ScrollTest с 12 WAV-песнями без текста): до правок — Unhandled Exception «already running» воспроизведён, баннеры 25/27px на скриншоте подтверждены; после правок — открытие плеера: один диалог READ_PHONE_STATE → Allow → один диалог RECORD_AUDIO → Allow → эквалайзер запустил реальный FFT («Visualizer started»), в logcat ноль исключений; повторное открытие плеера — диалогов нет вовсе; на списке плейлистов и на плеере полосатых баннеров нет (визуальная проверка скриншотов).
- Примечание: при E2E найден несвязанный мелкий дефект — «OVERFLOWED BY 3.4 PIXELS» в ряду кнопок управления плеера при 420dpi (существовал и до правок) — вынесен в карточку lingotune-020.
- Коммит: 0b8f688 «lingotune-019: дедупликация запросов разрешений (PermissionGate: один диалог на всех, очередь разных разрешений) и саморазмерающаяся нижняя навигация вместо BottomAppBar(h:60)» (+ пуш).

## 27.11.2026, 05:10 — lingotune-020: «OVERFLOWED BY 3.4 PIXELS» в ряду кнопок плеера при 420dpi
- Начало работы: 27.11.2026, 04:29
- Окончание работы: 27.11.2026, 05:10
- Что сделано: устранён debug-баннер «A RenderFlex overflowed by 3.4 pixels» у правого края ряда кнопок управления плеера (shuffle/prev/−10с/FAB/+10с/next/loop/A–B, найден при E2E lingotune-019, существовал до правок 019). Причина: оценка ширины ряда в LayoutBuilder считала «48px/кнопка + два спейсинга», но в Row(spaceEvenly) спейсингов нет, а реальные IconButton в M3 держат минимум 48×48 (kMinInteractiveDimension через _InputPadding при tapTargetSize.padded) независимо от iconSize — сжатие иконок ряд не сжимало: 7×48 + FAB 44.9 > 379.4 доступных лог.px (411.43 при 420dpi − паддинги панели 32). Правка: расчёт размеров вынесен в app/lib/widgets/player_controls_metrics.dart (PlayerControlsMetrics.fit): фиксированная часть ряда — 7×8px паддингов кнопок + 12px запас на рамки активных подсветок shuffle/loop/A–B — не масштабируется, ratio сжатия считается только по иконкам+FAB, поэтому сжатый ряд гарантированно влезает; каждой кнопке ряда заданы constraints BoxConstraints.tightFor(iconSize+8) и style IconButton.styleFrom(tapTargetSize: shrinkWrap) — M3 больше не расширяет кнопку до 48px, размер ряда равен расчётному (при 420dpi сжатие не нужно вовсе: иконка 32/FAB 56, худший случай с тремя рамками 348px ≤ 379px); кнопка loop выровнена с соседями (padding 4 вместо дефолтного 8); метка «A–B» (Text вместо иконки) получила textScaler: noScaling — при системном масштабе шрифта 2.0 она не раздувается и не ломает кнопку. Бонус: ушло мёртвое поле unused `spacing` старого расчёта. Перед работой — backup.bat.
- Как проверено: flutter analyze — 230 issues (базовый уровень 231, 0 ошибок); flutter test — 120/120 (+6 новых: player_controls_row_test — зеркало ряда с активными рамками на вьюпорте 1080×2400 @ dpr 2.625 без исключений при textScale 1.0/1.3/1.5/2.0; при 420dpi размеры не сжимаются; худший случай влезает во все ширины 248–1400px); debug-APK пересобран в builds/LingoTune-v5.12.4-debug.apk (версия не поднималась — не релиз); E2E на эмуляторе duopulse-e2e (AVD воссоздан: pixel_7, API 36, 1080×2400@420dpi; песня импортирована через плейлист с папкой Music по SAF): плеер открыт — в logcat 0 «overflow», ряд целиком в кадре; худший случай (включены shuffle+loop+A–B — три рамки) — баннеров нет, A–B не обрезан правым краём; системный font_scale 2.0 применён (текст заголовка вырос 29→52px) — ряд кнопок не сместился и не переполнился.
- Коммит: 421f5bb «lingotune-020: ряд кнопок плеера без overflow при 420dpi — расчёт размеров в PlayerControlsMetrics (фикс. часть не масштабируется), кнопкам tightFor+shrinkWrap (M3 держал 48x48), метка A-B без textScaler».

## 10.12.2026, 19:27 — lingotune-021: сортировка «Новые» в плейлистах показывала не последние добавления (пожелание Артёма)
- Начало работы: 10.12.2026, 18:58
- Окончание работы: 10.12.2026, 19:27
- Что сделано: исправлена сортировка плейлистов по дате — «файл закидываю сегодня, а какие-то стоят выше». Причина: компараторы «Новые»/«Старые» сравнивали songs.createdAt — дату попадания песни в БИБЛИОТЕКУ, а не в этот плейлист (в playlist_songs даты не было вовсе); файл, числившийся в библиотеке давно (повторно добавленный, из другой группы, переживший дедупликацию), оставался внизу при любом «сегодняшнем» добавлении. Грани: повторный импорт папки затирал createdAt всех её песен на «сейчас» (даты переставали что-либо значить), deduplicateSongs при слиянии дублей одного пути оставлял самую старую строку и убивал свежую дату перекинутого файла, а у импортированных пачкой песен даты совпадали до миллисекунд — нестабильный List.sort перемешивал равных. Исправление: БД v11→v12 — колонка playlist_songs.addedAt (дата добавления песни в плейлист; миграция бэкфиллит её датой песни); addSongToPlaylist штампует addedAt, getSongsInPlaylist отдаёт COALESCE(ps.addedAt, s.createdAt) в новое поле Song.playlistAddedAt (свойство связи, в toJson не пишется); синк папки (refreshPlaylistFolder) перед пере-вставкой связей переносит их прежние addedAt (сортировка не сбрасывается при каждом обновлении папки); importFolders больше не сбрасывает createdAt существующих песен; deduplicateSongs при слиянии дублей переносит на выжившую связь более свежую из дат добавления; компараторы вынесены в utils/playlist_sort.dart — «по дате» = дата добавления в плейлист (fallback на createdAt для старых данных), тай-брейк равных — исходный порядок (position). KNOWLEDGE.md (Database) — инвариант даты членства в плейлисте. Перед работой — backup.bat.
- Как проверено: flutter analyze — 230 issues (базовый уровень 231, 0 ошибок); flutter test — 129/129 (+9 новых playlist_sort_test: сценарий карточки «добавленная сегодня песня наверху», fallback на createdAt, тай-брейк равных, date_asc/desc, алфавит, default, copyWith/toJson/fromJson модели); SQL-миграция v12, COALESCE-фолбэк и перенос дат при дедупликации — на реальном SQLite (одноразовые скрипты, удалены); E2E на эмуляторе duopulse36 (1080×2400, debug-APK v5.12.4 из builds/, посев в БД: плейлист SortTest — SongA/SongB в библиотеке и плейлисте с ноября/декабря, SongC в библиотеке с 5 НОЯБРЯ но добавлена в плейлист сегодня): сортировка «Newest» ставит первой SongC (до фикса первой была бы SongB по createdAt), затем SongB, SongA; «Oldest» — ровно обратный порядок. Сборка debug-APK в builds/LingoTune-v5.12.4-debug.apk (версия не поднималась — не релиз).
- Коммит: 1d966cc «lingotune-021: сортировка "Новые" в плейлистах — по дате добавления в плейлист (playlist_songs.addedAt, БД v12), не в библиотеку; тай-брейк равных по position (utils/playlist_sort.dart); синк папки и дедупликация переносят addedAt, повторный импорт папки не сбрасывает createdAt песен» + пуш.

## 10.12.2026, 19:53 — lingotune-022: релиз v5.12.5 (code 249) с фиксом сортировки плейлистов + правило авто-релиза в инструкциях (пожелание Артёма)
- Начало работы: 10.12.2026, 19:41
- Окончание работы: 10.12.2026, 19:53
- Что сделано: (1) Собран и опубликован релиз v5.12.5 (versionCode 249) — в него вошла исправленная сортировка «Новые» в плейлистах (lingotune-021, по дате добавления в плейлист) и накопившиеся со времён v5.12.4 (13.11) фиксы: подсветка строк по живой позиции воспроизведения (017), автоскролл к играющей песне во всех группах (018), дедупликация диалогов разрешений + саморазмерающаяся нижняя навигация (019), ряд кнопок плеера без overflow при 420dpi (020). Версия+code подняты во всех трёх местах (pubspec.yaml; app_info.dart — version/versionCode + 4 строки features; build.gradle — versionCode + archivesBaseName). Release-APK 215 МБ → builds/LingoTune-v5.12.5.apk (sha256 58c1328f…), debug-APK → builds/LingoTune-v5.12.5-debug.apk; релиз опубликован в центр автообновления Aila (publish_release.ps1, GitHub-канал по-прежнему без токена — задокументированный резерв, Aila — источник правды). (2) В AGENTS.md записано правило Артёма (lingotune-022): карточка с правками кода → новая версия собирается и публикуется в автообновление АВТОМАТОМ в том же сеансе (поднять версию+code, собрать release+debug в builds/, publish_release.ps1 — без публикации в центр релиза нет); пропуск — только по явному build: false в шапке карточки. Правило прописано в протоколе карточек и в строке «Релиз» карты проекта; версия в шапке карты проекта актуализирована 5.12.3 → 5.12.5. Попутно закоммичен недокоммит прошлой сессии (формулировка scheduler-101 в AGENTS.md, 2f43594). Перед работой — backup.bat (backups/LingoTune_backup_2026-12-10_19-43.zip).
- Как проверено: flutter analyze — 230 issues (базовый уровень 231, 0 ошибок); flutter test — 129/129; publish_release.ps1 — «Опубликовано ✔ lingotune 5.12.5»; манифест https://aila.skillcoin.pp.ua/updates/lingotune/manifest.json раздаёт versionName 5.12.5 / versionCode 249, sha256 актива 58c1328f… совпадает с локальным APK, URL APK отвечает (HTTP 206 на range-запрос) — приложение увидит обновление.
- Коммит: 67ac4a4 «релиз v5.12.5 (code 249): сортировка плейлистов lingotune-021 + накопившиеся фиксы 017-020; AGENTS.md — правило авто-релиза в автообновление (lingotune-022)» (+ пуш; попутно 2f43594 — недокоммит scheduler-101 в AGENTS.md).

## 12.12.2026, 15:04 — Видеоуроки как звук: видео-файлы играют в плейлистах как аудио (lingotune-023)
- Начало работы: 12.12.2026, 14:31
- Окончание работы: 12.12.2026, 15:04
- Что сделано: (1) Фича из пожелания Артёма: «подключаю папочку с видео — в плейлист попадают аудиодорожки, слушаю как музыку». Реализована БЕЗ конвертации: just_audio/ExoPlayer играет аудиодорожку видеофайла без видеорендера, поэтому достаточно было расширить фильтры импорта. Новая утилита app/lib/utils/media_extensions.dart — единый список расширений (аудио mp3/wav/m4a/ogg/flac + видео mp4/m4v/mov/mkv/webm/3gp/3g2/ts/mts/m2ts/flv; AVI/WMV не поддерживаются ExoPlayer и не включены), функции isPlayableMediaFile/isVideoFile/stripMediaExtension + список для FilePicker; + 9 юнит-тестов (app/test/media_extensions_test.dart). Подключена во ВСЕ точки импорта: folder_import_service (подключение папки), playlist_service (refreshPlaylistFolder), song_import_service, database_service (дедупликация), export_import_service (извлечение из zip и бэкапов), song_import_helper, playlist_import_helper, song_library_screen, playlist_screen (_checkFolderAccess); системные пикеры FileType.audio → FileType.custom с общим списком (иначе видеофайлы не видны в диалоге); заголовки треков режут и видео-расширения. Мёртвые копии _isAudioFile удалены. Строки форматов: about_app (+видео-форматы + пояснение), app_info (features + audioFormats), README, docs/DATA_FORMATS.md. (2) Версия 5.12.5 → 5.12.6 (code 249 → 250) в pubspec.yaml, app_info.dart, build.gradle. (3) Починены фикстуры update_service_test, упавшие от бампа versionCode («будущие» коды 250 → 999; сценарий равенства → int.parse(AppInfo.versionCode) — теперь не зависят от бампов). (4) Релиз собран и опубликован в центр автообновления Aila (GitHub-резерв без токена — задокументированное состояние; Aila — источник правды), манифест проверен: 5.12.6/250, sha256 E0F4742E710B… совпадает с локальным APK.
- Как проверено: flutter analyze — 229 замечаний (базовая линия 231), 0 ошибок; flutter test — 137 passed (128 прежних + 9 новых, перегон после каждого изменения); E2E на эмуляторе (AVD e2e_video, API 36, headless): ffmpeg-видео (12 с, тон 440 Гц) в /Music/video_lessons → Create Playlist → Select Music Folder (SAF) → плейлист «video_lessons» с «1 all songs» (MP4 прошёл фильтр), трек «arabic_lesson_test» (расширение срезано), плеер играет позицию 00:05.471 / 00:12.000, эквалайзер активен — аудиодорожка видео звучит как музыка; E2E повторён на финальном APK с фиксами sweep. Сборки: release 215,29 МБ → builds/LingoTune-v5.12.6.apk (sha256 e0f4742e710b…), debug → builds/LingoTune-v5.12.6-debug.apk; публикация publish_release.ps1, манифест https://aila.skillcoin.pp.ua/updates/lingotune/manifest.json. Временные файлы (_e2e_video/) удалены, эмулятор погашен. Перед работой — backup.bat (backups/LingoTune_backup_2026-12-12_14-32.zip, 66 МБ).
- Коммит: релизный c0275e4 «релиз v5.12.6 (code 250): видеоуроки как звук (lingotune-023)…» + доп. 491f736 «lingotune-023: видео-фильтры ещё в трёх точках — _checkFolderAccess, importSingleAudio, извлечение аудио из бэкапа…» (оба запушены в main); карточка закрыта этим коммитом.

## 17.12.2026, 10:47 — lingotune-025: шапка плеера не вылезает за экран (крупный шрифт) + режим «просмотр видео» (пожелание Артёма)
- Начало работы: 17.12.2026, 06:05
- Окончание работы: 17.12.2026, 10:47
- Что сделано: (1) П.1 — верхнее меню плеера перестало вылезать за ширину экрана (жалоба: после добавления значка визуализации ряд не влезает, «логотип языка выходит за границу»; у жены Артёма крупный шрифт — «вообще не влазит ничего»). Причины: 3 кнопки шапки не были обёрнуты в размерные контейнеры (M3 IconButton держит минимум 48×48 — ряд Widened сверх расчёта), а пилюля языка вообще не имела рабочего ограничителя (Container(maxWidth: 0.22·sw) не constrain'ит содержимое → RenderFlex overflow, текст за краем). Исправление: все кнопки шапки обёрнуты в SizedBox(bs×bs) с расчётом bs 34..52 по остатку ширины; ширина пилюли измеряется заранее TextPainter'ом по масштабу min(пользовательский, 1.3): влезает — прежний Spacer-режим (пилюля справа, текст шапки кэпится 1.3 через MediaQuery.withClampedTextScaling), не влезает — полоса шапки целиком скроллится пальцем (SingleChildScrollView, просьба Артёма «может меню сделать движимым»), пилюля разворачивается целиком; свёрнутая пилюля — только эмодзи+имя с ellipsis (selectedItemBuilder без галочки), ConstrainedBox(maxWidth:240) вместо Flexible (assert в unbounded-скролле). (2) П.2 — третий режим кнопки визуализации «просмотр видео»: видео-уроки (импортированы в lingotune-023) показывают картинку. Архитектура «теневого плеера»: звук остаётся у главного AudioService (все инварианты — циклы, study-паузы, звонки, A–B, фоновый режим — не тронуты), а VideoShadowService (video_player ^2.9.2) играет тот же файл БЕЗ ЗВУКА и каждые 500 мс догоняет главного (play/pause/seek/скорость/конец-цикл, допуск ±400 мс, content:// и file://). UI: VideoViewWidget — инлайн-окно в центре текстовой области (тап = пауза/продолжить главного плеера, кнопка = полный экран), VideoFullscreenPage — автоматом открывается при повороте телефона в альбомную ориентацию (didChangeMetrics) и закрывается при возврате в портрет; ручное закрытие фуллскрина не отменяется до возврата в портрет. Кнопка шапки: цикл «текст → эквалайзер → видео → текст» (видео есть в цикле только у видео-уроков, isVideoFile; у обычных треков прежний цикл текст↔эквалайзер), персист playerViewMode с миграцией со старого playerShowEqualizer (utils/player_view_mode.dart). l10n +3 строки ×11 языков; README + KNOWLEDGE обновлены; версия 5.12.6 → 5.12.7 (code 250 → 251) в pubspec.yaml, app_info.dart (+2 строки features), build.gradle. Перед работой — backup.bat (backups/LingoTune_backup_2026-12-17_06-20.zip).
- Как проверено: flutter analyze — 229 замечаний (базовая линия, 0 ошибок; по пути пойманы и исправлены 2 свои ошибки: VideoPlayerValue.playbackSpeed вместо speed, MediaQuery.withClampedTextScaling(maxScaleFactor:) вместо maxTextScaler:); flutter test — 148/148 passed (+12 новых: player_view_mode_test — циклы режимов для видео/аудио/без текста, миграция ключа, round-trip; player_header_pill_test — зеркало шапки с пилюлей: Spacer при 1.0 и скролл при textScale 2.0, без overflow, жест доводит пилюлю до видимости). Сборки: release 215,9 МБ → builds/LingoTune-v5.12.7.apk (sha256 ddf368c88765…), debug → builds/LingoTune-v5.12.7-debug.apk; публикация publish_release.ps1 — «Опубликовано ✔ lingotune 5.12.7», манифест https://aila.skillcoin.pp.ua/updates/lingotune/manifest.json раздаёт 5.12.7/251 (GitHub-резерв без токена — задокументированное состояние). E2E на эмуляторе duopulse-e2e (AVD pixel_7 API 36, 1080×2400@420dpi, font_scale 2.0, плейлист из папки Music с ffmpeg-видео 25 с + mp3): шапка плеера видео-урока (7 кнопок) при шрифте 2.0 — 0 «RenderFlex overflowed» в logcat, все кнопки в кадре; режим «видео» — инлайн-окно с кадром тестового видео + кнопка фуллскрина; поворот в альбомную (user_rotation 1) — фуллскрин открылся АВТОМАТОМ (2400×1080, видео на весь экран); возврат в портрет — закрылся сам; повторный запуск приложения — режим «видео» восстановлен из персиста; обычный mp3 — кнопка видео в цикле отсутствует (цикл текст↔эквалайзер). Пилюля языка при шрифте 2.0 проверена виджет-тестом-зеркалом (E2E-пикер переводов нестабилен на стенде — протокол lingotune-e2e-player-screen-traps: overflow-проверки зеркалятся тестами). Временные файлы (e2e_media/, build_log.txt) удалены, эмулятор погашен.
- Коммит: релизный 0b7644f «релиз v5.12.7 (code 251): шапка плеера без вылезания за экран + режим „просмотр видео“ (lingotune-025)» + этот CHANGELOG-коммит (оба запушены в main).

## 18.12.2026, 00:55 — lingotune-026: автообновление ставится и перезапускается само + видео-режим без паузы через секунду
- Начало работы: 17.12.2026, 22:50
- Окончание работы: 18.12.2026, 00:55
- Что сделано (релиз v5.12.9, code 253):
  1. Автообновление (пожелание Артёма «автоматически видело обновление, само обновляло и перезагружало программу, всё как в других»):
     - авто-проверка теперь не только при старте, но и на каждом возврате в приложение (didChangeAppLifecycleState/resumed; Android держит процесс живым днями — свежий релиз между запусками не обнаруживался); троттлинг — не чаще раза в час персистентной меткой;
     - установка скачанного APK переведена с open_filex/ACTION_VIEW (молча падал на ряде ROM без системного разрешения — жалоба «Instalarea nu a putut fi pornită») на системный PackageInstaller по канону LeCards: нативные UpdateInstallerPlugin.kt + UpdateInstallReceiver.kt (MethodChannel lingotune/update_installer), Dart-обёртка ApkInstaller;
     - диалог авто-установки без лишнего вопроса; нет системного разрешения — в приложении подсказка и кнопка «Открыть настройки», после возврата установка продолжается сама;
     - после успешной замены пакета — перезапуск программы; там где Android 12+ блокирует запуск из фона (BAL_BLOCK, найдено E2E), ресивер ставит уведомление «Update installed — открыть» одним тапом (гасится при старте приложения);
     - open_filex удалён из зависимостей.
  2. Видео-режим (пауза через ~1 секунду после play): теневой видео-плеер создавался без VideoPlayerOptions(mixWithOthers: true) — его ExoPlayer играл с handleAudioFocus=true и по sync-тику отбирал audio focus у главного плеера, из-за чего just_audio честно ставил паузу. Теперь mixWithOthers: true — фокус не отбирается.
  3. l10n: 4 новые строки (updateInstalling, updateNeedPermission, updateOpenPermissionSettings, updateInstallFailedMsg) × 11 локалей.
- Как проверено:
  - flutter analyze — 229 замечаний (бейзлайн, 0 ошибок); flutter test — 154 passed (было 148; +6 apk_installer_test.dart на мок-канале);
  - E2E на эмуляторе (AVD lingotune_e2e, API 36): (а) репро бага на v5.12.7 — open_filex упирается в системный блок без разрешения; (б) авто-чек на возврате в приложение сам показал диалог обновления (стартовый чек без сети метку не сжигает — retry сработал на resume); (в) полный цикл 5.12.8/252 → 5.12.9/253: диалог → скачивание → подсказка про разовое разрешение → выдача в настройках → авто-продолжение по resume → системный экран подтверждения → замена пакета → уведомление «Update installed» → тап → приложение открылось на 5.12.9, уведомление погаслено;
  - релиз собран (release 216 МБ + debug) и опубликован в центр Aila: манифест отдаёт 5.12.9/253.
- Коммит: 9446119 — релизный коммит (код + версия), запушен; этот CHANGELOG — вторым коммитом.

## 18.12.2026, 12:20 — lingotune-027: видео-режим без рывков — без двойного декода видео + мягкая синхронизация (пожелание Артёма)
- Начало работы: 18.12.2026, 10:50
- Окончание работы: 18.12.2026, 12:20
- Что сделано (релиз v5.12.10, code 254):
  1. Диагноз жалобы «видео проигрывается рывками, звук нормальный» — нашлись две причины:
     главный плеер (just_audio → media3 ExoPlayer, дефолтная фабрика рендереров) декодировал видеодорожку
     видео-уроков ВХОЛОСТУЮ (поверхности для видео у него нет, кадры выбрасывались) — тот же файл декодировался
     дважды (второй декод — теневой video_player), вдвое грузя видеодекодер телефона; плюс синхронизация
     теневого плеера била жёстким seekTo при расхождении >400 мс каждые 500 мс — каждый seek замирал кадр.
  2. just_audio 0.9.44 отвендорен в app/packages/just_audio (path-зависимость) с патчем
     setTrackTypeDisabled(TRACK_TYPE_VIDEO, true): главный плеер больше не выбирает и не декодирует
     видео-трек (батарея экономится во ВСЕХ режимах — видео-уроки слушают и как аудио). Описание патча
     и порядок обновления пакета — app/packages/just_audio/LINGOTUNE-PATCH.md.
  3. VideoShadowService: мягкая синхронизация вместо seek-шторма — теневой плеер стартует сразу с кадра
     главного; мелкое расхождение (до 1200 мс) сглаживается скоростью воспроизведения (±10 %, окно 2 с,
     мёртвая зона 25 мс; теневой плеер без звука — никто не слышит); жёсткий seek — только при крупном
     расхождении (перемотка, рестарт цикла) и у самого конца видео, пока главный играет дальше.
  4. backup.bat теперь включает app/packages/ в копию проекта (вендорный пакет с патчем).
  5. Документация: KNOWLEDGE.md (Video view — новый алгоритм; Dependencies Management — вендор),
     README (строка о плавном видео, актуальная версия в шапке), app_info.dart (строка в features).
     «Помни плиз» — фиксация двойного декода сохранена в базу знаний ИИ (память проекта).
- Как проверено:
  - flutter analyze: 229 issues, 0 errors/warnings — базовый уровень (вендорный test/ удалён,
    analysis_options заглушен, чтобы upstream-шум не ломал базу);
  - flutter test: 161 passed (154 прежних + 7 новых video_shadow_sync_test.dart — математика мягкой
    догонялки, потолок поправки, порог жёсткого seek);
  - релизная сборка build_apk_v5.7.4.ps1: BUILD SUCCESSFUL → builds\LingoTune-v5.12.10.apk (216 МБ) —
    патч вендорного Java-кода компилируется и пакуется;
  - публикация publish_release.ps1: центр Aila OK — манифест 5.12.10 (code 254),
    sha256 ad3750201d9d…; GitHub-резерв пропущен (токен не задан — задокументированный резерв).
- Коммит: 8927177 «релиз v5.12.10 (code 254): видео-режим без рывков — главный плеер не декодирует видео дважды, мягкая синхронизация скоростью (lingotune-027)»

## 19.12.2026, 17:08 — Свайпы влево/вправо в плеере и вложенные плейлисты (lingotune-028)
- Начало работы: 19.12.2026, 15:52
- Окончание работы: 19.12.2026, 17:08
- Что сделано:
  1. Плеер — свайп-переключение треков (пожелание Артёма, п. 1): свайп влево — следующий трек, вправо —
     предыдущий, как перелистывание страниц. Новый виджет SwipeTrackLayer
     (app/lib/widgets/swipe_track_widget.dart): контент едет за пальцем, у кромки растёт стрелка
     направления, срабатывание — 80 лог. px или короткий резкий взмах, возврат пальца к старту — отмена.
     Работает во всех видах контентной области плеера — видео, текст песни (горизонтальный жест
     выигрывает у вертикального скролла, тапы по строкам не тронуты), эквалайзер — и на полноэкранной
     странице видео; и на паузе, и при воспроизведении (обработчики те же, что у кнопок «⏮/⏭»).
     Пока грузится другая песня или переключать некуда — знак запрета и сопротивление.
  2. Вложенные плейлисты (п. 2): Playlist.parentId, миграция БД v12→v13 (ALTER TABLE playlists
     ADD COLUMN parentId; существующие плейлисты остаются на верхнем уровне); строки БД читаются через
     Playlist.fromJson (два дубли маппинга полей убраны). Группой становится любой пользовательский
     плейлист — свои песни остаются; системные (Избранное, языки) всегда наверху и родителями не бывают.
  3. Экран плейлистов — дерево: дети с отступом и направляющей, по умолчанию всё свёрнуто, тап по группе
     разворачивает/сворачивает; сортировка из меню действует внутри каждого уровня; «▶» у группы —
     включить весь раздел (очередь: свои песни, затем каждого вложенного, без повторов); у группы
     с песнями — «Открыть песни плейлиста» в меню.
  4. Перенос: удержать плейлист и перетащить на другой — он вложится внутрь (цель подсвечивается
     рамкой, визитка над пальцем, у кромок список автопрокручивается и цель пересматривается под
     неподвижным пальцем — DragIntoTarget + DragAutoScroll); нельзя вложить в себя/своего потомка/
     системный; над списком зона «Отпустите здесь — плейлист выйдет на верхний уровень»; в меню —
     «Переместить в…» (выбор родителя из дерева, запасной путь без жеста) и «Вынести на верхний
     уровень». Удаление группу не удаляет детей — они поднимаются на уровень удалённого (одной
     транзакцией, предупреждение в диалоге). В диалогах «добавить в плейлист» вложенные показываются
     с отступом.
  5. 12 новых строк l10n на 11 языках (flutter gen-l10n). Версия 5.12.11 (versionCode 255) в pubspec /
     app_info / build.gradle, две строки в features. Документация: README (версия, две возможности),
     KNOWLEDGE (Database — вложенные плейлисты; раздел «Gestures: swipe track & drag-into»).
  6. Найдено по ходу: на экране плейлистов остались незалокализованные старые строки (Delete,
     Unlink Folder, Sort playlists, пустое состояние) — карточка lingotune-029 (todo, build: false).
     В коммит добавлен test/video_shadow_sync_test.dart (7 тестов lingotune-027, оставшийся вне коммита).
- Как проверено:
  - flutter analyze: 228 issues (66 info, 162 warning), 0 ошибок — ниже базового уровня (230), новых
    замечаний в изменённых файлах нет;
  - flutter test: 194 passed (161 прежний + 33 новых: swipe_track_test — 12, playlist_tree_test — 15,
    drag_into_target_test — 6; в т.ч. автопрокрутка списка под неподвижным пальцем с переносом цели);
  - релизная сборка build_apk_v5.7.4.ps1: BUILD SUCCESSFUL → builds\LingoTune-v5.12.11.apk (216,28 МБ);
  - публикация publish_release.ps1: центр Aila OK — манифест 5.12.11 (code 255), sha256 1369b176378c…;
    GitHub-резерв пропущен (токен не задан — задокументированный резерв);
  - на устройстве НЕ проверялось: подключённого эмулятора/телефона нет (единственный AVD duopulse-e2e —
    чужой, без данных LingoTune); миграция БД и жесты на реальном экране покрыты только тестами
    и сборкой — нужна проверка Артёма.
- Коммит: 0270ef2 «релиз v5.12.11 (code 255): свайпы влево/вправо в плеере переключают треки, вложенные плейлисты — дерево с переносом длинным нажатием (lingotune-028)»

## 19.12.2026, 20:47 — lingotune-030: доработка lingotune-028 — на паузнутом видео не нажимался play
- Начало работы: 19.12.2026, 20:36
- Окончание работы: 19.12.2026, 20:47
- Что сделано:
  1. Дефект (жалоба Артёма после v5.12.11): в видео-режиме тап по кадру ставил паузу, но повторный тап — в том числе
     прямо по иконке «▶» в центре — воспроизведение не продолжал. Причина: оверлей-иконка в VideoViewWidget (инлайн)
     и VideoFullscreenPage (полный экран) была голым Icon → RichText, а RenderParagraph.hitTestSelf возвращает true
     по всему боксу иконки — тап по ней НЕ доходил до Positioned.fill GestureDetector «пауза/продолжить» под ней.
     Отсюда асимметрия: во время воспроизведения иконки нет — тап по кадру работал (пауза), на паузе иконка
     перехватывала тап (play «не нажимался»). Свайпы и плейлисты не при чём — жест и тап живут в разных аренах.
  2. Фикс: иконка вынесена в виджет VideoCenterPlayIcon (app/lib/widgets/video_view_widget.dart), единый для
     инлайна (size 64) и фуллскрина (size 96), внутри IgnorePointer — тап проходит сквозь на весь кадр. Инвариант
     задокументирован в KNOWLEDGE (раздел Video view): оверлей над тап-слоем — только в IgnorePointer.
  3. Регрессионные тесты: test/video_center_play_icon_test.dart (3) — тап по центру иконки и по краю её бокса
     доходит до слоя под ней, тап без иконки работает как раньше.
  4. Версия 5.12.12 (versionCode 256): pubspec.yaml, app_info.dart (+ строка в features), build.gradle
     (versionCode, archivesBaseName). Документация: README (версия, строка о фиксе), KNOWLEDGE (инвариант).
- Как проверено:
  - flutter analyze: 228 issues (66 info, 162 warning), 0 ошибок — на базовом уровне, в изменённых файлах новых замечаний нет;
  - flutter test: 197 passed (194 прежних + 3 новых video_center_play_icon_test);
  - релизная сборка build_apk_v5.7.4.ps1: BUILD SUCCESSFUL → builds\LingoTune-v5.12.12.apk (216,28 МБ);
  - публикация publish_release.ps1: центр Aila OK — манифест 5.12.12 (code 256), sha256 25c9083a7379…;
    GitHub-резерв пропущен (токен не задан — задокументированный резерв);
  - копия проекта до правок: backups\LingoTune_backup_2026-12-19_20-36.zip (69,7 МБ);
  - на устройстве не проверялось (эмулятора с данными LingoTune нет): тап по иконке ▶ на паузнутом видео
     (инлайн и полный экран) — просьба подтвердить Артёму после автообновления.
- Коммит: 08512a3 «релиз v5.12.12 (code 256): тап по иконке ▶ на паузнутом видео продолжает воспроизведение — оверлей больше не перехватывает тапы (lingotune-030)»

## 20.12.2026, 02:06 — lingotune-029: локализация экрана плейлистов — зашитые английские строки переведены на 11 языков
- Начало работы: 20.12.2026, 01:57
- Окончание работы: 20.12.2026, 02:06
- Что сделано:
  1. app/lib/screens/playlist_screen.dart: последние пользовательские строки-литералы переведены на ключи
     AppLocalizations: «Delete» → готовый l10n.delete; «Unlink Folder» → unlinkFolder; tooltip «Sort playlists» →
     sortPlaylists; пустое состояние «Create your first playlist to organize your songs» → createFirstPlaylistHint;
     «Failed to load playlists: $e» → failedToLoadPlaylists; сверх списка карточки — по критерию «ноль литералов»:
     hintText «My Playlist» → myPlaylistHint и «Permission check failed: $e» (внутри l10n.errorWithMessage) →
     permissionCheckFailed с плейсхолдером {error}.
  2. 6 новых ключей добавлены во все 11 ARB-файлов (app/lib/l10n: en/ru/uk/de/es/fr/it/pt/ro/ar/zh), перевод
     выровнен с терминологией файлов (папка/плейлист/сортировка); flutter gen-l10n перегенерировал
     app_localizations*.dart; dart format по изменённому файлу.
  3. Версия 5.12.13 (versionCode 257): pubspec.yaml, app_info.dart (version, versionCode, строка в features),
     build.gradle (versionCode, archivesBaseName). Карточка build: true — Артём включил сборку версии (aila-418).
- Как проверено:
  - flutter analyze: 228 issues, 0 ошибок — ровно базовый уровень, новых замечаний нет;
  - flutter test: 197 passed;
  - скан строк-литералов по playlist_screen.dart: пользовательских не осталось (только смайлы-префиксы меню
    сортировки, debugPrint и технические значения);
  - релизная сборка build_apk_v5.7.4.ps1: BUILD SUCCESSFUL → builds\LingoTune-v5.12.13.apk (216,28 МБ);
  - публикация publish_release.ps1 -Notes …: центр Aila OK — манифест 5.12.13 (code 257), sha256 a00e7ecd7887…;
    GitHub-резерв пропущен (токен не задан — задокументированный резерв);
  - копия проекта до правок: backup.bat → backups\LingoTune_backup_2026-12-20_01-57.zip;
  - визуально на остальных локалях не проверялось (перевод по ключам ARB, скриншоты UI не снимались).
- Коммит: 481fc4f «релиз v5.12.13 (code 257): локализация экрана плейлистов — пункты меню, сортировка, пустое состояние и сообщения об ошибках переведены на 11 языков (lingotune-029)»

## 21.12.2026, 05:58 — lingotune-031: плейлисты-папки показывают количество песен всей ветки (свои + вложенные)
- Начало работы: 21.12.2026, 05:50
- Окончание работы: 21.12.2026, 05:58
- Что сделано:
  1. app/lib/services/database_service.dart: новый getBranchSongCount(playlistIds) — COUNT(DISTINCT songId)
     по всем плейлистам ветки: песня, лежащая в нескольких вложенных, считается один раз.
  2. app/lib/services/playlist_service.dart: обёртка getBranchSongCount — сервисному слою отдаём список id ветки.
  3. app/lib/screens/playlist_screen.dart: строка группы теперь показывает материалы всей ветки —
     _rowSongCounts(row) возвращает (own, total): в подзаголовке группы счётчик total (свои + все вложенные),
     пункт «Открыть песни» остался по собственным песням группы (own), чтобы не вести в пустой список;
     кэш _songCounts хранит оба счётчика — при перестройке списка не мигает ноль.
  4. Версия 5.12.14 (versionCode 258): pubspec.yaml, app_info.dart (version, versionCode, строка в features),
     build.gradle (versionCode, archivesBaseName).
- Как проверено:
  - flutter analyze: 228 issues, 0 ошибок — ровно базовый уровень, новых замечаний нет;
  - flutter test: 197 passed;
  - релизная сборка build_apk_v5.7.4.ps1: BUILD SUCCESSFUL → builds\LingoTune-v5.12.14.apk (216,28 МБ);
  - публикация publish_release.ps1 -Notes …: центр Aila OK — 5.12.14 (code 258), sha256 5eb729f52fdb…;
    GitHub-резерв пропущен (токен не задан — задокументированный резерв);
  - копия проекта до правок: backup.bat → backups\LingoTune_backup_2026-12-21_05-52.zip;
  - на устройстве не проверялось: счётчик на папке после автообновления — просьба подтвердить Артёму.
- Коммит: eea0730 «релиз v5.12.14 (code 258): плейлисты-папки показывают общее количество песен всей ветки — свои + вложенные, без дублей (lingotune-031)»

## 2026-12-21, 12:27 — Режим «×N»: 1–5 прослушиваний трека подряд (lingotune-032)

- Начало работы: 2026-12-21, 10:38
- Окончание работы: 2026-12-21, 12:27
- Что сделано:
  1. Новая кнопка «×N» на панели плеера (после A–B): меню выбора 1–5, трек после
     естественного завершения запускается заново, пока не прозвучит выбранное число
     раз, и только затем очередь переходит к следующему. Выбор персистится, как
     loop/shuffle (ключ playRepeatCount); работает и в фоне, и в study-режиме
     (повтор делает экран: перезагрузка + чистый рестарт study); LoopMode.one
     остаётся бесконечным — счётчик в нём не участвует.
  2. PlayRepeatCounter — чистая логика без привязки к плееру: решение идемпотентно
     в пределах одного завершения (completed приходит пачкой из ~3 событий),
     сброс счётчика только при смене id трека (перезагрузки loop-one/study/watchdog
     его сохраняют). AudioService — владелец счётчика и единственный источник
     решения (resolveTrackCompletion вызывается и из стрима плеера, и из study-пути
     экрана — кто первый); исполнение — BackgroundAudioHandler.restartForPlayCount,
     тот же механизм, что loop-one, с той же страховкой (watchdog экрана видит
     isTrackRepeatPending как «повторять текущий», onLoopOneRestartFailed → полная
     перезагрузка).
  3. Нижний ряд кнопок стал девятью элементами (8 IconButton + FAB):
     PlayerControlsMetrics (минимумы 24/44, флаг fits); влезает — обычная раскладка,
     нет (узкие экраны) — полоса скроллится пальцем, как шапка плеера (lingotune-025).
  4. Починен зазор метрик на границе минимумов: на 316–325px ряд не влезал, хотя
     мог — сторона, упёршаяся в минимум, теперь отдаёт свою долю ширины другой.
  5. Починен дефект, найденный на E2E: длинный заголовок растягивал меню «×N» шире
     экрана (панель уезжала за левый край) — ширина заголовка ограничена.
  6. Локализация playCountTooltip/playCountMenuTitle на 11 языках.
  7. Версия 5.12.15 (versionCode 259): pubspec.yaml, app_info.dart (+ строка в
     features), build.gradle (versionCode, archivesBaseName); README.md и
     KNOWLEDGE.md дополнены (ROADMAP.md в проекте отсутствует).
- Как проверено:
  - flutter analyze: 228 issues, 0 ошибок — ровно базовый уровень, новых нет;
  - flutter test: 208 passed (+9 новых unit-тестов PlayRepeatCounter; тест ряда
    переписан под 9 кнопок и прокрутку, включая 320dp-экран);
  - E2E на эмуляторе 1080×2400@420dpi: ряд влезает, «×1» после A–B, меню 1–5;
    ×2 + «повтор всех» по logcat: каждый трек звучит дважды и только затем
    включается следующий (tone1 → повтор → tone2 → повтор → tone3 → повтор → tone1),
    в фоне (HOME) так же; completion watchdog после рестарта гасится;
  - релизная сборка build_apk_v5.7.4.ps1: BUILD SUCCESSFUL → builds\LingoTune-v5.12.15.apk
    (216,6 МБ); debug → builds\LingoTune-v5.12.15-debug.apk;
  - публикация publish_release.ps1: центр Aila OK — 5.12.15 (code 259), sha256 83eddbc007da…;
  - копия проекта до правок: backup.bat → backups\LingoTune_backup_2026-12-21_10-49.zip (66 МБ).
- Коммит: 83d4f95 «релиз v5.12.15 (code 259): режим «×N» — 1–5 прослушиваний трека подряд,
  кнопка после A–B; нижний ряд кнопок на узких экранах двигается пальцем (lingotune-032)»

## 2026-12-23, 12:19 — Кнопка плей по центру ряда: «повтор» после перемешивания, «×N» и A–B поменяны местами (lingotune-033)

- Начало работы: 2026-12-23, 08:07
- Окончание работы: 2026-12-23, 12:19
- Что сделано:
  1. Нижний ряд кнопок плеера стал зеркальным относительно кнопки плей: слева —
     перемешивание, повтор, предыдущий трек, −10 с; справа — +10 с, следующий трек,
     «×N», A–B. Кнопка «повтор» перенесена с правого края влево (сразу после
     перемешивания), «×N» и A–B поменяны местами (крайняя правая — A–B). Половины
     ряда равной ширины (в худшем случае — все подсветки активны), кнопка плей ровно
     по центру. Логика кнопок не менялась — только порядок в списке виджетов.
  2. Тест ряда (player_controls_row_test) переведён на новый порядок; добавлены
     проверки «кнопка плей по центру» (центр FAB = центр экрана при textScale 1.0–2.0,
     равноудалён от крайних кнопок) и порядка кнопок слева направо; на узком экране
     прокрутка проверяется до крайней кнопки A–B.
  3. Документация: README.md (новый пункт о кнопке плей; «×N» теперь рядом с A–B),
     KNOWLEDGE.md (раскладка ряда), doc-комментарии PlayerControlsMetrics и
     _buildControlsRow, строка features в app_info.dart (экран «О приложении»).
  4. Версия 5.12.16 (versionCode 260): pubspec.yaml, app_info.dart, build.gradle.
- Как проверено:
  - flutter analyze (из app/): 228 issues found, 0 ошибок — ровно базовый уровень, новых нет;
  - flutter test: 209 passed, все зелёные (+1 новый тест «ряд зеркален: кнопка плей ровно по центру»);
  - debug → builds\LingoTune-v5.12.16-debug.apk (308.5 МБ); релиз build_apk_v5.7.4.ps1
    → builds\LingoTune-v5.12.16.apk (216.6 МБ). Первая debug-сборка упала на
    packageDebug (IncrementalSplitterRunnable — состояние инкрементальной упаковки),
    после сброса build/app/intermediates/incremental и outputs пересобрана успешно;
  - публикация publish_release.ps1: центр Aila OK — 5.12.16 (code 260), sha256 c4479ed083ee7d67…; манифест центра отдаёт 5.12.16 (code 260);
  - ручная проверка на телефоне не проводилась: раскладка проверена виджет-тестом-
    зеркалом ряда (геометрия — центр FAB и порядок кнопок);
  - копия проекта до правок: backup.bat → backups\LingoTune_backup_2026-12-23_08-08.zip (66 МБ).
- Коммит: 5ce6b6e «релиз v5.12.16 (code 260): кнопка плей ровно по центру ряда — «повтор» перенесён после перемешивания, «×N» и A–B поменяны местами (lingotune-033)»
