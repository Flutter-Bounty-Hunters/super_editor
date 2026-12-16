import "package:slack/domain/slack_models.dart";

Future<SlackLinkUnfurl?> fetchSlackLinkUnfurlPlatform(
  String url, {
  bool bypassTestHttpOverrides = false,
}) async {
  // Direct cross-origin HTML fetching is blocked by CORS in browsers without a proxy.
  return null;
}
