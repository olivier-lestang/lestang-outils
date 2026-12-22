#!/usr/bin/env bash
# Resolve from the persistent Pub cache first. If the lockfile or a pubspec
# requirement is newer than that cache, retry online: Pub downloads the
# required versions and fills the same cache for the next CI job.
set -u

if flutter pub get --offline; then
  exit 0
fi

echo "Offline pub get failed; retrying online to refresh the Pub cache."
flutter pub get
