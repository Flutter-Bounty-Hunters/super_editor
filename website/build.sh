#!/bin/bash
set -euo pipefail

# Ensure Dart/Flutter and Jaspr CLI are available, then build the static Jaspr site.
dart pub global activate jaspr_cli 0.24.0-beta.3
flutter pub get
jaspr build
