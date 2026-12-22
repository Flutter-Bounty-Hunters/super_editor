// dart format off
// ignore_for_file: type=lint

// GENERATED FILE, DO NOT MODIFY
// Generated with jaspr_builder

import 'package:jaspr/server.dart';
import 'package:website/amber/amber_header.dart' as _amber_header;
import 'package:website/byline/byline_header.dart' as _byline_header;
import 'package:website/elemental/elemental_header.dart' as _elemental_header;
import 'package:website/elephant/elephant_header.dart' as _elephant_header;
import 'package:website/feather/feather_header.dart' as _feather_header;
import 'package:website/homepage/attributed_text_embed.dart'
    as _attributed_text_embed;
import 'package:website/homepage/featured_editor_embed.dart'
    as _featured_editor_embed;
import 'package:website/homepage/home_header.dart' as _home_header;
import 'package:website/homepage/selectable_text_embed.dart'
    as _selectable_text_embed;
import 'package:website/homepage/super_text_field_embed.dart'
    as _super_text_field_embed;
import 'package:website/spindle/spindle_header.dart' as _spindle_header;
import 'package:website/super_docs/super_docs_header.dart'
    as _super_docs_header;
import 'package:website/super_messenger/super_messenger_header.dart'
    as _super_messenger_header;

/// Default [ServerOptions] for use with your Jaspr project.
///
/// Use this to initialize Jaspr **before** calling [runApp].
///
/// Example:
/// ```dart
/// import 'main.server.options.dart';
///
/// void main() {
///   Jaspr.initializeApp(
///     options: defaultServerOptions,
///   );
///
///   runApp(...);
/// }
/// ```
ServerOptions get defaultServerOptions => ServerOptions(
  clientId: 'main.client.dart.js',
  clients: {
    _amber_header.AmberHeader: ClientTarget<_amber_header.AmberHeader>(
      'amber_header',
    ),
    _byline_header.BylineHeader: ClientTarget<_byline_header.BylineHeader>(
      'byline_header',
    ),
    _elemental_header.ElementalHeader:
        ClientTarget<_elemental_header.ElementalHeader>('elemental_header'),
    _elephant_header.ElephantHeader:
        ClientTarget<_elephant_header.ElephantHeader>('elephant_header'),
    _feather_header.FeatherHeader: ClientTarget<_feather_header.FeatherHeader>(
      'feather_header',
    ),
    _attributed_text_embed.AttributedTextDemoEmbed:
        ClientTarget<_attributed_text_embed.AttributedTextDemoEmbed>(
          'attributed_text_embed',
        ),
    _featured_editor_embed.FeaturedEditorEmbed:
        ClientTarget<_featured_editor_embed.FeaturedEditorEmbed>(
          'featured_editor_embed',
        ),
    _home_header.HomeHeader: ClientTarget<_home_header.HomeHeader>(
      'home_header',
    ),
    _selectable_text_embed.SelectableTextDemoEmbed:
        ClientTarget<_selectable_text_embed.SelectableTextDemoEmbed>(
          'selectable_text_embed',
        ),
    _super_text_field_embed.SuperTextFieldDemoEmbed:
        ClientTarget<_super_text_field_embed.SuperTextFieldDemoEmbed>(
          'super_text_field_embed',
        ),
    _spindle_header.SpindleHeader: ClientTarget<_spindle_header.SpindleHeader>(
      'spindle_header',
    ),
    _super_docs_header.SuperDocsHeader:
        ClientTarget<_super_docs_header.SuperDocsHeader>('super_docs_header'),
    _super_messenger_header.SuperMessengerHeader:
        ClientTarget<_super_messenger_header.SuperMessengerHeader>(
          'super_messenger_header',
        ),
  },
);
