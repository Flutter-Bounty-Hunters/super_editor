import "package:antigravity/domain/antigravity_models.dart";
import "package:antigravity/infrastructure/editor/antigravity_attributions.dart";
import "package:antigravity/infrastructure/editor/antigravity_markdown_serializer.dart";
import "package:flutter_test/flutter_test.dart";
import "package:super_editor/super_editor.dart";

void main() {
  group("AntigravityMarkdownSerializer", () {
    test("deserializes headings, inline formatting, links, and file/artifact refs", () {
      const md = """
# Add `GET /v1/bookmarks/:id` Endpoint

## Goal Description

Return **404** with `{ "error": "not_found" }` following [api-conventions.md](file://api-conventions.md) and [plan](artifact://art_plan_1) or [docs](https://antigravity.google/docs).
""";

      final doc = AntigravityMarkdownSerializer.deserialize(md);
      expect(doc.nodeCount, 3);

      final h1 = doc.getNodeAt(0)! as ParagraphNode;
      expect(h1.getMetadataValue(NodeMetadata.blockType), header1Attribution);
      expect(h1.text.toPlainText(), "Add GET /v1/bookmarks/:id Endpoint");
      expect(h1.text.getAllAttributionsAt(5).contains(codeAttribution), isTrue);

      final h2 = doc.getNodeAt(1)! as ParagraphNode;
      expect(h2.getMetadataValue(NodeMetadata.blockType), header2Attribution);

      final body = doc.getNodeAt(2)! as ParagraphNode;
      final plain = body.text.toPlainText();
      final fileRefOffset = plain.indexOf("api-conventions.md");
      final fileAttrs = body.text.getAllAttributionsAt(fileRefOffset);
      expect(
        fileAttrs.any((a) => a is FileReferenceAttribution && !a.isArtifact && a.target == "api-conventions.md"),
        isTrue,
      );

      final artRefOffset = plain.indexOf("plan");
      final artAttrs = body.text.getAllAttributionsAt(artRefOffset);
      expect(
        artAttrs.any((a) => a is FileReferenceAttribution && a.isArtifact && a.target == "art_plan_1"),
        isTrue,
      );

      final linkOffset = plain.indexOf("docs");
      final linkAttrs = body.text.getAllAttributionsAt(linkOffset);
      expect(linkAttrs.any((a) => a is LinkAttribution && a.plainTextUri == "https://antigravity.google/docs"), isTrue);
    });

    test("deserializes and round-trips callout alerts, fenced diff blocks, tables, dividers, lists, and images", () {
      const md = """
> [!NOTE]
> All route handlers scope queries by `req.user.id`.

```diff
+router.get('/:id', handler);
-router.get('/old', handler);
```

| Scenario | Status |
| :--- | :--- |
| Owned bookmark | `200` |
| Missing ID | `404` |

---

- [x] Implement handler
- [ ] Add rate limit
- Outer bullet
  - Nested bullet

1. First step
2. Second step

![Homepage Hero](preview://antigravity-hero)
""";

      final doc = AntigravityMarkdownSerializer.deserialize(md);
      expect(doc.getNodeAt(0), isA<ParagraphNode>());
      expect(
        (doc.getNodeAt(0)! as ParagraphNode).getMetadataValue(NodeMetadata.blockType),
        calloutBlockAttribution,
      );
      expect(
        (doc.getNodeAt(0)! as ParagraphNode).getMetadataValue(AntigravityNodeMetadata.calloutKind),
        "NOTE",
      );

      expect(doc.getNodeAt(1), isA<ParagraphNode>());
      expect(
        (doc.getNodeAt(1)! as ParagraphNode).getMetadataValue(AntigravityNodeMetadata.codeLanguage),
        "diff",
      );

      expect(doc.getNodeAt(2), isA<AntigravityTableNode>());
      final table = doc.getNodeAt(2)! as AntigravityTableNode;
      expect(table.headers, ["Scenario", "Status"]);
      expect(table.rows.length, 2);

      expect(doc.getNodeAt(3), isA<HorizontalRuleNode>());
      expect(doc.getNodeAt(4), isA<TaskNode>());
      expect((doc.getNodeAt(4)! as TaskNode).isComplete, isTrue);
      expect((doc.getNodeAt(5)! as TaskNode).isComplete, isFalse);
      expect((doc.getNodeAt(7)! as ListItemNode).indent, 1);
      expect((doc.getNodeAt(8)! as ListItemNode).type, ListItemType.ordered);
      expect(doc.getNodeAt(10), isA<AntigravityEmbeddedImageNode>());

      final roundTripped = AntigravityMarkdownSerializer.serialize(doc);
      expect(roundTripped, contains("> [!NOTE]"));
      expect(roundTripped, contains("```diff"));
      expect(roundTripped, contains("| Scenario | Status |"));
      expect(roundTripped, contains("---"));
      expect(roundTripped, contains("- [x] Implement handler"));
      expect(roundTripped, contains("![Homepage Hero](preview://antigravity-hero)"));
    });

    test("applies inline comment highlights and find query highlights onto text nodes", () {
      final doc = AntigravityMarkdownSerializer.deserialize(
        "Check bookmarks endpoint for non-numeric bookmarks IDs.",
        inlineComments: [
          InlineReviewComment(
            id: "c_1",
            targetId: "art_1",
            targetTitle: "Implementation Plan",
            lineLabel: "Section 1",
            anchorNodeId: "p_0",
            startOffset: 0,
            endOffset: 5,
            quotedExcerpt: "Check",
            body: "Add validation",
            createdAt: DateTime(2026, 12, 15),
          ),
        ],
        findQuery: "bookmarks",
      );

      final node = doc.getNodeAt(0)! as ParagraphNode;
      expect(
        node.text.getAllAttributionsAt(2).any((a) => a is InlineCommentHighlightAttribution && a.commentId == "c_1"),
        isTrue,
      );
      expect(node.text.getAllAttributionsAt(8).contains(findMatchAttribution), isTrue);
      expect(node.text.getAllAttributionsAt(42).contains(findMatchAttribution), isTrue);
    });
  });
}
