import "package:jaspr/dom.dart";
import "package:jaspr/jaspr.dart";

/// Unified hero paper composition: a central landscape desktop document sheet
/// with three scattered, soft-shadowed paper specimens below it for AI composing,
/// mobile chat, and modern team chat composing.
class HomeHeroShowcase extends StatelessComponent {
  const HomeHeroShowcase({super.key});

  @override
  Component build(BuildContext context) {
    return const div(
      classes: "se-hero-collage",
      attributes: {"aria-label": "Super Editor document, AI composer, mobile chat, and team chat composer examples"},
      [
        _CenterDocumentPaper(),
        div(classes: "se-hero-satellites", [
          _AiComposerPaper(),
          _MobileChatPaper(),
          _UserComposerPaper(),
        ]),
      ],
    );
  }
}

class _CenterDocumentPaper extends StatelessComponent {
  const _CenterDocumentPaper();

  @override
  Component build(BuildContext context) {
    return const article(classes: "se-paper-sheet se-paper-doc", [
      div(classes: "se-doc-meta-row", [
        div(classes: "se-doc-tags", [
          span(classes: "se-doc-tag", [Component.text("Product Spec")]),
          span(classes: "se-doc-tag", [Component.text("Q4 Release")]),
        ]),
        span(classes: "se-doc-status", [
          span(classes: "se-doc-status-dot", []),
          Component.text("Editing"),
        ]),
      ]),
      h2(classes: "se-doc-title", [Component.text("Autumn Launch Brief")]),
      p(classes: "se-doc-p", [
        Component.text("Every rich text surface runs on "),
        span(classes: "se-doc-selection", [
          Component.text("one Flutter engine"),
          span(
            classes: "se-doc-toolbar",
            attributes: {"aria-hidden": "true"},
            [
              span(classes: "se-doc-tb-btn se-doc-tb-active", [strong([Component.text("B")])]),
              span(classes: "se-doc-tb-btn", [em([Component.text("I")])]),
              span(classes: "se-doc-tb-btn se-doc-tb-u", [Component.text("U")]),
              span(classes: "se-doc-tb-btn se-doc-tb-s", [Component.text("S")]),
              span(classes: "se-doc-tb-sep", []),
              span(classes: "se-doc-tb-btn se-doc-tb-mono", [Component.text("<>")]),
              span(classes: "se-doc-tb-btn", [Component.text("Link")]),
            ],
          ),
        ]),
        Component.text(" — led by "),
        span(classes: "se-doc-mention", [
          span(classes: "se-doc-avatar", [Component.text("M")]),
          Component.text("@Maya Lin"),
        ]),
        Component.text(
          " with zero WebViews and complete control over layout, styling, and input.",
        ),
      ]),
      h3(classes: "se-doc-h2", [Component.text("Shipping Milestones")]),
      div(classes: "se-doc-checklist", [
        div(classes: "se-doc-check-row", [
          span(classes: "se-doc-checkbox se-doc-checkbox-done", [Component.text("✓")]),
          span(classes: "se-doc-check-text se-doc-check-done", [
            Component.text("Custom document blocks, inline chips, and floating toolbars"),
          ]),
        ]),
        div(classes: "se-doc-check-row", [
          span(classes: "se-doc-checkbox se-doc-checkbox-done", [Component.text("✓")]),
          span(classes: "se-doc-check-text se-doc-check-done", [
            Component.text("AI agent composers with @context mentions and /commands"),
          ]),
        ]),
        div(classes: "se-doc-check-row", [
          span(classes: "se-doc-checkbox", []),
          span(classes: "se-doc-check-text", [
            Component.text("Mobile chat threads, inline replies, and smooth read-only views"),
            span(classes: "se-paper-caret", []),
          ]),
        ]),
      ]),
      div(classes: "se-doc-callout", [
        span(classes: "se-doc-callout-label", [Component.text("Architecture Note")]),
        p(classes: "se-doc-callout-text", [
          Component.text(
            "Compose your own document nodes, attributions, and keyboard shortcuts without fighting a closed editor.",
          ),
        ]),
      ]),
    ]);
  }
}

