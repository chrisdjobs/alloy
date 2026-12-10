#!/usr/bin/env bash
#
# Tags a release after checking that everything is in place, then pushes the
# tag. Pushing the tag is what starts .github/workflows/release.yml.
#
# Usage: ./tools/release.sh 1.0.1
#        (run from the app/ directory, or anywhere: the script finds the repo)

set -euo pipefail

die() {
  printf 'release: %s\n' "$*" >&2
  exit 1
}

usage() {
  printf 'Usage: %s <version>   (for example: %s 1.0.1)\n' \
    "$(basename "$0")" "$(basename "$0")" >&2
  exit 2
}

[ "$#" -eq 1 ] || usage
case "$1" in
  -h|--help) usage ;;
esac

# Accept both 1.0.1 and v1.0.1; the tag is always created with the v.
version="${1#v}"

if ! [[ "$version" =~ ^[0-9]+\.[0-9]+\.[0-9]+([.-][0-9A-Za-z.-]+)?$ ]]; then
  die "'$version' is not a version like 1.0.1."
fi

script_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
repo_root="$(git -C "$script_dir" rev-parse --show-toplevel)"
app_dir="$repo_root/app"
tag="v$version"

cd "$repo_root"

# 1. The working tree must be clean: the tag must describe exactly what the
#    release job will build.
if [ -n "$(git status --porcelain)" ]; then
  printf 'release: the working tree is not clean:\n' >&2
  git status --short >&2
  die "commit or stash those changes first."
fi

# 2. The version in pubspec.yaml must be the one being released.
pubspec_version="$(sed -n 's/^version:[[:space:]]*//p' "$app_dir/pubspec.yaml" | head -n 1)"
case "$pubspec_version" in
  *+*) ;;
  *) die "app/pubspec.yaml must use 'version: <name>+<build number>', found '$pubspec_version'." ;;
esac
pubspec_name="${pubspec_version%%+*}"
pubspec_code="${pubspec_version##*+}"

if [ "$pubspec_name" != "$version" ]; then
  die "app/pubspec.yaml says '$pubspec_name', not '$version'. Bump it before tagging."
fi

case "$pubspec_code" in
  ''|*[!0-9]*) die "the build number after '+' in app/pubspec.yaml must be an integer, found '$pubspec_code'." ;;
esac

# 3. The version must have its own section in the shared changelog: the release
#    notes are taken from it.
changelog="$repo_root/docs/CHANGELOG.md"
[ -f "$changelog" ] || die "docs/CHANGELOG.md not found."

if ! awk -v version="$version" '
  function trim(s) { gsub(/^[ \t]+|[ \t]+$/, "", s); return s }
  /^## / {
    heading = trim(substr($0, 4))
    sub(/^\[/, "", heading)
    sub(/\].*$/, "", heading)
    sub(/^v/, "", heading)
    if (match(heading, /^[0-9]+\.[0-9]+\.[0-9]+/)) {
      heading = substr(heading, 1, RLENGTH)
    }
    if (heading == version) found = 1
  }
  END { exit(found ? 0 : 1) }
' "$changelog"; then
  die "docs/CHANGELOG.md has no '## $version' section. Write the release notes first."
fi

# 4. The tag must not exist yet, locally or on the remote.
if git rev-parse -q --verify "refs/tags/$tag" >/dev/null; then
  die "tag $tag already exists locally."
fi

remote_status=0
git ls-remote --exit-code --tags origin "refs/tags/$tag" >/dev/null 2>&1 || remote_status=$?
case "$remote_status" in
  0) die "tag $tag already exists on origin." ;;
  2) ;; # No match: the tag is free.
  *) die "could not reach origin to check whether $tag exists." ;;
esac

printf 'Version : %s (build %s)\n' "$version" "$pubspec_code"
printf 'Tag     : %s\n' "$tag"
printf 'Target  : %s\n' "$(git rev-parse --short HEAD)"
printf '\n'
printf 'This creates the tag and pushes it to origin, which starts the release\n'
printf 'workflow and publishes the GitHub Release.\n'
printf 'Continue? [y/N] '

answer=''
read -r answer || true
case "$answer" in
  y|Y|yes|YES) ;;
  *) die "aborted, nothing was tagged." ;;
esac

git tag -a "$tag" -m "Alloy $version"
git push origin "$tag"

printf '\nTag %s pushed. Watch the release at https://github.com/%s/actions\n' \
  "$tag" "$(git config --get remote.origin.url | sed -e 's#.*github.com[:/]##' -e 's#\.git$##')"
