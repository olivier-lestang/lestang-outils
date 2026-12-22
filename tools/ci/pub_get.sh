#!/usr/bin/env bash
# Resolve from the persistent Pub cache first. If the lockfile or a pubspec
# requirement is newer than that cache, retry online: Pub downloads the
# required versions and fills the same cache for the next CI job.
set -u

assert_lockfile_unchanged() {
  if ! git diff --quiet -- pubspec.lock; then
    echo "error: pub get modified pubspec.lock; commit the intended lockfile update in the same PR." >&2
    git diff -- pubspec.lock >&2 || true
    exit 1
  fi
}


if flutter pub get --offline; then
  assert_lockfile_unchanged
  exit 0
fi

echo "Offline pub get failed; retrying online to refresh the Pub cache."
flutter pub get
rc=$?
if [ "$rc" -ne 0 ]; then
  exit "$rc"
fi
assert_lockfile_unchanged
