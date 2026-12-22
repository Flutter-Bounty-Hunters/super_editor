import "dart:io";
import "dart:ui" as ui;

import "package:antigravity/domain/antigravity_models.dart";
import "package:antigravity/domain/antigravity_workspace_controller.dart";
import "package:antigravity/features/workspace/antigravity_workspace_shell.dart";
import "package:antigravity/infrastructure/theme/antigravity_theme.dart";
import "package:flutter/foundation.dart";
import "package:flutter/rendering.dart";
import "package:flutter/services.dart";
import "package:flutter_test/flutter_test.dart";
import "package:material_ui/material_ui.dart";

/// Opt-in test that captures a crisp 2x Retina (`2400x1520` px) full-window
/// Elemental showcase screenshot for the Super Editor website hero.
///
/// Run:
///   flutter test test/elemental_hero_capture_test.dart \
///     --dart-define=ELEMENTAL_HERO_OUT=../../website/assets/images/elemental_hero_window.png
void main() {
  const outPath = String.fromEnvironment("ELEMENTAL_HERO_OUT");

  testWidgets(
    "captures 2x Retina Elemental hero showcase window screenshot",
    skip: outPath.isEmpty,
    (tester) async {
      await tester.runAsync(_loadHeroFonts);
      debugDisableShadows = false;
      final previousPlatform = debugDefaultTargetPlatformOverride;
      debugDefaultTargetPlatformOverride = TargetPlatform.macOS;
      addTearDown(() {
        debugDisableShadows = true;
        debugDefaultTargetPlatformOverride = previousPlatform;
      });

      const logicalSize = Size(1200, 760);
      await tester.binding.setSurfaceSize(logicalSize);
      tester.view.devicePixelRatio = 1.0;

      final controller = AntigravityWorkspaceController(
        initialProjects: _createElementalShowcaseProjects(),
        initialConversations: _createElementalShowcaseConversations(),
        customModelLabel: "El-2",
      );
      addTearDown(controller.dispose);

      final boundaryKey = GlobalKey();
      await tester.pumpWidget(
        RepaintBoundary(
          key: boundaryKey,
          child: MaterialApp(
            debugShowCheckedModeBanner: false,
            theme: buildAntigravityThemeData(),
            home: AntigravityWorkspaceShell(
              controller: controller,
              brandMark: const _ElementalLogoMark(size: 18),
              brandName: "Elemental",
            ),
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 120));

      final boundary = boundaryKey.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final image = boundary.toImageSync(pixelRatio: 2.0);
      final bytes = await tester.runAsync(() async {
        try {
          final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
          return byteData!.buffer.asUint8List();
        } finally {
          image.dispose();
        }
      });

      final file = File(outPath);
      await tester.runAsync(() async {
        await file.parent.create(recursive: true);
        await file.writeAsBytes(bytes!, flush: true);
      });
    },
  );
}

List<AntigravityProject> _createElementalShowcaseProjects() {
  return const [
    AntigravityProject(
      id: "proj_atlas",
      name: "atlas-gateway",
      rootPath: "/Users/maya/atlas-gateway",
      defaultBranch: "main",
      files: [
        ProjectFile(
          name: "rate_limiter.ts",
          path: "src/middleware/rate_limiter.ts",
          directory: "src/middleware",
          content: "export function createRateLimiter() {}\n",
        ),
        ProjectFile(
          name: "rate_limiter.test.ts",
          path: "test/rate_limiter.test.ts",
          directory: "test",
          content: "describe('rate limiter', () => {});\n",
        ),
        ProjectFile(
          name: "limits.md",
          path: "docs/limits.md",
          directory: "docs",
          content: "# Tenant Quota Limits\n",
        ),
      ],
    ),
    AntigravityProject(
      id: "proj_prism",
      name: "prism-sdk",
      rootPath: "/Users/maya/prism-sdk",
      defaultBranch: "main",
      files: [
        ProjectFile(
          name: "stream_parser.ts",
          path: "src/core/stream_parser.ts",
          directory: "src/core",
          content: "export class StreamParser {}\n",
        ),
      ],
    ),
  ];
}

List<AntigravityConversation> _createElementalShowcaseConversations() {
  return const [
    AntigravityConversation(
      id: "conv_rate_limit",
      projectId: "proj_atlas",
      title: "Rate Limit Middleware",
      branchName: "feat/rate-limiter",
      updatedAgo: "2m",
      turns: [
        ConversationTurn(
          id: "el_u1",
          isUser: true,
          commandChips: [
            PromptChip(id: "cmd_plan", label: "plan", isCommand: true),
          ],
          markdownText:
              "Add a sliding-window rate limiter for POST /v1/events with per-tenant quotas and Retry-After headers. Include unit tests.",
          timestampLabel: "3m ago",
        ),
        ConversationTurn(
          id: "el_a1",
          isUser: false,
          workedForLabel: "Worked for 38s",
          workSteps: [
            AgentWorkStep(
              title: "Inspected /Users/maya/atlas-gateway",
              detail: "Reviewed src/middleware/auth.ts, src/routes/events.ts, and docs/limits.md",
              durationLabel: "6s",
            ),
            AgentWorkStep(
              title: "Designed sliding-window quota middleware",
              detail: "Mapped Redis sorted-set pruning and RFC 6585 Retry-After headers",
              durationLabel: "14s",
            ),
            AgentWorkStep(
              title: "Drafted Implementation Plan artifact",
              detail: "Documented middleware diff, quota tiers, and burst test matrix",
              durationLabel: "18s",
            ),
          ],
          markdownText:
              "I inspected `/Users/maya/atlas-gateway` to map existing tenant auth headers, Redis helpers, and event ingestion routes.\n\nI have drafted the [implementation plan](artifact://art_plan_rate_limit). Review the quota logic and let me know if you want to adjust burst windows before proceeding.",
          artifactCardId: "art_plan_rate_limit",
          timestampLabel: "2m ago",
        ),
      ],
      artifacts: [
        AntigravityArtifact(
          id: "art_plan_rate_limit",
          kind: ArtifactKind.implementationPlan,
          title: "Implementation Plan",
          summary: "Sliding-window rate limiter middleware for POST /v1/events with per-tenant quotas.",
          awaitingApproval: true,
          markdownContent: _elementalPlanMarkdown,
          updatedAtLabel: "2m ago",
        ),
      ],
    ),
    AntigravityConversation(
      id: "conv_token_audit",
      projectId: "proj_atlas",
      title: "Audit Token Expiry Flow",
      branchName: "main",
      updatedAgo: "18m",
      hasUnread: true,
      turns: [
        ConversationTurn(
          id: "el_t_u1",
          isUser: true,
          markdownText: "Verify refresh token rotation rejects replayed tokens across workers.",
          timestampLabel: "18m ago",
        ),
      ],
      artifacts: [],
    ),
    AntigravityConversation(
      id: "conv_stream_parser",
      projectId: "proj_prism",
      title: "Migrate Stream Parser",
      branchName: "main",
      updatedAgo: "1h",
      turns: [
        ConversationTurn(
          id: "el_p_u1",
          isUser: true,
          markdownText: "Port chunked SSE framing to zero-copy byte slices.",
          timestampLabel: "1h ago",
        ),
      ],
      artifacts: [],
    ),
  ];
}

const _elementalPlanMarkdown = r"""
# Add Sliding-Window Rate Limiter

## Goal Description

Protect `POST /v1/events` with a per-tenant sliding-window rate limiter. When a tenant exceeds its burst window, return `429 Too Many Requests` with a numeric `Retry-After` header and structured error payload matching [limits.md](file://docs/limits.md).

> [!NOTE]
> Counters are keyed by `tenant:${req.tenant.id}` and pruned atomically so multi-replica gateways stay strictly consistent under burst traffic.

## Proposed Changes

### Middleware & Event Route

[MODIFY] [rate_limiter.ts](file://src/middleware/rate_limiter.ts)

Implement `slidingWindowLimit(limit, windowMs)` to prune stale timestamps, record the request, and emit `X-RateLimit-Remaining` and `Retry-After` headers.

```diff
 export function slidingWindowLimit(limit: number, windowMs: number) {
+  return async (req: Request, res: Response, next: NextFunction) => {
+    const key = `quota:${req.tenant.id}`;
+    const count = await redis.pruneAndCount(key, windowMs);
+    if (count > limit) {
+      res.setHeader('Retry-After', Math.ceil(windowMs / 1000));
+      return res.status(429).json({ error: 'rate_limit_exceeded' });
+    }
+    res.setHeader('X-RateLimit-Remaining', String(limit - count));
+    next();
+  };
 }
```

## Verification Plan

- Confirm burst requests below quota pass with accurate `X-RateLimit-Remaining` counts.
- Verify the `(limit + 1)` request returns `429` with `Retry-After` and resets after window expiry.
""";

/// Exact vector parity with `website/lib/elemental/elemental_logo.dart` and
/// `website/web/elemental_favicon.svg` — 3 restrained geometric planes forming
/// a clean hexagonal prism monogram "E".
class _ElementalLogoMark extends StatelessWidget {
  const _ElementalLogoMark({required this.size});

  final double size;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(painter: _ElementalLogoPainter()),
    );
  }
}

