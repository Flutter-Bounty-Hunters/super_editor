import "dart:async";
import "dart:js_interop";

import "package:material_ui/material_ui.dart";
import "package:web/web.dart" as web;
import "package:website/shims/dart_ui.dart" as ui;
import "package:website/super_docs/super_docs_theme.dart";

/// Renders a crisp, silent, seamlessly looping MP4 feature clip via an HTML `<video>`
/// element with automatic viewport pause/resume and hover playback controls.
class SuperDocsFeatureVideo extends StatefulWidget {
  const SuperDocsFeatureVideo({
    super.key,
    required this.videoUrl,
    required this.aspectRatio,
    this.semanticLabel,
    this.borderRadius = SuperDocsTheme.frameRadius,
    this.canvasColor = SuperDocsTheme.videoCanvas,
  });

  final String videoUrl;
  final double aspectRatio;
  final String? semanticLabel;
  final double borderRadius;
  final Color canvasColor;

  @override
  State<SuperDocsFeatureVideo> createState() => _SuperDocsFeatureVideoState();
}

class _SuperDocsFeatureVideoState extends State<SuperDocsFeatureVideo> {
  static var _nextViewId = 0;

  late final String _viewType;
  late final web.HTMLVideoElement _videoElement;
  web.IntersectionObserver? _observer;

  var _isHovered = false;
  var _isManuallyPaused = false;
  var _isVisible = true;

  String get _cssBackgroundColor {
    final hex = (widget.canvasColor.toARGB32() & 0x00FFFFFF).toRadixString(16).padLeft(6, "0");
    return "#$hex";
  }

  @override
  void initState() {
    super.initState();
    _viewType = "super-docs-feature-video-${_nextViewId++}";

    _videoElement = (web.document.createElement("video") as web.HTMLVideoElement)
      ..src = widget.videoUrl
      ..autoplay = true
      ..loop = true
      ..muted = true
      ..playsInline = true
      ..controls = false
      ..preload = "auto"
      ..setAttribute("muted", "")
      ..setAttribute("playsinline", "")
      ..setAttribute("autoplay", "")
      ..setAttribute("loop", "");

    _videoElement.style
      ..width = "100%"
      ..height = "100%"
      ..objectFit = "contain"
      ..display = "block"
      ..backgroundColor = _cssBackgroundColor
      ..pointerEvents = "none";

    if (widget.semanticLabel != null) {
      _videoElement.setAttribute("aria-label", widget.semanticLabel!);
    }

    ui.platformViewRegistry.registerViewFactory(_viewType, (int viewId) {
      return _videoElement;
    });

    _setupVisibilityObserver();
  }

  void _setupVisibilityObserver() {
    void onIntersect(
      JSArray<web.IntersectionObserverEntry> entries,
      web.IntersectionObserver observer,
    ) {
      final list = entries.toDart;
      if (list.isEmpty) {
        return;
      }

      final isIntersecting = list.last.isIntersecting;
      _isVisible = isIntersecting;
      if (isIntersecting && !_isManuallyPaused) {
        unawaited(_safePlay());
      } else if (!isIntersecting) {
        _videoElement.pause();
      }
    }

    _observer = web.IntersectionObserver(
      onIntersect.toJS,
      web.IntersectionObserverInit(threshold: 0.1.toJS),
    )..observe(_videoElement);
  }

  Future<void> _safePlay() async {
    try {
      await _videoElement.play().toDart;
    } catch (_) {
      // Autoplay rejections are harmless when the browser blocks playback before interaction.
    }
  }

  @override
  void didUpdateWidget(covariant SuperDocsFeatureVideo oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.videoUrl != widget.videoUrl) {
      _isManuallyPaused = false;
      _videoElement
        ..src = widget.videoUrl
        ..currentTime = 0
        ..load();
      if (_isVisible) {
        unawaited(_safePlay());
      }
    }
  }

  @override
  void dispose() {
    _observer?.disconnect();
    _videoElement.pause();
    super.dispose();
  }

  void _togglePlayPause() {
    setState(() {
      _isManuallyPaused = !_isManuallyPaused;
      if (_isManuallyPaused) {
        _videoElement.pause();
      } else {
        unawaited(_safePlay());
      }
    });
  }

  void _replay() {
    setState(() {
      _isManuallyPaused = false;
      _videoElement.currentTime = 0;
      unawaited(_safePlay());
    });
  }

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      onEnter: (_) => setState(() => _isHovered = true),
      onExit: (_) => setState(() => _isHovered = false),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(widget.borderRadius),
        child: AspectRatio(
          aspectRatio: widget.aspectRatio,
          child: ColoredBox(
            color: widget.canvasColor,
            child: Stack(
              fit: StackFit.expand,
              children: [
                HtmlElementView(viewType: _viewType),
                // Transparent hit surface keeps wheel scrolling in Flutter and allows tap-to-toggle.
                Positioned.fill(
                  child: GestureDetector(
                    behavior: HitTestBehavior.translucent,
                    onTap: _togglePlayPause,
                  ),
                ),
                Positioned(
                  right: 12,
                  bottom: 12,
                  child: AnimatedOpacity(
                    duration: const Duration(milliseconds: 180),
                    opacity: _isHovered || _isManuallyPaused ? 1.0 : 0.0,
                    child: IgnorePointer(
                      ignoring: !_isHovered && !_isManuallyPaused,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: SuperDocsTheme.inkStrong.withValues(alpha: 0.86),
                          borderRadius: BorderRadius.circular(SuperDocsTheme.pillRadius),
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.14),
                          ),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              _ControlPillButton(
                                icon: _isManuallyPaused ? Icons.play_arrow_rounded : Icons.pause_rounded,
                                tooltip: _isManuallyPaused ? "Play demo" : "Pause demo",
                                onTap: _togglePlayPause,
                              ),
                              const SizedBox(width: 2),
                              _ControlPillButton(
                                icon: Icons.replay_rounded,
                                tooltip: "Replay from start",
                                onTap: _replay,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ControlPillButton extends StatelessWidget {
  const _ControlPillButton({
    required this.icon,
    required this.tooltip,
    required this.onTap,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(5),
            child: Icon(
              icon,
              size: 16,
              color: Colors.white,
            ),
          ),
        ),
      ),
    );
  }
}
