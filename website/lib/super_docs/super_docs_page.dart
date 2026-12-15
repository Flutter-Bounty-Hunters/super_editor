import "dart:async";

import "package:flutter/material.dart";
import "package:website/super_docs/super_docs_ancillary.dart";
import "package:website/super_docs/super_docs_favicon.dart";
import "package:website/super_docs/super_docs_feature_section.dart";
import "package:website/super_docs/super_docs_features_data.dart";
import "package:website/super_docs/super_docs_header.dart";
import "package:website/super_docs/super_docs_hero.dart";
import "package:website/super_docs/super_docs_theme.dart";

/// Marketing showcase webpage for Super Docs ("Documents built to think together."),
/// a collaborative document editor built with Flutter and Super Editor.
class SuperDocsPage extends StatefulWidget {
  static const routeName = "/super-docs";

  const SuperDocsPage({super.key});

  @override
  State<SuperDocsPage> createState() => _SuperDocsPageState();
}

class _SuperDocsPageState extends State<SuperDocsPage> {
  final _scrollController = ScrollController();

  final GlobalKey _featuresKey = GlobalKey();
  final GlobalKey _whySuperDocsKey = GlobalKey();
  final GlobalKey _superEditorKey = GlobalKey();
  final Map<String, GlobalKey> _chapterKeys = {
    for (final chapter in SuperDocsCatalog.chapters) chapter.id: GlobalKey(),
  };

  var _isMenuOpen = false;
  var _isScrolled = false;

  @override
  void initState() {
    super.initState();
    setSuperDocsFavicon();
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
    final isCompactHeader = SuperDocsTheme.isCompactHeader(context);
    if (!isCompactHeader && _isMenuOpen) {
      _isMenuOpen = false;
    }

    return Title(
      title: "Super Docs — Documents built to think together.",
      color: SuperDocsTheme.accent,
      child: Scaffold(
        backgroundColor: SuperDocsTheme.canvas,
        body: DefaultTextStyle.merge(
          style: SuperDocsTheme.sansStyle(
            fontSize: 16,
            height: 1.55,
            color: SuperDocsTheme.ink,
          ),
          child: Column(
            children: [
              SuperDocsHeader(
                isCompact: isCompactHeader,
                isMenuOpen: _isMenuOpen,
                isScrolled: _isScrolled,
                onToggleMenu: () => setState(() => _isMenuOpen = !_isMenuOpen),
                onLogoTap: _scrollToTop,
                onFeaturesTap: () => _scrollToKey(_featuresKey),
                onWhySuperDocsTap: () => _scrollToKey(_whySuperDocsKey),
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
                            SuperDocsHero(
                              onExploreFeaturesTap: () => _scrollToKey(_featuresKey),
                              onSuperEditorTap: () => _scrollToKey(_superEditorKey),
                            ),
                            KeyedSubtree(
                              key: _featuresKey,
                              child: SuperDocsFeaturesIntro(
                                onChapterTap: (chapterId) {
                                  final key = _chapterKeys[chapterId];
                                  if (key != null) {
                                    _scrollToKey(key);
                                  }
                                },
                              ),
                            ),
                            for (var c = 0; c < SuperDocsCatalog.chapters.length; c++)
                              KeyedSubtree(
                                key: _chapterKeys[SuperDocsCatalog.chapters[c].id],
                                child: SuperDocsChapterSection(
                                  chapter: SuperDocsCatalog.chapters[c],
                                  chapterIndex: c,
                                ),
                              ),
                            KeyedSubtree(
                              key: _whySuperDocsKey,
                              child: const SuperDocsHighlightsSection(),
                            ),
                            KeyedSubtree(
                              key: _superEditorKey,
                              child: SuperDocsSuperEditorSection(
                                onBackToHome: _navigateHome,
                              ),
                            ),
                            SuperDocsFooter(
                              onBackToHome: _navigateHome,
                              onFeaturesTap: () => _scrollToKey(_featuresKey),
                              onWhySuperDocsTap: () => _scrollToKey(_whySuperDocsKey),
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
                        child: SuperDocsMobileMenu(
                          onFeaturesTap: () => _scrollToKey(_featuresKey),
                          onWhySuperDocsTap: () => _scrollToKey(_whySuperDocsKey),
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
