# Slack for Desktop — Clone Scope Boundary

Clean binary scope boundary for implementing `app_clones/slack/` with `super_editor`. Zero invented chrome, zero artificial feature tiers.

---

## In Scope

Every genuine primary-screen workspace, channel messaging, thread, and rich-text document-editor capability of Slack for Desktop (`4.53.304`, Dec 2026):

1. **Authentic Dual-Sidebar Desktop Window Shell (Light Aubergine + Native Dark Mode):**
   - Top `#4A154B` titlebar with Back/Forward history controls and centered `#754B78` workspace search bar (`⌘K` Quick Switcher & `⌘F` in-channel search).
   - Left `70 px` primary navigation rail (Workspace badge, `Home`, `DMs`, `Activity`, `More`, bottom Create `+` menu, Profile avatar with active presence dot & Appearance Light/Dark toggle inside authentic Slack Profile → Preferences menu).
   - `240 px` `#522854` channel sidebar (Workspace header + filter + New Message button, `Threads` / `Drafts & sent` quick links, collapsible `Channels` and `Direct messages` sections, `#F9F0FF` active channel pill, unread bold indicators, and live channel/DM switching).
   - Center channel view with `#channel-name` header, member avatar stack pill, Huddles pill, More menu, scrollable message feed with clickable `Today ⌄` / date divider pills (`Jump to...` menu), and docked bottom `SuperEditor` message composer.
   - Right-hand `Thread` side panel (`S08`, `S09`) with root message, `N replies` divider, replies list, independent `SuperEditor` thread composer (`Reply...`), and `Also send to #<channel>` broadcast checkbox.

2. **`SuperEditor` Rich-Text Message Composer (Primary Channel, Thread & Inline Edit):**
   - Full live WYSIWYG formatting toolbar (`Aa` toggle + `B`, `I`, `U`, `S`, `¶ ⌄` Big/Medium/Small headings, `🔗` Link modal, Ordered list, Bulleted list, Blockquote, Inline code, Code block, Horizontal divider) plus Markup mode toggle (`Format messages with markup`).
   - All live inline & block markdown triggers (`*bold*`, `**bold**`, `_italic_`, `~strike~`, `` `code` ``, ```` ``` ````, `> `, `* `, `- `, `1. `, `# `, `## `, `### `), list nesting (`Tab` / `⇧Tab`), empty-item list/quote exit, and `Enter` to send vs. `⇧Enter` for newline.
   - Complete macOS keyboard shortcut suite (`⌘B`, `⌘I`, `⌘U`, `⌘⇧X`, `⌘⇧U`, `⌘⇧9`, `⌘⇧C`, `⌘⌥⇧C`, `⌘⇧7`, `⌘⇧8`, `⌘⇧F`, `⌘⇧Enter` snippet conversion, `↑` in empty composer to edit last message, paste URL over selection `⌘V`).
   - Composer bottom bar (`+` Attach menu, `Aa` toggle, `☺` Emoji Picker, `@` Mention trigger, `✎` Drafts popover, `[/]` Slash commands, Schedule message menu, green `#007A5A` Send button, and `↕` height expand toggle).
   - Per-channel unsent draft persistence (`Drafts & sent` view + `✎` button) and scheduled messages queue.

3. **Autocomplete Popovers, Dialogs & Interactive Message Feed:**
   - Live `@mention` (`@user`, `@channel`, `@here`, `@everyone`), `#channel`, `:emoji:` (with yellow match highlights), and `/slash` command autocomplete popovers anchored cleanly above the composer.
   - Full categorized Emoji Picker popover (Search, Category tabs, Grid, Handy Reactions) for both composer insertion and message reactions.
   - `Add link` modal (`Text`, `Link`, `Cancel`, `Save`) and `Create a code snippet` modal (`Title`, `Language`, code editor).
   - Message hover floating action bar (`Add reaction`, `Reply in thread`, `Forward`, `Save`, `More actions ⋮`) and More Actions dropdown (`Edit message`, `Add to saved`, `Copy link`, `Copy message`, `Pin to channel`, `Delete message...`).
   - In-place `SuperEditor` inline message editing with `Cancel` / `Save Changes` and `(edited)` indicator.
   - Emoji reaction pill toggling, inline hex color swatches (`#RRGGBB`), native pasted/inserted Slack tables (composer chip → bordered grid table), syntax-highlighted code snippets with line numbers + copy button, image/file attachment cards, and collapsible link unfurl preview cards.

4. **Headless / API-Verified Capabilities (No Added UI Chrome):**
   - Programmatic Markdown/Slack `mrkdwn` serialization & deserialization, pasted TSV/pipe-table parsing into native table blocks, and clipboard URL-over-selection link wrapping — verified via automated unit & widget tests without adding non-Slack chrome.

---

## Out of Scope

Explicitly excluded non-document product infrastructure, invented demo chrome, and separate embedded applications:

- **Invented showcase/debug chrome:** No extra top demo banners, non-Slack toolbar buttons, AST inspector drawers, or floating theme-switcher widgets outside Slack's real Profile/Preferences menu.
- **Auth, backend & real-time networking:** No OAuth/SSO login, WebSockets, cloud persistence, push notifications, or workspace admin/billing consoles.
- **Live audio/video & WebRTC:** No real microphone/camera Huddles streaming or live audio/video clip recording (static visual Huddles pill/banner and mock audio clip playback UI are sufficient where seeded).
- **Separate embedded Slack apps:** No standalone **Slack Canvas** full-page collaborative document editor, **Slack Lists** spreadsheet/kanban database, **Workflow Builder**, **Slackbot / Agentforce LLM backend**, or external third-party MCP/Jira/Salesforce integrations.
- **Binary OS export pipelines:** No PDF export or OS file-system daemon syncing.
