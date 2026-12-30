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

retry_online() {
  # Start from the committed lockfile: an offline resolution may have
  # rewritten it (lot 641), and an online pub get keeps the versions
  # already locked instead of downloading the committed ones.
  git checkout -- pubspec.lock
  echo "Retrying online to refresh the Pub cache."
  flutter pub get
  rc=$?
  if [ "$rc" -ne 0 ]; then
    exit "$rc"
  fi
  assert_lockfile_unchanged
}

if flutter pub get --offline; then
  if git diff --quiet -- pubspec.lock; then
    exit 0
  fi
  # lot 641: the offline cache holds older versions than the committed
  # lockfile, so offline resolution succeeds by retrograding it. Retry
  # online from the committed lockfile to download the locked versions.
  echo "Offline pub get rewrote pubspec.lock; retrying online from the committed lockfile."
  retry_online
  exit 0
fi

echo "Offline pub get failed; retrying online to refresh the Pub cache."
retry_online
