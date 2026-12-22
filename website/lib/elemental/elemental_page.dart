import "dart:async";

import "package:flutter/material.dart";
import "package:website/elemental/elemental_ancillary.dart";
import "package:website/elemental/elemental_favicon.dart";
import "package:website/elemental/elemental_feature_section.dart";
import "package:website/elemental/elemental_features_data.dart";
import "package:website/elemental/elemental_header.dart";
import "package:website/elemental/elemental_hero.dart";
import "package:website/elemental/elemental_theme.dart";

/// Marketing showcase webpage for Elemental, an agentic coding workspace
/// built on Super Editor for Flutter.
///
/// Mirrors the crisp light-mode architectural design system of
/// `antigravity.google` (`#FFFFFF` canvas, `#F8F9FC` / `#EFF2F7` tonal cards,
/// obsidian full-pill primary CTAs, and inverse `#121317` dark showcase blocks)
/// re-tinted with Elemental teal-cyan accents.
class ElementalPage extends StatefulWidget {
  static const routeName = "/elemental";

  const ElementalPage({super.key});

  @override
  State<ElementalPage> createState() => _ElementalPageState();
}

class _ElementalPageState extends State<ElementalPage> {
  final _scrollController = ScrollController();

  final GlobalKey _featuresKey = GlobalKey();
  final GlobalKey _highlightsKey = GlobalKey();
  final GlobalKey _superEditorKey = GlobalKey();
  final Map<String, GlobalKey> _chapterKeys = {
    for (final chapter in ElementalCatalog.chapters) chapter.id: GlobalKey(),
  };

  var _isMenuOpen = false;
  var _isScrolled = false;

  @override
  void initState() {
    super.initState();
    setElementalFavicon();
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
    final isCompactHeader = ElementalTheme.isCompactHeader(context);
    if (!isCompactHeader && _isMenuOpen) {
      _isMenuOpen = false;
    }

    return Title(
      title: "Elemental — Master every element of agentic coding",
      color: ElementalTheme.primaryButton,
      child: Scaffold(
        backgroundColor: ElementalTheme.canvas,
        body: DefaultTextStyle.merge(
          style: const TextStyle(
            fontFamily: ElementalTheme.fontFamily,
            fontSize: 16,
            height: 1.55,
            color: ElementalTheme.secondaryInk,
          ),
          child: Column(
            children: [
              ElementalHeader(
                isCompact: isCompactHeader,
                isMenuOpen: _isMenuOpen,
                isScrolled: _isScrolled,
                onToggleMenu: () => setState(() => _isMenuOpen = !_isMenuOpen),
                onLogoTap: _scrollToTop,
                onFeaturesTap: () => _scrollToKey(_featuresKey),
                onHighlightsTap: () => _scrollToKey(_highlightsKey),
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
                            ElementalHero(
                              onExploreFeaturesTap: () => _scrollToKey(_featuresKey),
                              onSuperEditorTap: () => _scrollToKey(_superEditorKey),
                            ),
                            KeyedSubtree(
                              key: _featuresKey,
                              child: ElementalFeaturesIntro(
                                onChapterTap: (chapterId) {
                                  final key = _chapterKeys[chapterId];
                                  if (key != null) {
                                    _scrollToKey(key);
                                  }
                                },
                              ),
                            ),
                            for (var c = 0; c < ElementalCatalog.chapters.length; c++)
                              KeyedSubtree(
                                key: _chapterKeys[ElementalCatalog.chapters[c].id],
                                child: ElementalChapterSection(
                                  chapter: ElementalCatalog.chapters[c],
                                  chapterIndex: c,
                                ),
                              ),
                            KeyedSubtree(
                              key: _highlightsKey,
                              child: const ElementalHighlightsSection(),
                            ),
                            KeyedSubtree(
                              key: _superEditorKey,
                              child: ElementalSuperEditorSection(
                                onBackToHome: _navigateHome,
                              ),
                            ),
                            ElementalFooter(
                              onBackToHome: _navigateHome,
                              onFeaturesTap: () => _scrollToKey(_featuresKey),
                              onHighlightsTap: () => _scrollToKey(_highlightsKey),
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
                            color: Colors.black.withValues(alpha: 0.44),
                          ),
                        ),
                      ),
                      Positioned(
                        top: 0,
                        left: 0,
                        right: 0,
                        child: ElementalMobileMenu(
                          onBackToHomeTap: _navigateHome,
                          onFeaturesTap: () => _scrollToKey(_featuresKey),
                          onHighlightsTap: () => _scrollToKey(_highlightsKey),
                          onCommunityTap: () => _scrollToKey(_superEditorKey),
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
