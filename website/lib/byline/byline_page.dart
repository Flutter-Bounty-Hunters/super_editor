import "dart:async";

import "package:flutter/material.dart";
import "package:website/byline/byline_ancillary.dart";
import "package:website/byline/byline_favicon.dart";
import "package:website/byline/byline_feature_section.dart";
import "package:website/byline/byline_features_data.dart";
import "package:website/byline/byline_header.dart";
import "package:website/byline/byline_hero.dart";
import "package:website/byline/byline_theme.dart";

/// Marketing showcase webpage for Byline ("Premium independent publishing"),
/// an editorial story editor built with Flutter and Super Editor.
class BylinePage extends StatefulWidget {
  static const routeName = "/byline";

  const BylinePage({super.key});

  @override
  State<BylinePage> createState() => _BylinePageState();
}

class _BylinePageState extends State<BylinePage> {
  final _scrollController = ScrollController();

  final GlobalKey _featuresKey = GlobalKey();
  final GlobalKey _whyBylineKey = GlobalKey();
  final GlobalKey _superEditorKey = GlobalKey();
  final Map<String, GlobalKey> _chapterKeys = {
    for (final chapter in BylineCatalog.chapters) chapter.id: GlobalKey(),
  };

  var _isMenuOpen = false;
  var _isScrolled = false;

  @override
  void initState() {
    super.initState();
    setBylineFavicon();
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
    setState(() => _isMenuOpen = false);
    if (!_scrollController.hasClients) {
      return;
    }
    unawaited(
      _scrollController.animateTo(
        0,
        duration: const Duration(milliseconds: 450),
        curve: Curves.easeOutCubic,
      ),
    );
  }

  void _scrollToKey(GlobalKey key) {
    setState(() => _isMenuOpen = false);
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

  void _scrollToPublishing() {
    final key = _chapterKeys["publishing"];
    if (key != null) {
      _scrollToKey(key);
    }
  }

  void _navigateHome() {
    setState(() => _isMenuOpen = false);
    unawaited(Navigator.of(context).pushReplacementNamed("/"));
  }

  @override
  Widget build(BuildContext context) {
    final isCompactHeader = BylineTheme.isCompactHeader(context);
    if (!isCompactHeader && _isMenuOpen) {
      _isMenuOpen = false;
    }

    return Title(
      title: "Byline — Premium independent publishing",
      color: BylineTheme.inkStrong,
      child: Scaffold(
        backgroundColor: BylineTheme.canvas,
        body: DefaultTextStyle.merge(
          style: BylineTheme.sansStyle(
            fontSize: 16,
            height: 1.55,
            color: BylineTheme.ink,
          ),
          child: Column(
            children: [
              BylineHeader(
                isCompact: isCompactHeader,
                isMenuOpen: _isMenuOpen,
                isScrolled: _isScrolled,
                onToggleMenu: () => setState(() => _isMenuOpen = !_isMenuOpen),
                onLogoTap: _scrollToTop,
                onFeaturesTap: () => _scrollToKey(_featuresKey),
                onPublishingTap: _scrollToPublishing,
                onWhyBylineTap: () => _scrollToKey(_whyBylineKey),
              ),
              Expanded(
                child: Stack(
                  children: [
                    Scrollbar(
                      controller: _scrollController,
                      child: SingleChildScrollView(
                        controller: _scrollController,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            BylineHero(
                              onExploreFeaturesTap: () => _scrollToKey(_featuresKey),
                              onSuperEditorTap: () => _scrollToKey(_superEditorKey),
                            ),
                            KeyedSubtree(
                              key: _featuresKey,
                              child: BylineFeaturesIntro(
                                onChapterTap: (chapterId) {
                                  final key = _chapterKeys[chapterId];
                                  if (key != null) {
                                    _scrollToKey(key);
                                  }
                                },
                              ),
                            ),
                            for (var c = 0; c < BylineCatalog.chapters.length; c++)
                              KeyedSubtree(
                                key: _chapterKeys[BylineCatalog.chapters[c].id],
                                child: BylineChapterSection(
                                  chapter: BylineCatalog.chapters[c],
                                  chapterIndex: c,
                                ),
                              ),
                            KeyedSubtree(
                              key: _whyBylineKey,
                              child: const BylineHighlightsSection(),
                            ),
                            KeyedSubtree(
                              key: _superEditorKey,
                              child: BylineSuperEditorSection(
                                onBackToHome: _navigateHome,
                              ),
                            ),
                            BylineFooter(
                              onBackToHome: _navigateHome,
                              onFeaturesTap: () => _scrollToKey(_featuresKey),
                              onPublishingTap: _scrollToPublishing,
                              onWhyBylineTap: () => _scrollToKey(_whyBylineKey),
                              onSuperEditorTap: () => _scrollToKey(_superEditorKey),
                            ),
                          ],
                        ),
                      ),
                    ),
                    if (isCompactHeader && _isMenuOpen) ...[
                      Positioned.fill(
                        child: GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: () => setState(() => _isMenuOpen = false),
                          child: ColoredBox(
                            color: Colors.black.withValues(alpha: 0.48),
                          ),
                        ),
                      ),
                      Positioned(
                        top: 0,
                        left: 0,
                        right: 0,
                        child: BylineMobileMenu(
                          onFeaturesTap: () => _scrollToKey(_featuresKey),
                          onPublishingTap: _scrollToPublishing,
                          onWhyBylineTap: () => _scrollToKey(_whyBylineKey),
                          onSuperEditorTap: () => _scrollToKey(_superEditorKey),
                          onBackToHomeTap: _navigateHome,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
