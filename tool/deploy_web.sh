#!/usr/bin/env bash
# Build the Flutter web app locally and deploy the output to Vercel.
# Vercel's build image has no Flutter SDK, so the project deploys prebuilt files.
#   tool/deploy_web.sh          preview deploy
#   tool/deploy_web.sh --prod   production deploy (betterimposter.vercel.app)
set -euo pipefail
cd "$(dirname "$0")/.."

# A stale VERCEL_TOKEN in the environment overrides the CLI login.
unset VERCEL_TOKEN

# Clean first: a cached web_plugin_registrant.dart can survive plugin changes
# and ship a release build with missing plugins (seen with shared_preferences).
flutter clean
flutter pub get
flutter analyze
flutter test
flutter build web --release

if [[ ! -f .vercel/project.json ]]; then
  vercel link --yes --project betterimposter
fi

vercel deploy "$@"