/// Shared modern AI composer surface used in both the hero collage and capabilities card.
class AiComposerContent extends StatelessComponent {
  static const _fileIconSvg =
      '<svg width="12" height="12" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path d="M14 2H6a2 2 0 0 0-2 2v16a2 2 0 0 0 2 2h12a2 2 0 0 0 2-2V8z"/><polyline points="14 2 14 8 20 8"/></svg>';
  static const _plusIconSvg =
      '<svg width="15" height="15" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" aria-hidden="true"><path d="M12 5v14M5 12h14"/></svg>';
  static const _slidersIconSvg =
      '<svg width="13" height="13" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><line x1="4" y1="21" x2="4" y2="14"/><line x1="4" y1="10" x2="4" y2="3"/><line x1="12" y1="21" x2="12" y2="12"/><line x1="12" y1="8" x2="12" y2="3"/><line x1="20" y1="21" x2="20" y2="16"/><line x1="20" y1="12" x2="20" y2="3"/><line x1="1" y1="14" x2="7" y2="14"/><line x1="9" y1="8" x2="15" y2="8"/><line x1="17" y1="16" x2="23" y2="16"/></svg>';
  static const _chevronDownSvg =
      '<svg width="12" height="12" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><polyline points="6 9 12 15 18 9"/></svg>';
  static const _micIconSvg =
      '<svg width="15" height="15" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.9" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path d="M12 1a3 3 0 0 0-3 3v8a3 3 0 0 0 6 0V4a3 3 0 0 0-3-3z"/><path d="M19 10v2a7 7 0 0 1-14 0v-2"/><line x1="12" y1="19" x2="12" y2="23"/><line x1="8" y1="23" x2="16" y2="23"/></svg>';
  static const _arrowUpSvg =
      '<svg width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.4" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><line x1="12" y1="19" x2="12" y2="5"/><polyline points="5 12 12 5 19 12"/></svg>';

  const AiComposerContent({super.key});

  @override
  Component build(BuildContext context) {
    return const div(classes: "se-ai-composer-inner", [
      div(classes: "se-ai-input-area", [
        Component.text("Summarize "),
        span(classes: "se-chip se-chip-file", [
          RawText(_fileIconSvg),
          Component.text("launch-brief.md"),
        ]),
        Component.text(" and draft "),
        span(classes: "se-chip se-chip-cmd", [Component.text("/release-notes")]),
        span(classes: "se-paper-caret", []),
      ]),
      div(classes: "se-ai-toolbar", [
        div(classes: "se-ai-toolbar-left", [
          span(classes: "se-ai-icon-btn", [RawText(_plusIconSvg)]),
          span(classes: "se-ai-mode-chip", [
            RawText(_slidersIconSvg),
            Component.text("Plan"),
            RawText(_chevronDownSvg),
          ]),
          span(classes: "se-ai-model-btn", [
            Component.text("Auto"),
            RawText(_chevronDownSvg),
          ]),
        ]),
        div(classes: "se-ai-toolbar-right", [
          span(classes: "se-ai-icon-btn", [RawText(_micIconSvg)]),
          span(classes: "se-ai-send-btn", [RawText(_arrowUpSvg)]),
        ]),
      ]),
    ]);
  }
}

class _AiComposerPaper extends StatelessComponent {
  const _AiComposerPaper();

  @override
  Component build(BuildContext context) {
    return const article(classes: "se-paper-sheet se-paper-float se-paper-ai", [
      span(classes: "se-paper-kicker", [Component.text("AI Composer")]),
      AiComposerContent(),
    ]);
  }
}

class _UserComposerPaper extends StatelessComponent {
  static const _linkIconSvg =
      '<svg width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.9" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path d="M10 13a5 5 0 0 0 7.54.54l3-3a5 5 0 0 0-7.07-7.07l-1.72 1.71"/><path d="M14 11a5 5 0 0 0-7.54-.54l-3 3a5 5 0 0 0 7.07 7.07l1.71-1.71"/></svg>';
  static const _listUlSvg =
      '<svg width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.9" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><line x1="9" y1="6" x2="20" y2="6"/><line x1="9" y1="12" x2="20" y2="12"/><line x1="9" y1="18" x2="20" y2="18"/><circle cx="4" cy="6" r="1" fill="currentColor"/><circle cx="4" cy="12" r="1" fill="currentColor"/><circle cx="4" cy="18" r="1" fill="currentColor"/></svg>';
  static const _codeIconSvg =
      '<svg width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.9" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><polyline points="16 18 22 12 16 6"/><polyline points="8 6 2 12 8 18"/></svg>';
  static const _plusIconSvg =
      '<svg width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.1" stroke-linecap="round" aria-hidden="true"><path d="M12 5v14M5 12h14"/></svg>';
  static const _smileIconSvg =
      '<svg width="15" height="15" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><circle cx="12" cy="12" r="10"/><path d="M8 14s1.5 2 4 2 4-2 4-2"/><line x1="9" y1="9" x2="9.01" y2="9"/><line x1="15" y1="9" x2="15.01" y2="9"/></svg>';
  static const _atIconSvg =
      '<svg width="15" height="15" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><circle cx="12" cy="12" r="4"/><path d="M16 8v5a3 3 0 0 0 6 0v-1a10 10 0 1 0-3.92 7.94"/></svg>';
  static const _clipIconSvg =
      '<svg width="15" height="15" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path d="M21.44 11.05l-9.19 9.19a6 6 0 0 1-8.49-8.49l9.19-9.19a4 4 0 0 1 5.66 5.66l-9.2 9.19a2 2 0 0 1-2.83-2.83l8.49-8.48"/></svg>';
  static const _sendIconSvg =
      '<svg width="13" height="13" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.1" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path d="M22 2L11 13"/><path d="M22 2l-7 20-4-9-9-4 20-7z"/></svg>';
  static const _chevronDownSvg =
      '<svg width="11" height="11" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.3" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><polyline points="6 9 12 15 18 9"/></svg>';

