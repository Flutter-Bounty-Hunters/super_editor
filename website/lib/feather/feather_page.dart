import "dart:async";

import "package:flutter/material.dart";
import "package:website/feather/feather_ancillary.dart";
import "package:website/feather/feather_favicon.dart";
import "package:website/feather/feather_feature_section.dart";
import "package:website/feather/feather_features_data.dart";
import "package:website/feather/feather_header.dart";
import "package:website/feather/feather_hero.dart";
import "package:website/feather/feather_theme.dart";

/// Marketing showcase webpage for Feather ("Your feather-light rich text editor."),
/// a structured rich text editor built with Flutter and Super Editor.
class FeatherPage extends StatefulWidget {
  static const routeName = "/feather";

  const FeatherPage({super.key});

  @override
  State<FeatherPage> createState() => _FeatherPageState();
}

class _FeatherPageState extends State<FeatherPage> {
  final _scrollController = ScrollController();

  final GlobalKey _featuresKey = GlobalKey();
  final GlobalKey _whyFeatherKey = GlobalKey();
  final GlobalKey _superEditorKey = GlobalKey();
  final Map<String, GlobalKey> _chapterKeys = {
    for (final chapter in FeatherCatalog.chapters) chapter.id: GlobalKey(),
  };

  var _isMenuOpen = false;
  var _isScrolled = false;

  @override
  void initState() {
    super.initState();
    setFeatherFavicon();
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

  void _navigateHome() {
    setState(() => _isMenuOpen = false);
    unawaited(Navigator.of(context).pushReplacementNamed("/"));
  }

  @override
  Widget build(BuildContext context) {
    final isCompactHeader = FeatherTheme.isCompactHeader(context);
    if (!isCompactHeader && _isMenuOpen) {
      _isMenuOpen = false;
    }

    return Title(
      title: "Feather — Your feather-light rich text editor.",
      color: FeatherTheme.navy,
      child: Scaffold(
        backgroundColor: FeatherTheme.canvas,
        body: DefaultTextStyle.merge(
          style: FeatherTheme.sansStyle(
            fontSize: 16,
            height: 1.55,
            color: FeatherTheme.ink,
          ),
          child: Column(
            children: [
              FeatherHeader(
                isCompact: isCompactHeader,
                isMenuOpen: _isMenuOpen,
                isScrolled: _isScrolled,
                onToggleMenu: () => setState(() => _isMenuOpen = !_isMenuOpen),
                onLogoTap: _scrollToTop,
                onFeaturesTap: () => _scrollToKey(_featuresKey),
                onWhyFeatherTap: () => _scrollToKey(_whyFeatherKey),
                onCommunityTap: () => _scrollToKey(_superEditorKey),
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
                            FeatherHero(
                              onExploreFeaturesTap: () => _scrollToKey(_featuresKey),
                              onSuperEditorTap: () => _scrollToKey(_superEditorKey),
                            ),
                            KeyedSubtree(
                              key: _featuresKey,
                              child: FeatherFeaturesIntro(
                                onChapterTap: (chapterId) {
                                  final key = _chapterKeys[chapterId];
                                  if (key != null) {
                                    _scrollToKey(key);
                                  }
                                },
                              ),
                            ),
                            for (var c = 0; c < FeatherCatalog.chapters.length; c++)
                              KeyedSubtree(
                                key: _chapterKeys[FeatherCatalog.chapters[c].id],
                                child: FeatherChapterSection(
                                  chapter: FeatherCatalog.chapters[c],
                                  chapterIndex: c,
                                ),
                              ),
                            KeyedSubtree(
                              key: _whyFeatherKey,
                              child: const FeatherHighlightsSection(),
                            ),
                            KeyedSubtree(
                              key: _superEditorKey,
                              child: FeatherSuperEditorSection(
                                onBackToHome: _navigateHome,
                              ),
                            ),
                            FeatherFooter(
                              onBackToHome: _navigateHome,
                              onFeaturesTap: () => _scrollToKey(_featuresKey),
                              onWhyFeatherTap: () => _scrollToKey(_whyFeatherKey),
                              onCommunityTap: () => _scrollToKey(_superEditorKey),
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
                        child: FeatherMobileMenu(
                          onFeaturesTap: () => _scrollToKey(_featuresKey),
                          onWhyFeatherTap: () => _scrollToKey(_whyFeatherKey),
                          onCommunityTap: () => _scrollToKey(_superEditorKey),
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
