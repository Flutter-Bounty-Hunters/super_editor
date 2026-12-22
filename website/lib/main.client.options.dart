// dart format off
// ignore_for_file: type=lint

// GENERATED FILE, DO NOT MODIFY
// Generated with jaspr_builder

import 'package:jaspr/client.dart';
import 'package:flutter_web_plugins/flutter_web_plugins.dart';
import 'package:url_launcher_web/url_launcher_web.dart' as _url_launcher_web;
import 'package:website/amber/amber_header.dart' deferred as _amber_header;
import 'package:website/byline/byline_header.dart' deferred as _byline_header;
import 'package:website/elemental/elemental_header.dart'
    deferred as _elemental_header;
import 'package:website/elephant/elephant_header.dart'
    deferred as _elephant_header;
import 'package:website/feather/feather_header.dart'
    deferred as _feather_header;
import 'package:website/homepage/attributed_text_embed.dart'
    deferred as _attributed_text_embed;
import 'package:website/homepage/featured_editor_embed.dart'
    deferred as _featured_editor_embed;
import 'package:website/homepage/home_header.dart' deferred as _home_header;
import 'package:website/homepage/selectable_text_embed.dart'
    deferred as _selectable_text_embed;
import 'package:website/homepage/super_text_field_embed.dart'
    deferred as _super_text_field_embed;
import 'package:website/spindle/spindle_header.dart'
    deferred as _spindle_header;
import 'package:website/super_docs/super_docs_header.dart'
    deferred as _super_docs_header;
import 'package:website/super_messenger/super_messenger_header.dart'
    deferred as _super_messenger_header;

/// Default [ClientOptions] for use with your Jaspr project.
///
/// Use this to initialize Jaspr **before** calling [runApp].
///
/// Example:
/// ```dart
/// import 'main.client.options.dart';
///
/// void main() {
///   Jaspr.initializeApp(
///     options: defaultClientOptions,
///   );
///
///   runApp(...);
/// }
/// ```
ClientOptions get defaultClientOptions => ClientOptions(
  initialize: () {
    final Registrar registrar = webPluginRegistrar;
    _url_launcher_web.UrlLauncherPlugin.registerWith(registrar);
    registrar.registerMessageHandler();
  },
  clients: _$clients,
);

// A top-level function, so hot reload picks up added or removed clients.
Map<String, ClientLoader> _$clients() => {
  'amber_header': ClientLoader(
    (p) => _amber_header.AmberHeader(),
    loader: _amber_header.loadLibrary,
    libraryId: kDebugMode ? 'package:website/amber/amber_header.dart' : null,
  ),
  'byline_header': ClientLoader(
    (p) => _byline_header.BylineHeader(),
    loader: _byline_header.loadLibrary,
    libraryId: kDebugMode ? 'package:website/byline/byline_header.dart' : null,
  ),
  'elemental_header': ClientLoader(
    (p) => _elemental_header.ElementalHeader(),
    loader: _elemental_header.loadLibrary,
    libraryId: kDebugMode
        ? 'package:website/elemental/elemental_header.dart'
        : null,
  ),
  'elephant_header': ClientLoader(
    (p) => _elephant_header.ElephantHeader(),
    loader: _elephant_header.loadLibrary,
    libraryId: kDebugMode
        ? 'package:website/elephant/elephant_header.dart'
        : null,
  ),
  'feather_header': ClientLoader(
    (p) => _feather_header.FeatherHeader(),
    loader: _feather_header.loadLibrary,
    libraryId: kDebugMode
        ? 'package:website/feather/feather_header.dart'
        : null,
  ),
  'attributed_text_embed': ClientLoader(
    (p) => _attributed_text_embed.AttributedTextDemoEmbed(),
    loader: _attributed_text_embed.loadLibrary,
    libraryId: kDebugMode
        ? 'package:website/homepage/attributed_text_embed.dart'
        : null,
  ),
  'featured_editor_embed': ClientLoader(
    (p) => _featured_editor_embed.FeaturedEditorEmbed(),
    loader: _featured_editor_embed.loadLibrary,
    libraryId: kDebugMode
        ? 'package:website/homepage/featured_editor_embed.dart'
        : null,
  ),
  'home_header': ClientLoader(
    (p) => _home_header.HomeHeader(),
    loader: _home_header.loadLibrary,
    libraryId: kDebugMode ? 'package:website/homepage/home_header.dart' : null,
  ),
  'selectable_text_embed': ClientLoader(
    (p) => _selectable_text_embed.SelectableTextDemoEmbed(),
    loader: _selectable_text_embed.loadLibrary,
    libraryId: kDebugMode
        ? 'package:website/homepage/selectable_text_embed.dart'
        : null,
  ),
  'super_text_field_embed': ClientLoader(
    (p) => _super_text_field_embed.SuperTextFieldDemoEmbed(),
    loader: _super_text_field_embed.loadLibrary,
    libraryId: kDebugMode
        ? 'package:website/homepage/super_text_field_embed.dart'
        : null,
  ),
  'spindle_header': ClientLoader(
    (p) => _spindle_header.SpindleHeader(),
    loader: _spindle_header.loadLibrary,
    libraryId: kDebugMode
        ? 'package:website/spindle/spindle_header.dart'
        : null,
  ),
  'super_docs_header': ClientLoader(
    (p) => _super_docs_header.SuperDocsHeader(),
    loader: _super_docs_header.loadLibrary,
    libraryId: kDebugMode
        ? 'package:website/super_docs/super_docs_header.dart'
        : null,
  ),
  'super_messenger_header': ClientLoader(
    (p) => _super_messenger_header.SuperMessengerHeader(),
    loader: _super_messenger_header.loadLibrary,
    libraryId: kDebugMode
        ? 'package:website/super_messenger/super_messenger_header.dart'
        : null,
  ),
};
