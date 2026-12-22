import "dart:async";

import "package:flutter/material.dart";
import "package:website/super_messenger/super_messenger_ancillary.dart";
import "package:website/super_messenger/super_messenger_favicon.dart";
import "package:website/super_messenger/super_messenger_feature_section.dart";
import "package:website/super_messenger/super_messenger_features_data.dart";
import "package:website/super_messenger/super_messenger_header.dart";
import "package:website/super_messenger/super_messenger_hero.dart";
import "package:website/super_messenger/super_messenger_theme.dart";

/// Marketing showcase webpage for Super Messenger ("Conversations that feel alive."),
/// an expressive messaging experience built with Flutter and Super Editor.
class SuperMessengerPage extends StatefulWidget {
  static const routeName = "/super-messenger";

  const SuperMessengerPage({super.key});

  @override
  State<SuperMessengerPage> createState() => _SuperMessengerPageState();
}

class _SuperMessengerPageState extends State<SuperMessengerPage> {
  final _scrollController = ScrollController();

  final GlobalKey _featuresKey = GlobalKey();
  final GlobalKey _whySuperMessengerKey = GlobalKey();
  final GlobalKey _superEditorKey = GlobalKey();
  final Map<String, GlobalKey> _chapterKeys = {
    for (final chapter in SuperMessengerCatalog.chapters) chapter.id: GlobalKey(),
  };

  var _isMenuOpen = false;
  var _isScrolled = false;

  @override
  void initState() {
    super.initState();
    setSuperMessengerFavicon();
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
    final isCompactHeader = SuperMessengerTheme.isCompactHeader(context);
    if (!isCompactHeader && _isMenuOpen) {
      _isMenuOpen = false;
    }

    return Title(
      title: "Super Messenger — Conversations that feel alive.",
      color: SuperMessengerTheme.accent,
      child: Scaffold(
        backgroundColor: SuperMessengerTheme.canvas,
        body: DefaultTextStyle.merge(
          style: SuperMessengerTheme.sansStyle(
            fontSize: 16,
            height: 1.55,
            color: SuperMessengerTheme.ink,
          ),
          child: Column(
            children: [
              SuperMessengerHeader(
                isCompact: isCompactHeader,
                isMenuOpen: _isMenuOpen,
                isScrolled: _isScrolled,
                onToggleMenu: () => setState(() => _isMenuOpen = !_isMenuOpen),
                onLogoTap: _scrollToTop,
                onFeaturesTap: () => _scrollToKey(_featuresKey),
                onWhySuperMessengerTap: () => _scrollToKey(_whySuperMessengerKey),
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
                            SuperMessengerHero(
                              onExploreFeaturesTap: () => _scrollToKey(_featuresKey),
                              onSuperEditorTap: () => _scrollToKey(_superEditorKey),
                            ),
                            KeyedSubtree(
                              key: _featuresKey,
                              child: SuperMessengerFeaturesIntro(
                                onChapterTap: (chapterId) {
                                  final key = _chapterKeys[chapterId];
                                  if (key != null) {
                                    _scrollToKey(key);
                                  }
                                },
                              ),
                            ),
                            for (var c = 0; c < SuperMessengerCatalog.chapters.length; c++)
                              KeyedSubtree(
                                key: _chapterKeys[SuperMessengerCatalog.chapters[c].id],
                                child: SuperMessengerChapterSection(
                                  chapter: SuperMessengerCatalog.chapters[c],
                                  chapterIndex: c,
                                ),
                              ),
                            KeyedSubtree(
                              key: _whySuperMessengerKey,
                              child: const SuperMessengerHighlightsSection(),
                            ),
                            KeyedSubtree(
                              key: _superEditorKey,
                              child: SuperMessengerSuperEditorSection(
                                onBackToHome: _navigateHome,
                              ),
                            ),
                            SuperMessengerFooter(
                              onBackToHome: _navigateHome,
                              onFeaturesTap: () => _scrollToKey(_featuresKey),
                              onWhySuperMessengerTap: () => _scrollToKey(_whySuperMessengerKey),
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
                        child: SuperMessengerMobileMenu(
                          onFeaturesTap: () => _scrollToKey(_featuresKey),
                          onWhySuperMessengerTap: () => _scrollToKey(_whySuperMessengerKey),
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
