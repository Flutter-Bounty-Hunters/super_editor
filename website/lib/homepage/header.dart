import "package:material_ui/material_ui.dart";
import "package:url_launcher/url_launcher.dart";
import "package:website/amber/amber_page.dart";
import "package:website/byline/byline_page.dart";
import "package:website/elemental/elemental_page.dart";
import "package:website/elephant/elephant_page.dart";
import "package:website/feather/feather_page.dart";
import "package:website/spindle/spindle_page.dart";
import "package:website/super_docs/super_docs_page.dart";
import "package:website/super_messenger/super_messenger_page.dart";

class Header extends StatelessWidget {
  const Header({super.key, required this.displayCollapsedNavigation});
  final bool displayCollapsedNavigation;

  @override
  Widget build(BuildContext context) {
    return Container(
      // TODO: move magic number to a named constant
      constraints: const BoxConstraints(maxWidth: 1113),
      margin: const EdgeInsets.symmetric(horizontal: 20),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          _buildLogo(),
          if (!displayCollapsedNavigation) ...[
            const SizedBox(width: 16),
            Flexible(child: _buildNavBar(context)),
          ],
        ],
      ),
    );
  }

  Widget _buildLogo() {
    return Image.asset(
      "assets/images/logo.gif",
      width: 188,
      height: 44,
    );
  }

  Widget _buildNavBar(BuildContext context) {
    return const Wrap(
      alignment: WrapAlignment.end,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 8,
      runSpacing: 8,
      children: [
        _RouteLink(
          routeName: ElementalPage.routeName,
          child: Text("Elemental Demo"),
        ),
        _RouteLink(
          routeName: SuperMessengerPage.routeName,
          child: Text("Super Messenger Demo"),
        ),
        _RouteLink(
          routeName: SpindlePage.routeName,
          child: Text("Spindle Demo"),
        ),
        _RouteLink(
          routeName: FeatherPage.routeName,
          child: Text("Feather Demo"),
        ),
        _RouteLink(
          routeName: SuperDocsPage.routeName,
          child: Text("Super Docs Demo"),
        ),
        _RouteLink(
          routeName: BylinePage.routeName,
          child: Text("Byline Demo"),
        ),
        _RouteLink(
          routeName: AmberPage.routeName,
          child: Text("Amber Demo"),
        ),
        _RouteLink(
          routeName: ElephantPage.routeName,
          child: Text("Elephant Demo"),
        ),
        _Link(
          url: "https://github.com/superlistapp/super_editor",
          child: Text("Github"),
        ),
        _Link(
          url: "https://github.com/superlistapp/super_editor/wiki",
          child: Text("Docs"),
        ),
        _DownloadButton(),
      ],
    );
  }
}

class DrawerLayout extends StatefulWidget {
  const DrawerLayout({
    super.key,
    required this.isNavigationCollapsed,
    required this.child,
  });

  final bool isNavigationCollapsed;
  final Widget child;

  @override
  State<DrawerLayout> createState() => _DrawerLayoutState();
}

class _DrawerLayoutState extends State<DrawerLayout> {
  var _open = false;

  void _toggle() {
    setState(() {
      _open = !_open;
    });
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);

    if (!widget.isNavigationCollapsed) {
      _open = false;
      return widget.child;
    }

