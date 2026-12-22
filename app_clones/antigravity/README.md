# Google Antigravity App Clone

A Flutter macOS desktop clone of **Google Antigravity App (v2.41.1)** powered by `super_editor`.

## Features

- **Authentic 3-Pane Antigravity Dark Shell:** Collapsible Project Sidebar (`⌘B`), Center Conversation Stream with turn navigator dots and Split View (`⌘D` / `⌘⇧D`), top-right floating Overview panel (`⌘⌥O`), and Tabbed Side Panel (`⌘⇧B`, `⌘T`, `⌘W`, `⌘⇧T`, `⌘⇧M` Maximize with floating composer pill).
- **`SuperEditor` Prompt Composer:** Multi-line rich prompting (`Enter` sends, `⇧Enter` newline), live `@` fuzzy context mentions (`Browse` Rules/Conversations, `Plugins`, `Files`) inserted as inline chips, chainable `/` slash commands (`/plan`, `/grill-me`, `/goal`, `/swarm`, `/browser`, `/btw`, `/compact`, `/learn`), docked `N Comments` & `Quote` chips with hover previews, Model & Reasoning Effort selector (`⌘/`), and Permissions preset picker (`Request Review`, `Default`, `Auto`, `Turbo`).
- **`SuperEditor` Artifact Viewer & Inline Commenting:** Renders rich Markdown Implementation Plans and Walkthroughs (headings with nested inline code pills, clickable file chips, nested lists, GitHub-style `NOTE` callouts, GFM tables, syntax-highlighted diff/code blocks with Copy, dividers, embedded screenshots with captions) with text selection → `Comment c` / `Quote ⌘L` popups, anchored inline comment cards, and full `Proceed Ctrl+↵` review workflow.
- **Review Changes Diff Pane, Files, Terminal & Browser Tabs:** Syntax-highlighted unified diffs with dual line numbers, `+N more lines` context expansion, per-line inline comments, stage/unstage sidebar, and Commit dialog.
- **Command Palette (`⌘K`, `⌘P`, `⌘⇧P`, `⌘⇧K`) & In-Pane Find (`⌘F`):** Full-text conversation/file/command/project search with `#2F71E3` highlights, plus conversation forking.

## Reference Specification

See [`doc/clone_spec/`](doc/clone_spec/) for the full visual spec, pixel-sampled design tokens, UX behaviors, content matrix, and curated screenshots.
