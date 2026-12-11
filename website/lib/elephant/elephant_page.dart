import "package:material_ui/material_ui.dart";
import "package:website/elephant/elephant_ancillary.dart";
import "package:website/elephant/elephant_favicon.dart";
import "package:website/elephant/elephant_feature_section.dart";
import "package:website/elephant/elephant_features_data.dart";
import "package:website/elephant/elephant_header.dart";
import "package:website/elephant/elephant_hero.dart";
import "package:website/elephant/elephant_theme.dart";

/// Marketing showcase webpage for the Elephant Markdown notes clone,
/// built on Super Editor for Flutter.
class ElephantPage extends StatefulWidget {
  static const routeName = "/elephant";

  const ElephantPage({super.key});

  @override
  State<ElephantPage> createState() => _ElephantPageState();
}

class _ElephantPageState extends State<ElephantPage> {
  final _scrollController = ScrollController();

  final GlobalKey _featuresKey = GlobalKey();
  final GlobalKey _underTheHoodKey = GlobalKey();
  final GlobalKey _whySuperEditorKey = GlobalKey();
  final Map<String, GlobalKey> _chapterKeys = {
    for (final chapter in ElephantCatalog.chapters) chapter.id: GlobalKey(),
  };

  var _isMenuOpen = false;
  var _isScrolled = false;

  @override
  void initState() {
    super.initState();
    setElephantFavicon();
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
    _scrollController.animateTo(
      0,
      duration: const Duration(milliseconds: 450),
      curve: Curves.easeOutCubic,
    );
  }

  void _scrollToKey(GlobalKey key) {
    setState(() => _isMenuOpen = false);
    final targetContext = key.currentContext;
    if (targetContext == null) {
      return;
    }
    Scrollable.ensureVisible(
      targetContext,
      duration: const Duration(milliseconds: 520),
      curve: Curves.easeOutCubic,
      alignment: 0.04,
    );
  }

  void _navigateHome() {
    setState(() => _isMenuOpen = false);
    Navigator.of(context).pushReplacementNamed("/");
  }

  @override
  Widget build(BuildContext context) {
    final isCompactHeader = ElephantTheme.isCompactHeader(context);
    if (!isCompactHeader && _isMenuOpen) {
      _isMenuOpen = false;
    }

    var globalFeatureIndex = 0;

    return Title(
      title: "Elephant — Markdown Notes Built with Super Editor",
      color: ElephantTheme.accent,
      child: Scaffold(
        backgroundColor: ElephantTheme.canvas,
        body: DefaultTextStyle.merge(
          style: const TextStyle(
            fontFamily: "Aeonik",
            fontSize: 17,
            height: 1.55,
            color: ElephantTheme.bodyInk,
          ),
          child: Column(
            children: [
              ElephantHeader(
                isCompact: isCompactHeader,
                isMenuOpen: _isMenuOpen,
                isScrolled: _isScrolled,
                onToggleMenu: () => setState(() => _isMenuOpen = !_isMenuOpen),
                onLogoTap: _scrollToTop,
                onFeaturesTap: () => _scrollToKey(_featuresKey),
                onUnderTheHoodTap: () => _scrollToKey(_underTheHoodKey),
                onWhySuperEditorTap: () => _scrollToKey(_whySuperEditorKey),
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
                            const ElephantHero(),
                            KeyedSubtree(
                              key: _featuresKey,
                              child: ElephantFeaturesIntro(
                                onChapterTap: (chapterId) {
                                  final key = _chapterKeys[chapterId];
                                  if (key != null) {
                                    _scrollToKey(key);
                                  }
                                },
                              ),
                            ),
                            for (var c = 0; c < ElephantCatalog.chapters.length; c++) ...[
                              KeyedSubtree(
                                key: _chapterKeys[ElephantCatalog.chapters[c].id],
                                child: ElephantChapterHeader(
                                  chapter: ElephantCatalog.chapters[c],
                                  chapterIndex: c,
                                ),
                              ),
                              for (final feature in ElephantCatalog.chapters[c].features)
                                ElephantFeatureRow(
                                  feature: feature,
                                  videoOnLeft: (globalFeatureIndex++).isOdd,
                                ),
                            ],
                            const SizedBox(height: 36),
                            KeyedSubtree(
                              key: _underTheHoodKey,
                              child: const ElephantUnderTheHoodSection(),
                            ),
                            KeyedSubtree(
                              key: _whySuperEditorKey,
                              child: ElephantWhySuperEditorSection(
                                onBackToHome: _navigateHome,
                              ),
                            ),
                            ElephantFooter(
                              onBackToHome: _navigateHome,
                              onFeaturesTap: () => _scrollToKey(_featuresKey),
                              onUnderTheHoodTap: () => _scrollToKey(_underTheHoodKey),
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
                            color: Colors.black.withValues(alpha: 0.28),
                          ),
                        ),
                      ),
                      Positioned(
                        top: 0,
                        left: 0,
                        right: 0,
                        child: ElephantMobileMenu(
                          onSuperEditorTap: _navigateHome,
                          onFeaturesTap: () => _scrollToKey(_featuresKey),
                          onUnderTheHoodTap: () => _scrollToKey(_underTheHoodKey),
                          onWhySuperEditorTap: () => _scrollToKey(_whySuperEditorKey),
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