    return Stack(
      children: [
        widget.child,
        Positioned.fill(
          child: IgnorePointer(
            ignoring: !_open,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 250),
              curve: Curves.ease,
              color: Colors.black.withValues(alpha: _open ? 0.64 : 0),
            ),
          ),
        ),
        AnimatedPositioned(
          duration: const Duration(milliseconds: 350),
          curve: Curves.fastOutSlowIn,
          top: _open ? 0 : -size.height,
          left: 0,
          right: 0,
          height: size.height,
          child: Container(color: const Color(0xFF003F51)),
        ),
        Positioned(
          top: 30,
          left: 20,
          right: 20,
          bottom: 0,
          child: IgnorePointer(
            ignoring: !_open,
            child: AnimatedOpacity(
              duration: const Duration(milliseconds: 250),
              curve: Curves.ease,
              opacity: _open ? 1 : 0,
              child: Column(
                children: [
                  Align(
                    alignment: Alignment.topLeft,
                    child: Image.asset(
                      "assets/images/logo_light_bg.gif",
                      width: 188,
                      height: 44,
                    ),
                  ),
                  Column(
                    children: [
                      const SizedBox(height: 16),
                      _RouteLink(
                        routeName: ElementalPage.routeName,
                        onBeforeNavigate: _toggle,
                        child: const Text("Elemental Demo"),
                      ),
                      const SizedBox(height: 8),
                      _RouteLink(
                        routeName: SuperMessengerPage.routeName,
                        onBeforeNavigate: _toggle,
                        child: const Text("Super Messenger Demo"),
                      ),
                      const SizedBox(height: 8),
                      _RouteLink(
                        routeName: SpindlePage.routeName,
                        onBeforeNavigate: _toggle,
                        child: const Text("Spindle Demo"),
                      ),
                      const SizedBox(height: 8),
                      _RouteLink(
                        routeName: FeatherPage.routeName,
                        onBeforeNavigate: _toggle,
                        child: const Text("Feather Demo"),
                      ),
                      const SizedBox(height: 8),
                      _RouteLink(
                        routeName: SuperDocsPage.routeName,
                        onBeforeNavigate: _toggle,
                        child: const Text("Super Docs Demo"),
                      ),
                      const SizedBox(height: 8),
                      _RouteLink(
                        routeName: BylinePage.routeName,
                        onBeforeNavigate: _toggle,
                        child: const Text("Byline Demo"),
                      ),
                      const SizedBox(height: 8),
                      _RouteLink(
                        routeName: AmberPage.routeName,
                        onBeforeNavigate: _toggle,
                        child: const Text("Amber Demo"),
                      ),
                      const SizedBox(height: 8),
                      _RouteLink(
                        routeName: ElephantPage.routeName,
                        onBeforeNavigate: _toggle,
                        child: const Text("Elephant Demo"),
                      ),
                      const SizedBox(height: 8),
                      const _Link(
                        url: "https://github.com/superlistapp/super_editor",
                        child: Text("Github"),
                      ),
                      const SizedBox(height: 8),
                      const _Link(
                        url: "https://github.com/superlistapp/super_editor/wiki",
                        child: Text("Docs"),
                      ),
                      const SizedBox(height: 16),
                      const _DownloadButton(),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
        Positioned(
          top: 30,
          right: 20,
          child: IconButton(
            icon: _open ? const Icon(Icons.close) : const Icon(Icons.menu_rounded),
            iconSize: 28,
            color: Colors.white,
            onPressed: _toggle,
          ),
        ),
      ],
    );
  }
}

class _RouteLink extends StatelessWidget {
  const _RouteLink({
    required this.routeName,
    required this.child,
    this.onBeforeNavigate,
  });

  final String routeName;
  final Widget child;
  final VoidCallback? onBeforeNavigate;

  @override
  Widget build(BuildContext context) {
    return TextButton(
      onPressed: () {
        onBeforeNavigate?.call();
        Navigator.of(context).pushNamed(routeName);
      },
      style: ButtonStyle(
        foregroundColor: WidgetStateProperty.all(Colors.white),
        minimumSize: WidgetStateProperty.all(const Size(72, 48)),
        textStyle: WidgetStateProperty.all(
          const TextStyle(
            fontFamily: "Aeonik",
            fontSize: 16,
          ),
        ),
      ),
      child: child,
    );
  }
}

class _Link extends StatelessWidget {
  const _Link({required this.url, required this.child});
  final String url;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return TextButton(
      onPressed: () => launchUrl(Uri.parse(url)),
      style: ButtonStyle(
        foregroundColor: WidgetStateProperty.all(Colors.white),
        minimumSize: WidgetStateProperty.all(const Size(72, 48)),
        textStyle: WidgetStateProperty.all(
          const TextStyle(
            fontFamily: "Aeonik",
            fontSize: 16,
          ),
        ),
      ),
      child: child,
    );
  }
}

class _DownloadButton extends StatelessWidget {
  const _DownloadButton();

  @override
  Widget build(BuildContext context) {
    return MaterialButton(
      color: const Color(0xFFFAE74F),
      onPressed: () => launchUrl(Uri.parse("https://pub.dev/packages/super_editor")),
      padding: const EdgeInsets.symmetric(horizontal: 32),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(64)),
      height: 52,
      elevation: 0,
      child: const Text(
        "pub.dev",
        style: TextStyle(
          fontWeight: FontWeight.bold,
          fontSize: 16,
          color: Color(0xFF0D2C3A),
        ),
      ),
    );
  }
}
