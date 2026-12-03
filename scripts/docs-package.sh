#!/bin/bash
# Builds the Flutter wrapper docs pages for upload. For each page, build/docs/<folder>/ holds a copy with
# "Version <version> · Updated <date>" under the subtitle, plus docs-manifest.json, which the docs
# site (idmission-docs) uses to see that the page changed. Upload each build/docs/<folder>/ as
# identity/<folder>/. See scripts/docs_manifest/README.md.
#
#   scripts/docs-package.sh
set -Eeuo pipefail
cd "$(git rev-parse --show-toplevel)"

fail() { echo "error: $*" >&2; exit 1; }

# The wrapper version, from flutter_plugin_identity_sdk/pubspec.yaml.
version=$(sed -n -E 's/^version:[[:space:]]*([^[:space:]]+).*/\1/p' flutter_plugin_identity_sdk/pubspec.yaml)
[ -n "$version" ] || fail "Can't read the version from flutter_plugin_identity_sdk/pubspec.yaml."

for folder in Android-Flutter-Wrapper-2 iOS-Flutter-Wrapper-2; do
  page="$folder.html"
  [ -f "$page" ] || fail "No $page."
  # The date the page last changed, so rebuilding an unchanged page gives the same contentHash.
  # Uncommitted edits count as changed today.
  if [ -n "$(git status --porcelain -- "$page")" ]; then
    updated=$(date -u +%F)
  else
    updated=$(git log -1 --format=%cs -- "$page")
  fi
  [ -n "$updated" ] || fail "Can't read the last change date of $page from git."
  python3 -I scripts/docs_manifest/package_wrapper_docs.py "$page" "build/docs/$folder" \
    --folder "$folder" --platform flutter --sdk-version "$version" --updated "$updated"
done
