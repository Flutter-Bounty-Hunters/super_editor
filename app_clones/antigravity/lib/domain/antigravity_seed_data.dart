import "package:antigravity/domain/antigravity_models.dart";

abstract final class AntigravitySeedData {
  static const slashCommands = [
    SlashCommandItem(
      name: "btw",
      group: "",
      description: "Ask a quick question without interrupting the main conversation.",
    ),
    SlashCommandItem(
      name: "goal",
      group: "",
      description: "Run until the specified goal is completely finished.",
    ),
    SlashCommandItem(
      name: "compact",
      group: "",
      description: "Compact the conversation now (summarize history to free up the context window).",
    ),
    SlashCommandItem(
      name: "schedule",
      group: "",
      description: "Run an instruction on a recurring schedule or as a one-time timer.",
    ),
    SlashCommandItem(
      name: "browser",
      group: "",
      description: "Invoke a browser agent for web tasks.",
    ),
    SlashCommandItem(
      name: "plan",
      group: "",
      description: "Plan carefully before executing a task.",
    ),
    SlashCommandItem(
      name: "grill-me",
      group: "",
      description: "Interview me to align on a plan.",
    ),
    SlashCommandItem(
      name: "teamwork",
      group: "",
      description: "Invoke a team of agents to autonomously tackle large projects.",
    ),
    SlashCommandItem(
      name: "learn",
      group: "",
      description: "Reflect on recent successes or corrections to capture reusable skills or rules.",
    ),
    SlashCommandItem(
      name: "boost",
      group: "",
      description: "Run multi-agent deep reasoning on hard bugs and algorithms.",
    ),
    SlashCommandItem(
      name: "swarm",
      group: "",
      description: "Split a task between named worker agents and a verifier on a shared board.",
    ),
    SlashCommandItem(
      name: "generative_ui",
      group: "",
      description: "Build an interactive diagram, chart, or explainer in the side panel.",
    ),
  ];

  static const staticRulesAndPlugins = [
    MentionItem(
      id: "rule_browse",
      label: "Rules",
      subtitle: "Browse rules",
      kind: MentionItemKind.rule,
    ),
    MentionItem(
      id: "rule_api_conventions",
      label: "api-conventions.md",
      subtitle: ".agents/rules — Consistent 404 & error payload shapes",
      kind: MentionItemKind.rule,
      path: ".agents/rules/api-conventions.md",
    ),
    MentionItem(
      id: "rule_walkthrough",
      label: "walkthrough-evidence.md",
      subtitle: ".agents/rules — Require test output and screenshots in walkthroughs",
      kind: MentionItemKind.rule,
      path: ".agents/rules/walkthrough-evidence.md",
    ),
    MentionItem(
      id: "plugin_firebase",
      label: "Firebase",
      subtitle: "Prototype, build & run modern apps with Firebase's backend, AI, and infrastructure.",
      kind: MentionItemKind.plugin,
    ),
  ];

  static const _implementationPlanMarkdown = """
# Add `GET /v1/bookmarks/:id` Endpoint

## Goal Description

Add a `GET /v1/bookmarks/:id` endpoint to retrieve a single bookmark belonging to the authenticated caller. If the bookmark does not exist or belongs to a different user, return a `404` response with `{ "error": "not_found" }`, following [api-conventions.md](file://api-conventions.md) and [style.md](file://style.md).

> [!NOTE]
> All route handlers in `bookmarks-api` scope queries by `req.user.id` so callers cannot enumerate another user's records.

## Proposed Changes

### Routes & Documentation

[MODIFY] [bookmarks.js](file://src/routes/bookmarks.js)

Add a `GET /:id` handler that queries `bookmarks` scoped by both `id` and `user_id` (`req.user.id`), returning the bookmark JSON on match or `404` `{ error: 'not_found' }` when no row matches.

```diff
  router.get('/', (req, res) => {
    const rows = db
      .prepare('SELECT id, url, title, tags, unread, favorite, created_at FROM bookmarks WHERE user_id = ? ORDER BY created_at DESC')
      .all(req.user.id);
    res.json(rows);
  });

+router.get('/:id', (req, res) => {
+  const row = db
+    .prepare('SELECT id, url, title, tags, unread, favorite, created_at FROM bookmarks WHERE id = ? AND user_id = ?')
+    .get(req.params.id, req.user.id);
+  if (!row) {
+    return res.status(404).json({ error: 'not_found' });
+  }
+  res.json(row);
+});
+
  router.post('/', (req, res) => {
```

## Verification Plan

| Scenario | Expected Status | Response Body |
| :--- | :--- | :--- |
| Existing owned bookmark | `200` | Bookmark JSON object |
| Missing or foreign ID | `404` | `{ "error": "not_found" }` |
| Missing `X-API-Key` | `401` | `{ "error": "unauthorized" }` |
""";

