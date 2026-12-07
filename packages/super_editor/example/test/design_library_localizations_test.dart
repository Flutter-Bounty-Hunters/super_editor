import "package:cupertino_ui/cupertino_ui.dart";
import "package:flutter_test/flutter_test.dart";
import "package:material_ui/material_ui.dart";
import "package:super_editor_example/l10n/app_localizations.dart";
import "package:super_editor_example/l10n/localizations.dart";

void main() {
  for (final languageCode in ["en", "es"]) {
    testWidgets("loads standalone UI and app localizations for $languageCode",
        (tester) async {
      late BuildContext localizedContext;
      await tester.pumpWidget(MaterialApp(
        locale: Locale(languageCode),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: appLocalizationsDelegates,
        home: Builder(builder: (context) {
          localizedContext = context;
          return const SizedBox();
        }),
      ));
      await tester.pumpAndSettle();

      expect(MaterialLocalizations.of(localizedContext).selectAllButtonLabel,
          languageCode == "es" ? "Seleccionar todo" : "Select all");
      expect(CupertinoLocalizations.of(localizedContext).selectAllButtonLabel,
          languageCode == "es" ? "Seleccionar todo" : "Select All");
      expect(AppLocalizations.of(localizedContext), isNotNull);
      expect(
          Localizations.of<WidgetsLocalizations>(
              localizedContext, WidgetsLocalizations),
          isNotNull);
      expect(tester.takeException(), isNull);
    });
  }
}
