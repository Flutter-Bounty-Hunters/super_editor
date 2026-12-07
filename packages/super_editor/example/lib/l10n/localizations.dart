import "package:material_ui/material_ui.dart";
import "package:super_editor_example/l10n/app_localizations.dart";

// The SDK-generated AppLocalizations.localizationsDelegates still uses legacy
// Material/Cupertino delegates. Keep the standalone UI delegates here instead.
const appLocalizationsDelegates = <LocalizationsDelegate<dynamic>>[
  AppLocalizations.delegate,
  ...GlobalMaterialLocalizations.delegates,
];