  static const _homepageWalkthroughMarkdown = """
# Google Antigravity Homepage Walkthrough

## Homepage Hero

![Google Antigravity Homepage Hero](preview://antigravity-hero)

> [!NOTE]
> The hero section introduces **Google Antigravity** (*"Experience liftoff with the next-gen agent platform"*), highlights the new **Gemini 4 Neon and Orchestrator** announcement banner, and provides direct actions to open the web app or download the platform.

---

## Key Features & Platform Surfaces

- **Antigravity App:** Desktop command center with parallel agent orchestration, Overview panel, and inline artifact review.
- **Built-in Browser:** Visual verification and screenshot capture directly in the right-hand side panel.
- **Validation:** `0` console errors and `200` status across `/download` and `antigravity.google.com`.
""";

  static const _bookmarksJsContent = """
const { Router } = require('express');
const { db } = require('../db');

const router = Router();

router.get('/', (req, res) => {
  const rows = db
    .prepare('SELECT id, url, title, tags, unread, favorite, created_at FROM bookmarks WHERE user_id = ? ORDER BY created_at DESC')
    .all(req.user.id);
  res.json(rows);
});

router.get('/:id', (req, res) => {
  const row = db
    .prepare('SELECT id, url, title, tags, unread, favorite, created_at FROM bookmarks WHERE id = ? AND user_id = ?')
    .get(req.params.id, req.user.id);
  if (!row) {
    return res.status(404).json({ error: 'not_found' });
  }
  res.json(row);
});

module.exports = router;
""";

  static const _bookmarksTestContent = """
const test = require('node:test');
const assert = require('node:assert/strict');
const request = require('supertest');
const app = require('../src/app');

test('returns one of the caller\\'s bookmarks by id', async () => {
  const res = await request(app).get('/v1/bookmarks/1').set('X-API-Key', 'dev-key');
  assert.equal(res.status, 200);
});
""";

  static List<AntigravityProject> createInitialProjects() {
    return [
      const AntigravityProject(
        id: "proj_bookmarks",
        name: "bookmarks-api",
        rootPath: "/Users/alex/bookmarks-api",
        defaultBranch: "add-get-bookmark",
        files: [
          ProjectFile(
            path: "src/routes/bookmarks.js",
            name: "bookmarks.js",
            directory: "src/routes",
            content: _bookmarksJsContent,
          ),
          ProjectFile(
            path: "test/bookmarks.test.js",
            name: "bookmarks.test.js",
            directory: "test",
            content: _bookmarksTestContent,
          ),
          ProjectFile(
            path: "src/routes",
            name: "routes",
            directory: "src",
            content: "",
            isFolder: true,
          ),
          ProjectFile(
            path: "agents/rules",
            name: "rules",
            directory: "agents",
            content: "",
            isFolder: true,
          ),
          ProjectFile(
            path: "agents/rules.json",
            name: "rules.json",
            directory: "agents",
            content: '{\n  "enforceAuth": true,\n  "errorShape": "{ error: string }"\n}\n',
          ),
          ProjectFile(
            path: "api-conventions.md",
            name: "api-conventions.md",
            directory: ".",
            content: '# API Conventions\n\nAll 404 responses MUST return `{ "error": "not_found" }`.\n',
          ),
          ProjectFile(
            path: "style.md",
            name: "style.md",
            directory: ".",
            content: "# Style Guide\n\nPrefer parameterized prepared SQLite statements via `db.prepare(...)`.\n",
          ),
          ProjectFile(
            path: "README.md",
            name: "README.md",
            directory: ".",
            content: "# Bookmarks API\n\nExpress + SQLite REST service for managing user bookmarks.\n",
          ),
        ],
      ),
      const AntigravityProject(
        id: "proj_docs",
        name: "antigravity-docs",
        rootPath: "/Users/alex/antigravity-docs",
        defaultBranch: "main",
        files: [
          ProjectFile(
            path: "src/pages/index.mdx",
            name: "index.mdx",
            directory: "src/pages",
            content: "# Google Antigravity\n\nExperience liftoff with the next-gen agent platform.\n",
          ),
          ProjectFile(
            path: "src/components/NavBar.tsx",
            name: "NavBar.tsx",
            directory: "src/components",
            content: "export function NavBar() { return <nav>Google Antigravity</nav>; }\n",
          ),
        ],
      ),
      const AntigravityProject(
        id: "proj_checkout",
        name: "checkout-api",
        rootPath: "/Users/alex/checkout-api",
        defaultBranch: "retry-backoff",
        files: [
          ProjectFile(
            path: "src/retry.js",
            name: "retry.js",
            directory: "src",
            content: "export async function withBackoff(fn, retries = 3) { return fn(); }\n",
          ),
        ],
      ),
    ];
  }