  const _UserComposerPaper();

  @override
  Component build(BuildContext context) {
    return const article(classes: "se-paper-sheet se-paper-float se-paper-user-composer", [
      span(classes: "se-paper-kicker", [Component.text("Chat Composer")]),
      div(classes: "se-chat-box", [
        div(classes: "se-chat-fmt-bar", [
          span(classes: "se-chat-fmt-item se-chat-fmt-active", [strong([Component.text("B")])]),
          span(classes: "se-chat-fmt-item", [em([Component.text("I")])]),
          span(classes: "se-chat-fmt-item se-chat-fmt-u", [Component.text("U")]),
          span(classes: "se-chat-fmt-item se-chat-fmt-s", [Component.text("S")]),
          span(classes: "se-chat-fmt-sep", []),
          span(classes: "se-chat-fmt-item", [RawText(_linkIconSvg)]),
          span(classes: "se-chat-fmt-item", [RawText(_listUlSvg)]),
          span(classes: "se-chat-fmt-sep", []),
          span(classes: "se-chat-fmt-item", [RawText(_codeIconSvg)]),
        ]),
        div(classes: "se-chat-box-input", [
          Component.text("Hey "),
          span(classes: "se-chip se-chip-mention", [Component.text("@design")]),
          Component.text(" — the updated "),
          strong([Component.text("toolbar")]),
          Component.text(" and "),
          em([Component.text("checklist")]),
          Component.text(" specs are live."),
          span(classes: "se-paper-caret", []),
        ]),
        div(classes: "se-chat-action-bar", [
          div(classes: "se-chat-action-left", [
            span(classes: "se-chat-plus-circle", [RawText(_plusIconSvg)]),
            span(classes: "se-chat-aa-btn", [Component.text("Aa")]),
            span(classes: "se-chat-ghost-icon", [RawText(_smileIconSvg)]),
            span(classes: "se-chat-ghost-icon", [RawText(_atIconSvg)]),
            span(classes: "se-chat-ghost-icon", [RawText(_clipIconSvg)]),
          ]),
          div(classes: "se-chat-send-split", [
            span(classes: "se-chat-send-main", [RawText(_sendIconSvg)]),
            span(classes: "se-chat-send-divider", []),
            span(classes: "se-chat-send-caret", [RawText(_chevronDownSvg)]),
          ]),
        ]),
      ]),
    ]);
  }
}

class _MobileChatPaper extends StatelessComponent {
  const _MobileChatPaper();

  @override
  Component build(BuildContext context) {
    return const article(classes: "se-paper-sheet se-paper-float se-paper-chat", [
      span(classes: "se-paper-kicker", [Component.text("Mobile Chat")]),
      div(classes: "se-chat-thread", [
        div(classes: "se-chat-bubble-in", [
          Component.text("Can we support bold text and mentions on phone?"),
        ]),
        div(classes: "se-chat-bubble-out-wrap", [
          div(classes: "se-chat-bubble-out", [
            Component.text("Already in — "),
            strong([Component.text("bold")]),
            Component.text(", mentions, and inline replies."),
          ]),
          span(classes: "se-chat-reaction", [Component.text("👍 2")]),
        ]),
      ]),
      div(classes: "se-chat-pill-input", [
        span(classes: "se-chat-plus", [Component.text("+")]),
        span(classes: "se-chat-placeholder", [Component.text("Message Maya...")]),
        span(classes: "se-chat-send", [Component.text("↑")]),
      ]),
    ]);
  }
}