class _ElementalLogoPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width / 64.0;
    canvas
      ..save()
      ..scale(s, s);

    // Plane 1: Deep Teal structural spine + lower base bar
    final spineAndBase = Path()
      ..moveTo(14, 16)
      ..lineTo(25, 10)
      ..lineTo(25, 42)
      ..lineTo(52, 42)
      ..lineTo(46, 54)
      ..lineTo(14, 54)
      ..close();

    // Plane 2: Vivid Teal upper crest bar
    final topCrest = Path()
      ..moveTo(28, 10)
      ..lineTo(52, 10)
      ..lineTo(46, 21)
      ..lineTo(28, 21)
      ..close();

    // Plane 3: Luminous Cyan-Teal center core bar
    final midCore = Path()
      ..moveTo(28, 26.5)
      ..lineTo(46, 26.5)
      ..lineTo(41, 36.5)
      ..lineTo(28, 36.5)
      ..close();

    canvas
      ..drawPath(spineAndBase, Paint()..color = const Color(0xFF0F766E))
      ..drawPath(topCrest, Paint()..color = const Color(0xFF14B8A6))
      ..drawPath(midCore, Paint()..color = const Color(0xFF38BDF8))
      ..restore();
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

Future<void> _loadHeroFonts() async {
  Future<void> loadFont(String family, List<String> paths) async {
    final loader = FontLoader(family);
    var loadedAny = false;
    for (final path in paths) {
      final file = File(path);
      if (file.existsSync()) {
        final bytes = await file.readAsBytes();
        loader.addFont(Future.syncValue(ByteData.view(bytes.buffer)));
        loadedAny = true;
      }
    }
    if (loadedAny) {
      await loader.load();
    }
  }

  final flutterRoot = _resolveFlutterRoot();
  final materialFontsDir = "$flutterRoot/bin/cache/artifacts/material_fonts";

  await loadFont("OpenSans", const [
    "assets/fonts/Open_Sans/OpenSans-Regular.ttf",
    "assets/fonts/Open_Sans/OpenSans-Italic.ttf",
    "assets/fonts/Open_Sans/OpenSans-Medium.ttf",
    "assets/fonts/Open_Sans/OpenSans-SemiBold.ttf",
    "assets/fonts/Open_Sans/OpenSans-Bold.ttf",
  ]);
  await loadFont("FiraMono", const [
    "assets/fonts/Fira_Mono/FiraMono-Regular.ttf",
    "assets/fonts/Fira_Mono/FiraMono-Bold.ttf",
  ]);
  await loadFont("MaterialIcons", [
    "$materialFontsDir/MaterialIcons-Regular.otf",
  ]);
  await loadFont("Apple Color Emoji", const [
    "/System/Library/Fonts/Apple Color Emoji.ttc",
  ]);
  await loadFont("Apple Symbols", const [
    "/System/Library/Fonts/Apple Symbols.ttf",
  ]);
}

String _resolveFlutterRoot() {
  final env = Platform.environment["FLUTTER_ROOT"];
  if (env != null && env.isNotEmpty) {
    return env;
  }
  final which = Process.runSync("which", ["flutter"]);
  if (which.exitCode == 0) {
    final resolved = File((which.stdout as String).trim()).resolveSymbolicLinksSync();
    return File(resolved).parent.parent.path;
  }
  throw StateError("Could not locate FLUTTER_ROOT");
}