  static List<AntigravityConversation> createInitialConversations() {
    return [
      AntigravityConversation(
        id: "conv_bookmarks_plan",
        projectId: "proj_bookmarks",
        title: "Add Bookmark Get Endpoint",
        branchName: "add-get-bookmark",
        updatedAgo: "1m",
        turns: const [
          ConversationTurn(
            id: "turn_u1",
            isUser: true,
            commandChips: [
              PromptChip(id: "cmd_plan", label: "plan", isCommand: true),
            ],
            markdownText:
                "Add a GET /v1/bookmarks/:id endpoint that returns one of the caller's bookmarks, or a 404 if there is no match. Include a test.",
            timestampLabel: "2m ago",
          ),
          ConversationTurn(
            id: "turn_a1",
            isUser: false,
            workedForLabel: "Worked for 45s",
            workSteps: [
              AgentWorkStep(
                title: "Listed files in /Users/alex/bookmarks-api",
                detail: "Found src/routes/bookmarks.js, test/bookmarks.test.js, api-conventions.md, style.md",
                durationLabel: "4s",
              ),
              AgentWorkStep(
                title: "Read src/routes/bookmarks.js",
                detail: "Inspected GET /, POST /, and DELETE /:id prepared SQLite queries",
                durationLabel: "11s",
              ),
              AgentWorkStep(
                title: "Drafted Implementation Plan artifact",
                detail: "Authored route handler diff, 404 contract, and verification test matrix",
                durationLabel: "30s",
              ),
            ],
            markdownText:
                "I will inspect the files in `/Users/alex/bookmarks-api` to understand the project structure, existing bookmark endpoints, storage layer, and test setup.\n\nI have created the [implementation plan](artifact://art_plan_bookmarks). Please review it and let me know if you'd like to proceed or make any adjustments.",
            artifactCardId: "art_plan_bookmarks",
            timestampLabel: "1m ago",
          ),
        ],
        artifacts: const [
          AntigravityArtifact(
            id: "art_plan_bookmarks",
            kind: ArtifactKind.implementationPlan,
            title: "Implementation Plan",
            summary: "Implementation plan to add GET /v1/bookmarks/:id endpoint and corresponding tests.",
            awaitingApproval: true,
            markdownContent: _implementationPlanMarkdown,
            updatedAtLabel: "1m ago",
          ),
        ],
        diffFiles: createInitialBookmarksDiffs(),
      ),
      const AntigravityConversation(
        id: "conv_bookmarks_401",
        projectId: "proj_bookmarks",
        title: "Troubleshooting API 401 Error",
        branchName: "bookmarks-api",
        updatedAgo: "14m",
        turns: [
          ConversationTurn(
            id: "turn_401_u1",
            isUser: true,
            mentionChips: [
              PromptChip(
                id: "chip_bjs",
                label: "bookmarks.js",
                isCommand: false,
                filePath: "src/routes/bookmarks.js",
              ),
            ],
            inlineSegments: [
              PromptTextSegment("Which status codes can "),
              PromptChipSegment(
                PromptChip(
                  id: "chip_bjs",
                  label: "bookmarks.js",
                  isCommand: false,
                  filePath: "src/routes/bookmarks.js",
                ),
              ),
              PromptTextSegment(" return? Answer in a short bulleted list."),
            ],
            markdownText: "Which status codes can bookmarks.js return? Answer in a short bulleted list.",
            timestampLabel: "14m ago",
          ),
          ConversationTurn(
            id: "turn_401_a1",
            isUser: false,
            workedForLabel: "Worked for 12s",
            workSteps: [
              AgentWorkStep(
                title: "Read src/routes/bookmarks.js",
                detail: "Analyzed HTTP status codes returned across route handlers",
                durationLabel: "12s",
              ),
            ],
            markdownText:
                "[bookmarks.js](file://src/routes/bookmarks.js) can return the following HTTP status codes:\n\n"
                "- `200`: Returned by default via `res.json()` on `GET /` and `GET /:id` when a bookmark is found.\n"
                "- `201`: Returned on `POST /` when a new bookmark is created.\n"
                "- `204`: Returned on `DELETE /:id` after deleting a bookmark.\n"
                "- `400`: Returned on `POST /` when `url` is missing from the request body.\n"
                "- `401`: Returned by `requireApiKey` when `X-API-Key` is missing or invalid.\n"
                "- `404`: Returned on `GET /:id` when the requested bookmark is not found.",
            timestampLabel: "14m ago",
          ),
        ],
        artifacts: [],
      ),
      const AntigravityConversation(
        id: "conv_verify_site",
        projectId: "proj_docs",
        title: "Verify Antigravity Site",
        branchName: "antigravity-docs",
        updatedAgo: "2m",
        turns: [
          ConversationTurn(
            id: "turn_site_u1",
            isUser: true,
            markdownText:
                "Open https://antigravity.google in the built-in browser and verify the hero layout, banner, and primary CTAs.",
            timestampLabel: "2m ago",
          ),
          ConversationTurn(
            id: "turn_site_a1",
            isUser: false,
            workedForLabel: "Worked for 19s",
            workSteps: [
              AgentWorkStep(
                title: "Opened https://antigravity.google in Built-in Browser",
                detail: "Verified DOM layout, hero typography, and zero console errors",
                durationLabel: "19s",
              ),
            ],
            markdownText:
                "Verified [antigravity.google](https://antigravity.google) in the built-in browser:\n\n"
                "- Hero & CTAs: Headline, **Open web app**, and **Download** render cleanly above the fold.\n"
                "- Release banner: The **Gemini 4 Neon and Orchestrator** announcement bar and `Read post` link load cleanly.\n"
                "- Console & network: `0` console errors and `0` failed requests on initial load.",
            artifactCardId: "art_walkthrough_site",
            timestampLabel: "2m ago",
          ),
          ConversationTurn(
            id: "turn_site_u2",
            isUser: true,
            markdownText: "Check the /download and Open web app navigation targets.",
            timestampLabel: "1m ago",
          ),
          ConversationTurn(
            id: "turn_site_a2",
            isUser: false,
            markdownText: "Verified navigation targets in the active browser tab:\n\n"
                "- Download: Resolves to `/download` with installers for macOS, Windows, and Linux.\n"
                "- Open web app & menu: Links to `antigravity.google.com` and the `EN` locale menu return HTTP `200`.",
            timestampLabel: "1m ago",
          ),
        ],
        artifacts: [
          AntigravityArtifact(
            id: "art_walkthrough_site",
            kind: ArtifactKind.walkthrough,
            title: "Walkthrough",
            summary: "Google Antigravity Homepage Walkthrough with embedded browser verification.",
            markdownContent: _homepageWalkthroughMarkdown,
            updatedAtLabel: "2m ago",
          ),
        ],
      ),
      const AntigravityConversation(
        id: "conv_audit_contrast",
        projectId: "proj_docs",
        title: "Audit Mobile Nav Contrast",
        branchName: "antigravity-docs",
        updatedAgo: "28m",
        hasUnread: true,
        turns: [
          ConversationTurn(
            id: "turn_nav_u1",
            isUser: true,
            markdownText: "Check WCAG AA contrast ratios on the mobile navigation drawer.",
            timestampLabel: "28m ago",
          ),
          ConversationTurn(
            id: "turn_nav_a1",
            isUser: false,
            workedForLabel: "Worked for 8s",
            markdownText:
                "All primary links meet **7.4:1** contrast on `#111114`. Muted badges should be bumped from `#6D6E76` to `#87888F` to clear 4.5:1.",
            timestampLabel: "28m ago",
          ),
        ],
        artifacts: [],
      ),
      const AntigravityConversation(
        id: "conv_checkout_retry",
        projectId: "proj_checkout",
        title: "Add Retry Backoff Tests",
        branchName: "checkout-api",
        updatedAgo: "1h",
        hasUnread: true,
        turns: [
          ConversationTurn(
            id: "turn_chk_u1",
            isUser: true,
            markdownText: "Add exponential backoff unit tests for 429 webhook retries in src/retry.js.",
            timestampLabel: "1h ago",
          ),
          ConversationTurn(
            id: "turn_chk_a1",
            isUser: false,
            workedForLabel: "Worked for 23s",
            markdownText:
                "Added deterministic jittered backoff tests covering `429` and `503` responses with max-attempt cap verification.",
            timestampLabel: "1h ago",
          ),
        ],
        artifacts: [],
      ),
    ];
  }

