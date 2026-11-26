# Captured content attribution

Captured 2026-10-29 for offline layout reproduction. `../sources.json` records
individual URLs and hashes. The app changes presentation, not selected text.

- **Wikipedia contributors**, “Portrait of Ada Lovelace,” revision 1362383547:
  https://en.wikipedia.org/w/index.php?title=Portrait_of_Ada_Lovelace&oldid=1362383547
  Article text is CC BY-SA 4.0; license text is bundled. Selected body, references,
  bibliography and infobox are rendered with Flutter, different typography and
  a dark theme. Navigation, editing controls and the stub notice are not selected.
  Contributor history is linked from the source page.
- **Margaret Sarah Carpenter**, *Portrait of Ada Lovelace*, 1836. Public-domain
  painting reproduction: https://commons.wikimedia.org/wiki/File:Ada_Lovelace.jpg
  The bundled file is the actual 500px source thumbnail, not a substitute image.
- **R. Fielding, M. Nottingham, J. Reschke**, RFC 9110, *HTTP Semantics*, June 2022,
  section 9.3.1: https://www.rfc-editor.org/rfc/rfc9110.html#section-9.3.1
  Copyright (c) 2022 IETF Trust and the persons identified as the document authors.
  All rights reserved. Subject to BCP 78 and IETF Trust Legal Provisions; a copy
  of the linked provisions is bundled as `ietf-license.html`.
- **Allen Institute for AI / WildChat contributors**, WildChat-1M, dataset revision
  7d6490e462285cf85d91eabea0f9a954fbddcd1f:
  https://huggingface.co/datasets/allenai/WildChat-1M
  Dataset card and ODC Attribution 1.0 license are bundled. Rows 63 and 170 retain
  complete conversations; only network/location metadata and moderation fields
  are omitted. Conversation hashes identify the rows independently of viewer
  indices. The dataset card explains collection and consent.
- **Eric Wieser and Chris Henson**, Lean community public Zulip discussion,
  messages 571712464, 571712677 and 572369490. Chris's reply quotes
  **Violeta Hernández** and includes his actual attached screenshot:
  https://leanprover-community.github.io/archive/stream/113488-general/topic/Tactics.20are.20now.20available.20in.20the.20API.20docs.html
  Original attribution and timestamps are retained. Public conversation content
  is not assumed to inherit a software repository's license. These are attributed
  excerpts used to reproduce actual message layout.
- **Zulip contributors**, `web/styles/rendered_markdown.css`, exact revision URL
  in `../sources.json`. Apache 2.0 license bundled as `zulip-LICENSE`. Flutter
  mention styling follows its padding, radius, no-wrap rule and font scale;
  colors are adapted to the app.
