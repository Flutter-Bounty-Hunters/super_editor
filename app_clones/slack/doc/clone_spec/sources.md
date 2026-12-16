# Slack for Desktop — Provenance & Sources

All sources consulted on **2026-12-15** to ground `app_clones/slack/doc/clone_spec/`:

## Official APIs & App Store Metadata
- **Apple iTunes Lookup API (Slack for Desktop macOS, ID `803453959`):** `https://itunes.apple.com/lookup?id=803453959` — Verified latest macOS release `v4.53.304` (`2026-12-08`) and harvested retina App Store screenshots (`S01`, `S02`).

## Official Slack Help Center & Release Notes
- **Format your messages in Slack:** `https://slack.com/help/articles/202288908-Format-your-messages-in-Slack` — Verified December 2026 desktop Writing Space refresh, formatting toolbar options, and harvested official GIF (`S03`, `C01`).
- **Slack keyboard shortcuts:** `https://slack.com/help/articles/201374536-Slack-keyboard-shortcuts` — Verified complete macOS desktop formatting, composer, and navigation shortcut tables.
- **Use threads to organize discussions:** `https://slack.com/help/articles/115000769927-Use-threads-to-organize-discussions` — Verified Thread side panel layout, `Also send to #channel` checkbox, and harvested screenshot (`S09`).
- **Use mentions in Slack:** `https://slack.com/help/articles/205240127-Use-mentions-in-Slack` — Verified `@mention` autocomplete UX and harvested official GIF (`S10`, `C02`).
- **Use emoji and reactions:** `https://slack.com/help/articles/202931348-Use-emoji-and-reactions` — Verified `:emoji:` autocomplete, full Emoji Picker, message hover bar, and harvested official assets (`S11`, `C03`).
- **Share links and set preview preferences:** `https://slack.com/help/articles/204399343-Share-links-and-set-preview-preferences` — Verified automatic link unfurl preview card rules and harvested screenshot (`S12`).
- **Create or paste code snippets in Slack:** `https://slack.com/help/articles/204145658-Create-or-paste-code-snippets-in-Slack` — Verified snippet modal, `⌘⇧Enter` conversion shortcut, line-numbered snippet card (`S12`).
- **Send, schedule, and draft messages:** `https://slack.com/help/articles/201457107-Send-schedule-and-draft-messages` — Verified Drafts button, Drafts & Sent view, and scheduled message behavior.
- **Edit or delete messages:** `https://slack.com/help/articles/202395258-Edit-or-delete-messages` — Verified inline message editing, desktop unsend (`⌘Z`), and deletion behavior.
- **Use dark mode in Slack:** `https://slack.com/help/articles/360019434914-Use-dark-mode-in-Slack` — Verified Light / Dark / System Color Mode preference separation from sidebar themes.
- **Use shortcuts to take actions in Slack:** `https://slack.com/help/articles/360057554553-Use-shortcuts-to-take-actions-in-Slack` — Verified slash command trigger and shortcuts menu.
- **Slack for Mac Release Notes & Updates:** `https://slack.com/release-notes/mac` — Confirmed `4.53.304` (Dec 7–8, 2026) and late-2026 desktop feature rollouts.

## Official Slack Blog & Engineering Design Tokens
- **A redesigned Slack, built for focus:** `https://slack.com/blog/productivity/a-redesigned-slack-built-for-focus` — Verified Dual-Sidebar Navigation Rail (`Home`, `DMs`, `Activity`, `More`, `Create +`, bottom-left Profile) architecture.
- **Slack Engineering — Building Dark Mode on Desktop (`--sk_*` CSS Tokens):** `https://slack.engineering/` — Cross-referenced `--sk_primary_foreground`, `--sk_primary_background`, `--sk_highlight`, and `Slack-Lato` font stack.

## Vetted Live Late-2026 Slack Web/Desktop Captures
- **Slack Green Live Feature Tests (Oct–Dec 2026):**
  - `https://slack.green/en/blog/slack-formatting-toolbar-missing` (`S04` — composer in 3 toolbar modes)
  - `https://slack.green/en/blog/convert-slack-message-to-markdown` (`S05`, `S06` — full late-2026 composer with `¶ ⌄` & Divider + rendered channel messages)
  - `https://slack.green/en/blog/how-to-copy-a-slack-thread` (`S07`, `S08` — Dec 2, 2026 Thread side panel, message hover action bar, and More Actions dropdown)
  - `https://slack.green/en/blog/how-to-make-a-table-in-slack` (`S13` — Nov 2026 pasted Table chip in composer & native rendered table)
  - `https://slack.green/en/blog/slack-block-kit-markdown` & `https://slack.green/en/blog/slack-text-color` (`S14` — headings, dividers, checkboxes, code block with copy button, self-mention highlight, attachment bars, inline hex color swatches)
  - `https://slack.green/en/blog/slack-jump-to-date` (`S15` — date divider pill & `Jump to...` dropdown)
  - `https://slack.green/en/blog/slack-dark-mode` (`S16` — Nov 2026 Light vs. Dark Color Mode pixel comparison)
