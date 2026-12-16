import "dart:async";

import "package:flutter/material.dart";
import "package:website/spindle/spindle_ancillary.dart";
import "package:website/spindle/spindle_favicon.dart";
import "package:website/spindle/spindle_feature_section.dart";
import "package:website/spindle/spindle_features_data.dart";
import "package:website/spindle/spindle_header.dart";
import "package:website/spindle/spindle_hero.dart";
import "package:website/spindle/spindle_theme.dart";

/// Standalone responsive marketing showcase page for Spindle (`/spindle`).
class SpindlePage extends StatefulWidget {
  static const routeName = "/spindle";

  const SpindlePage({super.key});

  @override
  State<SpindlePage> createState() => _SpindlePageState();
}

class _SpindlePageState extends State<SpindlePage> {
  final _scrollController = ScrollController();
  final GlobalKey _featuresKey = GlobalKey();
  final GlobalKey _highlightsKey = GlobalKey();
  final GlobalKey _superEditorKey = GlobalKey();
  late final Map<String, GlobalKey> _chapterKeys = {
    for (final chapter in SpindleCatalog.chapters) chapter.id: GlobalKey(),
  };

  var _isScrolled = false;
  var _isMobileMenuOpen = false;

  @override
  void initState() {
    super.initState();
    setSpindleFavicon();
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    restoreDefaultFavicon();
    _scrollController
      ..removeListener(_onScroll)
      ..dispose();
    super.dispose();
  }

  void _onScroll() {
    final scrolled = _scrollController.hasClients && _scrollController.offset > 12;
    if (scrolled != _isScrolled) {
      setState(() => _isScrolled = scrolled);
    }
  }

  void _scrollToTop() {
    if (_isMobileMenuOpen) {
      setState(() => _isMobileMenuOpen = false);
    }
    if (!_scrollController.hasClients) {
      return;
    }
    unawaited(
      _scrollController.animateTo(
        0,
        duration: const Duration(milliseconds: 500),
        curve: Curves.easeOutCubic,
      ),
    );
  }

  void _scrollToKey(GlobalKey key) {
    final targetContext = key.currentContext;
    if (targetContext == null) {
      return;
    }
    unawaited(
      Scrollable.ensureVisible(
        targetContext,
        duration: const Duration(milliseconds: 520),
        curve: Curves.easeOutCubic,
        alignment: 0.04,
      ),
    );
  }

  void _jumpToChapter(String chapterId) {
    final key = _chapterKeys[chapterId];
    if (key != null) {
      _scrollToKey(key);
    }
  }

  void _navigateToSuperEditorHome() {
    if (Navigator.of(context).canPop()) {
      Navigator.of(context).pop();
      return;
    }
    unawaited(Navigator.of(context).pushReplacementNamed("/"));
  }

  @override
  Widget build(BuildContext context) {
    final isCompactHeader = SpindleTheme.isCompactHeader(context);
    if (!isCompactHeader && _isMobileMenuOpen) {
      _isMobileMenuOpen = false;
    }

    return Title(
      title: "Spindle — Where every team conversation moves in sync.",
      color: SpindleTheme.brandDeep,
      child: Scaffold(
        backgroundColor: SpindleTheme.canvas,
        body: SelectionArea(
          child: Stack(
            children: [
              // Main scrollable document
              Column(
                children: [
                  // Reserve space for the sticky top header
                  SizedBox(height: SpindleTheme.isMobile(context) ? 64 : 74),
                  Expanded(
                    child: SingleChildScrollView(
                      controller: _scrollController,
                      child: Column(
                        children: [
                          SpindleHero(
                            onExploreFeatures: () => _scrollToKey(_featuresKey),
                            onJumpToSuperEditor: () => _scrollToKey(_superEditorKey),
                          ),
                          KeyedSubtree(
                            key: _featuresKey,
                            child: SpindleFeaturesIntro(
                              onJumpToChapter: _jumpToChapter,
                            ),
                          ),
                          for (var i = 0; i < SpindleCatalog.chapters.length; i++)
                            KeyedSubtree(
                              key: _chapterKeys[SpindleCatalog.chapters[i].id],
                              child: SpindleFeatureChapterSection(
                                chapter: SpindleCatalog.chapters[i],
                                chapterIndex: i,
                              ),
                            ),
                          KeyedSubtree(
                            key: _highlightsKey,
                            child: const SpindleHighlightsSection(),
                          ),
                          KeyedSubtree(
                            key: _superEditorKey,
                            child: SpindleSuperEditorSection(
                              onExploreSuperEditor: _navigateToSuperEditorHome,
                            ),
                          ),
                          SpindleFooter(
                            onJumpToChapter: _jumpToChapter,
                            onJumpToHighlights: () => _scrollToKey(_highlightsKey),
                            onExploreSuperEditor: _navigateToSuperEditorHome,
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),

              // Dimmed full-screen scrim behind the mobile drawer
              if (_isMobileMenuOpen)
                Positioned.fill(
                  top: SpindleTheme.isMobile(context) ? 64 : 74,
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () => setState(() => _isMobileMenuOpen = false),
                    child: ColoredBox(
                      color: SpindleTheme.brandDeep.withValues(alpha: 0.45),
                    ),
                  ),
                ),

              // Mobile slide-down menu panel
              if (_isMobileMenuOpen)
                Positioned(
                  top: SpindleTheme.isMobile(context) ? 64 : 74,
                  left: 0,
                  right: 0,
                  child: SpindleMobileMenu(
                    onFeaturesTap: () => _scrollToKey(_featuresKey),
                    onHighlightsTap: () => _scrollToKey(_highlightsKey),
                    onCommunityTap: () => _scrollToKey(_superEditorKey),
                    onBackToSuperEditor: _navigateToSuperEditorHome,
                    onClose: () => setState(() => _isMobileMenuOpen = false),
                  ),
                ),

              // Sticky top header
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                child: SpindleHeader(
                  isScrolled: _isScrolled,
                  isMobileMenuOpen: _isMobileMenuOpen,
                  onLogoTap: _scrollToTop,
                  onFeaturesTap: () => _scrollToKey(_featuresKey),
                  onHighlightsTap: () => _scrollToKey(_highlightsKey),
                  onCommunityTap: () => _scrollToKey(_superEditorKey),
                  onToggleMobileMenu: () => setState(() => _isMobileMenuOpen = !_isMobileMenuOpen),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
