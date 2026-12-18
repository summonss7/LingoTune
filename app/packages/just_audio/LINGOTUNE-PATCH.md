# LingoTune: локальный патч just_audio

Вендорная копия пакета [just_audio 0.9.44](https://pub.dev/packages/just_audio),
подключена path-зависимостью из `app/pubspec.yaml`.

## Отличие от pub.dev-версии 0.9.44

Одно. `android/src/main/java/com/ryanheise/just_audio/AudioPlayer.java`,
метод `ensurePlayerInitialized()`: в цепочку `setTrackSelectionParameters`
добавлен вызов

```java
.setTrackTypeDisabled(C.TRACK_TYPE_VIDEO, true)
```

— главный плеер не выбирает и не декодирует видео-дорожку. Поверхности для
видео у него нет, кадры всё равно выбрасывались, но media3 честно гонял
видеодекодер вхолостую. В режиме «просмотр видео» тот же файл декодировал
ещё и теневой `video_player` — двойной декод перегружал видеодекодер
телефона, картинка шла рывками при нормальном звуке (lingotune-027).
Патч убирает холостой декод целиком и экономит батарею во всех режимах
(LingoTune играет видео-уроки и вне видео-режима: текст/эквалайзер).

## Как обновлять just_audio

1. Скопировать новую версию пакета из pub-cache поверх этой папки
   (без `example/`, `.github/`, `.dart_tool/`).
2. Заново наложить патч из раздела выше (поиск по `lingotune-027`
   в `AudioPlayer.java`).
3. `cd app && flutter pub get`, затем `flutter analyze` + `flutter test`.
