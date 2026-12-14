import "dart:async";

import "package:flutter/material.dart";
import "package:website/amber/amber_ancillary.dart";
import "package:website/amber/amber_favicon.dart";
import "package:website/amber/amber_feature_section.dart";
import "package:website/amber/amber_features_data.dart";
import "package:website/amber/amber_header.dart";
import "package:website/amber/amber_hero.dart";
import "package:website/amber/amber_theme.dart";

/// Marketing showcase webpage for Amber, a connected Markdown knowledge base
/// built on Super Editor for Flutter.
///
/// Mirrors the dark-mode architectural design system of obsidian.md re-tinted
/// with warm Baltic amber accents.
class AmberPage extends StatefulWidget {
  static const routeName = "/amber";

  const AmberPage({super.key});

  @override
  State<AmberPage> createState() => _AmberPageState();
}

class _AmberPageState extends State<AmberPage> {
  final _scrollController = ScrollController();

  final GlobalKey _featuresKey = GlobalKey();
  final GlobalKey _underTheHoodKey = GlobalKey();
  final GlobalKey _whySuperEditorKey = GlobalKey();
  final Map<String, GlobalKey> _chapterKeys = {
    for (final chapter in AmberCatalog.chapters) chapter.id: GlobalKey(),
  };

  var _isMenuOpen = false;
  var _isScrolled = false;

  @override
  void initState() {
    super.initState();
    setAmberFavicon();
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
    final isCompactHeader = AmberTheme.isCompactHeader(context);
    if (!isCompactHeader && _isMenuOpen) {
      _isMenuOpen = false;
    }

    return Title(
      title: "Amber — Store your brain",
      color: AmberTheme.accentButton,
      child: Scaffold(
        backgroundColor: AmberTheme.canvas,
        body: DefaultTextStyle.merge(
          style: const TextStyle(
            fontFamily: AmberTheme.fontFamily,
            fontSize: 16.5,
            height: 1.55,
            color: AmberTheme.bodyInk,
          ),
          child: Column(
            children: [
              AmberHeader(
                isCompact: isCompactHeader,
                isMenuOpen: _isMenuOpen,
                isScrolled: _isScrolled,
                onToggleMenu: () => setState(() => _isMenuOpen = !_isMenuOpen),
                onLogoTap: _scrollToTop,
                onFeaturesTap: () => _scrollToKey(_featuresKey),
                onHighlightsTap: () => _scrollToKey(_underTheHoodKey),
                onSuperEditorTap: () => _scrollToKey(_whySuperEditorKey),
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
                            AmberHero(
                              onExploreDemosTap: () => _scrollToKey(_featuresKey),
                              onSuperEditorTap: () => _scrollToKey(_whySuperEditorKey),
                            ),
                            KeyedSubtree(
                              key: _featuresKey,
                              child: AmberFeaturesIntro(
                                onChapterTap: (chapterId) {
                                  final key = _chapterKeys[chapterId];
                                  if (key != null) {
                                    _scrollToKey(key);
                                  }
                                },
                              ),
                            ),
                            for (var c = 0; c < AmberCatalog.chapters.length; c++)
                              KeyedSubtree(
                                key: _chapterKeys[AmberCatalog.chapters[c].id],
                                child: AmberChapterSection(
                                  chapter: AmberCatalog.chapters[c],
                                  chapterIndex: c,
                                ),
                              ),
                            KeyedSubtree(
                              key: _underTheHoodKey,
                              child: const AmberHighlightsSection(),
                            ),
                            KeyedSubtree(
                              key: _whySuperEditorKey,
                              child: AmberSuperEditorSection(
                                onBackToHome: _navigateHome,
                              ),
                            ),
                            AmberFooter(
                              onBackToHome: _navigateHome,
                              onFeaturesTap: () => _scrollToKey(_featuresKey),
                              onHighlightsTap: () => _scrollToKey(_underTheHoodKey),
                              onSuperEditorTap: () => _scrollToKey(_whySuperEditorKey),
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
                            color: Colors.black.withValues(alpha: 0.56),
                          ),
                        ),
                      ),
                      Positioned(
                        top: 0,
                        left: 0,
                        right: 0,
                        child: AmberMobileMenu(
                          onBackToHomeTap: _navigateHome,
                          onFeaturesTap: () => _scrollToKey(_featuresKey),
                          onHighlightsTap: () => _scrollToKey(_underTheHoodKey),
                          onSuperEditorTap: () => _scrollToKey(_whySuperEditorKey),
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