  /// Exact 2-project sidebar dataset matching Screen 1 (`01_main_window_dark_browser`).
  static List<AntigravityProject> createScreen1Projects() {
    final all = createInitialProjects();
    return all.where((p) => p.id == "proj_docs" || p.id == "proj_checkout").toList(growable: false);
  }

  /// Exact 3-conversation dataset matching Screen 1 (`01_main_window_dark_browser`).
  static List<AntigravityConversation> createScreen1Conversations() {
    return const [
      AntigravityConversation(
        id: "conv_s01_verify_site",
        projectId: "proj_docs",
        title: "Verify Antigravity Site",
        branchName: "main",
        updatedAgo: "2m",
        turns: [
          ConversationTurn(
            id: "t_s01_u1",
            isUser: true,
            markdownText:
                "Open https://antigravity.google in the built-in browser and verify the hero layout, banner, and primary CTAs.",
            timestampLabel: "2m ago",
          ),
          ConversationTurn(
            id: "t_s01_a1",
            isUser: false,
            markdownText: "Verified [antigravity.google](https://antigravity.google) in the built-in browser:\n\n"
                "- Hero & CTAs: Headline, **Open web app**, and **Download** render cleanly above the fold.\n"
                "- Release banner: The **Gemini 4 Neon and Orchestrator** announcement bar and `Read post` link load cleanly.\n"
                "- Console & network: `0` console errors and `0` failed requests on initial load.",
            timestampLabel: "2m ago",
          ),
          ConversationTurn(
            id: "t_s01_u2",
            isUser: true,
            markdownText: "Check the /download and Open web app navigation targets.",
            timestampLabel: "1m ago",
          ),
          ConversationTurn(
            id: "t_s01_a2",
            isUser: false,
            markdownText: "Verified navigation targets in the active browser tab:\n\n"
                "- Download: Resolves to `/download` with installers for macOS, Windows, and Linux.\n"
                "- Open web app & menu: Links to `antigravity.google.com` and the `EN` locale menu return HTTP `200`.",
            timestampLabel: "1m ago",
          ),
        ],
        artifacts: [],
      ),
      AntigravityConversation(
        id: "conv_s01_mobile_nav",
        projectId: "proj_docs",
        title: "Audit Mobile Nav Contrast",
        branchName: "main",
        updatedAgo: "14m",
        hasUnread: true,
        turns: [
          ConversationTurn(
            id: "t_s01_nav_u1",
            isUser: true,
            markdownText: "Check WCAG AA contrast ratios on the mobile navigation drawer.",
            timestampLabel: "14m ago",
          ),
          ConversationTurn(
            id: "t_s01_nav_a1",
            isUser: false,
            markdownText:
                "All primary links meet **7.4:1** contrast on `#111114`. Muted badges should be bumped from `#6D6E76` to `#87888F` to clear 4.5:1.",
            timestampLabel: "14m ago",
          ),
        ],
        artifacts: [],
      ),
      AntigravityConversation(
        id: "conv_s01_retry_backoff",
        projectId: "proj_checkout",
        title: "Add Retry Backoff Tests",
        branchName: "main",
        updatedAgo: "1h",
        hasUnread: true,
        turns: [
          ConversationTurn(
            id: "t_s01_chk_u1",
            isUser: true,
            markdownText: "Add exponential backoff unit tests for 429 webhook retries in src/retry.js.",
            timestampLabel: "1h ago",
          ),
          ConversationTurn(
            id: "t_s01_chk_a1",
            isUser: false,
            markdownText:
                "Added deterministic jittered backoff tests covering `429` and `503` responses with max-attempt cap verification.",
            timestampLabel: "1h ago",
          ),
        ],
        artifacts: [],
      ),
    ];
  }

