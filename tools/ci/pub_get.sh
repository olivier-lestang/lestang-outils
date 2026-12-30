#!/usr/bin/env bash
# Resolve from the persistent Pub cache first. If the lockfile or a pubspec
# requirement is newer than that cache, retry online: Pub downloads the
# required versions and fills the same cache for the next CI job.
# lot 641: an offline resolution can also SUCCEED by retrograding the
# lockfile to the versions held in the cache; in that case restore the
# committed lockfile and retry online as well.
set -u

assert_lockfile_unchanged() {
  if ! git diff --quiet -- pubspec.lock; then
    echo "error: pub get modified pubspec.lock; commit the intended lockfile update in the same PR." >&2
    git diff -- pubspec.lock >&2 || true
    exit 1
  fi
}

offline_rc=0
flutter pub get --offline || offline_rc=$?

if [ "$offline_rc" -eq 0 ] && git diff --quiet -- pubspec.lock; then
  exit 0
fi

# lot 641: the offline attempt failed or rewrote the lockfile to older
# cached versions. Restore the committed lockfile, then retry online so
# Pub downloads the locked versions and fills the cache for the next job.
git checkout -- pubspec.lock
echo "Retrying online to refresh the Pub cache."
flutter pub get
rc=$?
if [ "$rc" -ne 0 ]; then
  exit "$rc"
fi
assert_lockfile_unchanged
