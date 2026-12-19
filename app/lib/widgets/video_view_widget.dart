import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';

import '../services/video_shadow_service.dart';
import 'package:lingotune/l10n/app_localizations.dart';

import 'swipe_track_widget.dart';

/// Инлайн-виджет режима «просмотр видео» (lingotune-025): видео тем же
/// кадром, что и звук главного плеера, в центре текстовой области.
///
/// Тап — пауза/продолжить (через главный плеер, не через теневой —
/// звуком всё равно управляет только AudioService), кнопка в углу —
/// полный экран (или он откроется сам при повороте в альбомную).
///
/// Единственный «владелец» жизненного цикла теневого плеера: при
/// размонтировании (смена режима/песни) глушит декодер — фуллскрин-страница
/// этого НЕ делает, потому что под ней этот виджет остаётся смонтирован.
class VideoViewWidget extends StatefulWidget {
  const VideoViewWidget({
    super.key,
    required this.videoShadow,
    required this.videoPath,
    required this.onOpenFullscreen,
    required this.onTogglePlayback,
  });

  final VideoShadowService videoShadow;
  final String videoPath;
  final VoidCallback onOpenFullscreen;
  final VoidCallback onTogglePlayback;

  @override
  State<VideoViewWidget> createState() => _VideoViewWidgetState();
}

class _VideoViewWidgetState extends State<VideoViewWidget> {
  @override
  void initState() {
    super.initState();
    widget.videoShadow.switchTo(widget.videoPath);
  }

  @override
  void didUpdateWidget(VideoViewWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Смена песни внутри видео-режима — переключаем теневой плеер.
    if (oldWidget.videoPath != widget.videoPath) {
      widget.videoShadow.switchTo(widget.videoPath);
    }
  }

  @override
  void dispose() {
    // Ушли из видео-режима — декодер без зрителя лишь жжёт батарею.
    widget.videoShadow.stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<VideoShadowStatus>(
      valueListenable: widget.videoShadow.status,
      builder: (context, status, _) {
        final controller = widget.videoShadow.controller;
        switch (status) {
          case VideoShadowStatus.ready:
            if (controller == null) {
              return const Center(child: CircularProgressIndicator());
            }
            return AnimatedBuilder(
              animation: controller,
              builder: (context, _) {
                return Container(
                  color: Colors.black,
                  alignment: Alignment.center,
                  padding: const EdgeInsets.all(12),
                  child: AspectRatio(
                    aspectRatio: controller.value.aspectRatio == 0
                        ? 16 / 9
                        : controller.value.aspectRatio,
                    child: Stack(
                      fit: StackFit.passthrough,
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(12),
                          child: VideoPlayer(controller),
                        ),
                        Positioned.fill(
                          child: GestureDetector(
                            behavior: HitTestBehavior.opaque,
                            onTap: widget.onTogglePlayback,
                          ),
                        ),
                        if (!controller.value.isPlaying)
                          const VideoCenterPlayIcon(),
                        Positioned(
                          right: 8,
                          bottom: 8,
                          child: _FullscreenHintButton(
                              onTap: widget.onOpenFullscreen,
                              tooltip: AppLocalizations.of(context)!
                                  .openVideoFullscreenTooltip),
                        ),
                      ],
                    ),
                  ),
                );
              },
            );
          case VideoShadowStatus.error:
            return Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.videocam_off,
                      size: 48, color: Colors.white38),
                  const SizedBox(height: 8),
                  Text(
                    AppLocalizations.of(context)!.videoUnavailable,
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: Theme.of(context).colorScheme.onSurfaceVariant),
                  ),
                ],
              ),
            );
          case VideoShadowStatus.idle:
          case VideoShadowStatus.loading:
            return const Center(child: CircularProgressIndicator());
        }
      },
    );
  }
}

/// Кнопка-подсказка «полный экран» в правом нижнем углу инлайн-видео.
class _FullscreenHintButton extends StatelessWidget {
  const _FullscreenHintButton({required this.onTap, required this.tooltip});

  final VoidCallback onTap;
  final String tooltip;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: Colors.black26,
        shape: const CircleBorder(),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(8),
            child: Icon(Icons.fullscreen,
                size: 22, color: Colors.white.withValues(alpha: 0.85)),
          ),
        ),
      ),
    );
  }
}

/// Полноэкранная страница видео (lingotune-025): открывается автоматически
/// при повороте телефона в альбомную ориентацию в видео-режиме (и кнопкой в
/// углу инлайн-видео); обратно в портрет её закрывает экран плеера.
///
/// НЕ глушит теневой плеер при закрытии — под ней остаётся смонтированный
/// [VideoViewWidget], которому декодер ещё нужен.
class VideoFullscreenPage extends StatefulWidget {
  const VideoFullscreenPage({
    super.key,
    required this.videoShadow,
    required this.videoPath,
    required this.onTogglePlayback,
    this.onSwipeNext,
    this.onSwipePrevious,
    this.canSwipeNext,
    this.canSwipePrevious,
  });