  static List<ReviewDiffFile> createInitialBookmarksDiffs() {
    return const [
      ReviewDiffFile(
        id: "diff_bookmarks_js",
        filename: "bookmarks.js",
        directory: "src/routes",
        status: GitFileStatus.modified,
        isStaged: true,
        linesAdded: 10,
        linesRemoved: 0,
        lines: [
          DiffLine(oldLineNumber: 1, newLineNumber: 1, text: "const { Router } = require('express');"),
          DiffLine(oldLineNumber: 2, newLineNumber: 2, text: "const { db } = require('../db');"),
          DiffLine(oldLineNumber: 3, newLineNumber: 3, text: ""),
          DiffLine(
            text: "+6 more lines",
            kind: DiffLineKind.hiddenExpander,
            expandedLines: [
              DiffLine(oldLineNumber: 4, newLineNumber: 4, text: "const router = Router();"),
              DiffLine(oldLineNumber: 5, newLineNumber: 5, text: ""),
              DiffLine(oldLineNumber: 6, newLineNumber: 6, text: "router.get('/', (req, res) => {"),
              DiffLine(oldLineNumber: 7, newLineNumber: 7, text: "  const rows = db"),
              DiffLine(
                oldLineNumber: 8,
                newLineNumber: 8,
                text: "    .prepare('SELECT id, url, title, tags, unread, favorite, created_at FROM bookmarks WHERE user_id = ?')",
              ),
              DiffLine(oldLineNumber: 9, newLineNumber: 9, text: "    .all(req.user.id);"),
            ],
          ),
          DiffLine(oldLineNumber: 10, newLineNumber: 10, text: "  res.json(rows);"),
          DiffLine(oldLineNumber: 11, newLineNumber: 11, text: "});"),
          DiffLine(oldLineNumber: 12, newLineNumber: 12, text: ""),
          DiffLine(
            newLineNumber: 13,
            text: "router.get('/:id', (req, res) => {",
            kind: DiffLineKind.added,
          ),
          DiffLine(
            newLineNumber: 14,
            text: "  const row = db",
            kind: DiffLineKind.added,
          ),
          DiffLine(
            newLineNumber: 15,
            text: "    .prepare('SELECT id, url, title, tags, unread, favorite, created_at FROM bookmarks WHERE id = ? AND user_id = ?')",
            kind: DiffLineKind.added,
          ),
          DiffLine(
            newLineNumber: 16,
            text: "    .get(req.params.id, req.user.id);",
            kind: DiffLineKind.added,
          ),
          DiffLine(
            newLineNumber: 17,
            text: "  if (!row) {",
            kind: DiffLineKind.added,
          ),
          DiffLine(
            newLineNumber: 18,
            text: "    return res.status(404).json({ error: 'not_found' });",
            kind: DiffLineKind.added,
          ),
          DiffLine(
            newLineNumber: 19,
            text: "  }",
            kind: DiffLineKind.added,
          ),
          DiffLine(
            newLineNumber: 20,
            text: "  res.json(row);",
            kind: DiffLineKind.added,
          ),
          DiffLine(
            newLineNumber: 21,
            text: "});",
            kind: DiffLineKind.added,
          ),
          DiffLine(
            newLineNumber: 22,
            text: "",
            kind: DiffLineKind.added,
          ),
          DiffLine(oldLineNumber: 13, newLineNumber: 23, text: "router.post('/', (req, res) => {"),
          DiffLine(oldLineNumber: 14, newLineNumber: 24, text: "  const { url, title = null, tags = [] } = req.body || {};"),
          DiffLine(oldLineNumber: 15, newLineNumber: 25, text: "  if (!url) {"),
        ],
      ),
      ReviewDiffFile(
        id: "diff_bookmarks_test_js",
        filename: "bookmarks.test.js",
        directory: "test",
        status: GitFileStatus.modified,
        isStaged: false,
        linesAdded: 20,
        linesRemoved: 0,
        lines: [
          DiffLine(oldLineNumber: 32, newLineNumber: 32, text: "test('requires a url to create a bookmark', async () => {"),
          DiffLine(oldLineNumber: 33, newLineNumber: 33, text: "  const res = await request(app).post('/v1/bookmarks').send({});"),
          DiffLine(oldLineNumber: 34, newLineNumber: 34, text: "  assert.equal(res.status, 400);"),
          DiffLine(oldLineNumber: 35, newLineNumber: 35, text: "});"),
          DiffLine(
            newLineNumber: 36,
            text: "",
            kind: DiffLineKind.added,
          ),
          DiffLine(
            newLineNumber: 37,
            text: "test('returns one of the caller\\'s bookmarks by id', async () => {",
            kind: DiffLineKind.added,
          ),
          DiffLine(
            newLineNumber: 38,
            text: "  const res = await request(app).get('/v1/bookmarks/1').set('X-API-Key', validKey);",
            kind: DiffLineKind.added,
          ),
          DiffLine(
            newLineNumber: 39,
            text: "  assert.equal(res.status, 200);",
            kind: DiffLineKind.added,
          ),
          DiffLine(
            newLineNumber: 40,
            text: "  assert.equal(res.body.id, 1);",
            kind: DiffLineKind.added,
          ),
          DiffLine(
            newLineNumber: 41,
            text: "});",
            kind: DiffLineKind.added,
          ),
          DiffLine(
            newLineNumber: 42,
            text: "test('returns 404 when bookmark is not found or owned by another user', async () => {",
            kind: DiffLineKind.added,
          ),
          DiffLine(
            newLineNumber: 43,
            text: "  const res = await request(app).get('/v1/bookmarks/999').set('X-API-Key', validKey);",
            kind: DiffLineKind.added,
          ),
          DiffLine(
            newLineNumber: 44,
            text: "  assert.equal(res.status, 404);",
            kind: DiffLineKind.added,
          ),
          DiffLine(
            newLineNumber: 45,
            text: "  assert.deepEqual(res.body, { error: 'not_found' });",
            kind: DiffLineKind.added,
          ),
          DiffLine(
            newLineNumber: 46,
            text: "});",
            kind: DiffLineKind.added,
          ),
        ],
      ),
    ];
  }

  static String createCompletedWalkthroughMarkdown({
    required List<InlineReviewComment> addressedComments,
  }) {
    final extraNote = addressedComments.isEmpty
        ? ""
        : "\n> [!NOTE]\n> Addressed ${addressedComments.length} review ${addressedComments.length == 1 ? 'comment' : 'comments'}: ${addressedComments.map((c) => '"${c.body}"').join('; ')}.\n";

    return """
# Walkthrough: `GET /v1/bookmarks/:id` Endpoint

## Changes Made

- [bookmarks.js](file://src/routes/bookmarks.js): Added `GET /:id` route handler that queries a bookmark by `id` and `user_id` (`req.user.id`), returning the bookmark with status `200` or `{ error: 'not_found' }` with status `404` (matching `DELETE /:id`).
- [bookmarks.test.js](file://test/bookmarks.test.js): Added tests verifying:
  - `200` response when fetching an existing bookmark belonging to the caller.
  - `404` `{ error: 'not_found' }` when the bookmark does not exist, belongs to another user, or has a non-numeric ID (`/v1/bookmarks/abc`).
- [README.md](file://README.md): Added `GET /v1/bookmarks/:id` to the documented routes list.
$extraNote
## Validation Results

Ran `npm test`:

```text
✓ lists the caller's bookmarks
✓ rejects a request without an API key
✓ requires a url to create a bookmark
✓ returns one of the caller's bookmarks by id
✓ returns 404 when bookmark is not found, belongs to another user, or id is non-numeric
ℹ tests 5 | pass 5 | fail 0
```
""";
  }
}