  final VideoShadowService videoShadow;
  final String videoPath;
  final VoidCallback onTogglePlayback;

  /// Свайп влево/вправо — следующий/предыдущий трек (lingotune-028).
  /// Без обоих обработчиков слой жеста не монтируется.
  final VoidCallback? onSwipeNext;
  final VoidCallback? onSwipePrevious;
  final bool Function()? canSwipeNext;
  final bool Function()? canSwipePrevious;

  @override
  State<VideoFullscreenPage> createState() => _VideoFullscreenPageState();
}

class _VideoFullscreenPageState extends State<VideoFullscreenPage> {
  @override
  void initState() {
    super.initState();
    // Обычно теневой плеер уже подключен инлайн-виджетом; switchTo — no-op,
    // но подстраховывает вход в фуллскрин до первого монтирования инлайна.
    widget.videoShadow.switchTo(widget.videoPath);
  }

  @override
  Widget build(BuildContext context) {
    if (widget.onSwipeNext == null && widget.onSwipePrevious == null) {
      return Scaffold(backgroundColor: Colors.black, body: _buildBody());
    }
    return Scaffold(
      backgroundColor: Colors.black,
      // Свайп влево/вправо — следующий/предыдущий трек (lingotune-028). Слой
      // вокруг всего тела: работает и пока кадр грузится, и при ошибке видео.
      body: SwipeTrackLayer(
        onSwipeNext: widget.onSwipeNext!,
        onSwipePrevious: widget.onSwipePrevious!,
        canSwipeNext: () => widget.canSwipeNext?.call() ?? true,
        canSwipePrevious: () => widget.canSwipePrevious?.call() ?? true,
        child: _buildBody(),
      ),
    );
  }

  /// Кадр видео во всех состояниях теневого плеера (готов, грузится,
  /// ошибка) — общее тело полноэкранной страницы со свайпом и без.
  Widget _buildBody() {
    return ValueListenableBuilder<VideoShadowStatus>(
      valueListenable: widget.videoShadow.status,
      builder: (context, status, _) {
        final controller = widget.videoShadow.controller;
        switch (status) {
          case VideoShadowStatus.ready:
            if (controller == null) {
              return const Center(child: CircularProgressIndicator());
            }
            return AnimatedBuilder(
              animation: controller,
              builder: (context, _) {
                return Stack(
                  fit: StackFit.expand,
                  children: [
                    Center(
                      child: AspectRatio(
                        aspectRatio: controller.value.aspectRatio == 0
                            ? 16 / 9
                            : controller.value.aspectRatio,
                        child: VideoPlayer(controller),
                      ),
                    ),
                    Positioned.fill(
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: widget.onTogglePlayback,
                      ),
                    ),
                    if (!controller.value.isPlaying)
                      const VideoCenterPlayIcon(size: 96),
                    Positioned(
                      top: 8,
                      right: 8,
                      child: _CloseButton(
                          onTap: () => Navigator.of(context).pop(),
                          tooltip: AppLocalizations.of(context)!.close),
                    ),
                  ],
                );
              },
            );
          case VideoShadowStatus.error:
            return Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.videocam_off,
                      size: 64, color: Colors.white38),
                  const SizedBox(height: 8),
                  Text(
                    AppLocalizations.of(context)!.videoUnavailable,
                    style: Theme.of(context)
                        .textTheme
                        .bodyLarge
                        ?.copyWith(color: Colors.white54),
                  ),
                ],
              ),
            );
          case VideoShadowStatus.idle:
          case VideoShadowStatus.loading:
            return const Center(child: CircularProgressIndicator());
        }
      },
    );
  }
}

/// Центральная иконка «▶» поверх паузнутого видео (инлайн и фуллскрин).
///
/// Обязательна в [IgnorePointer] (lingotune-030): голый Icon (RichText)
/// сам перехватывает тапы по своему боксу (RenderParagraph.hitTestSelf →
/// true), и тап ровно по «▶» не доходил до GestureDetector'а под ним —
/// пауза по тапу работала, а возобновление — нет. Иконка — индикатор,
/// а не кнопка: кликает вся площадь кадра.
class VideoCenterPlayIcon extends StatelessWidget {
  const VideoCenterPlayIcon({super.key, this.size = 64});

  final double size;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Center(
        child: Icon(Icons.play_arrow,
            size: size, color: Colors.white.withValues(alpha: 0.6)),
      ),
    );
  }
}

/// Кнопка «закрыть» фуллскрина поверх видео.
class _CloseButton extends StatelessWidget {
  const _CloseButton({required this.onTap, required this.tooltip});

  final VoidCallback onTap;
  final String tooltip;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: Colors.black26,
        shape: const CircleBorder(),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: const Padding(
            padding: EdgeInsets.all(10),
            child: Icon(Icons.close, size: 26, color: Colors.white),
          ),
        ),
      ),
    );
  }
}
