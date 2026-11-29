#!/usr/bin/env bash
# SPDX-License-Identifier: Apache-2.0
#
# Bump the glua version across all build manifests and tag the release.
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "${ROOT_DIR}"

usage() {
    cat <<'EOF'
Usage: scripts/update-version.sh <version> [options]

Bump the glua version in CMakeLists.txt, build.zig.zon and flake.nix,
commit the change, and create a git tag.

Arguments:
  <version>              New semantic version (MAJOR.MINOR.PATCH), e.g. 1.2.3.
                         A leading "v" is accepted and stripped.

Options:
  -t, --tag <name>       Tag name to create (default: v<version>).
  -m, --message <msg>    Commit and tag message (default: "Release <version>").
  -n, --dry-run          Show what would change without writing anything.
      --no-commit        Do not commit the version bump.
      --no-tag           Do not create a git tag.
  -h, --help             Show this help and exit.
EOF
}

die() { printf 'error: %s\n' "$*" >&2; exit 1; }

# Parse arguments.
if [[ $# -eq 0 ]]; then
    usage
    exit 1
fi
[[ "$1" == -h || "$1" == --help ]] && { usage; exit 0; }

VERSION="${1#v}"
shift

TAG=""
MESSAGE=""
DRY_RUN=0
NO_COMMIT=0
NO_TAG=0

while [[ $# -gt 0 ]]; do
    case "$1" in
        -t|--tag)      TAG="${2:?$1 requires a value}"; shift 2 ;;
        -m|--message)  MESSAGE="${2:?$1 requires a value}"; shift 2 ;;
        -n|--dry-run)  DRY_RUN=1; shift ;;
        --no-commit)   NO_COMMIT=1; shift ;;
        --no-tag)      NO_TAG=1; shift ;;
        -h|--help)     usage; exit 0 ;;
        *) die "unknown option: $1" ;;
    esac
done

# Validate the version.
[[ "${VERSION}" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]] ||
    die "invalid version '${VERSION}' (expected MAJOR.MINOR.PATCH)"

TAG="${TAG:-v${VERSION}}"
MESSAGE="${MESSAGE:-Release ${VERSION}}"

# Update a single manifest. Each sed expression rewrites only the version
# field, leaving the surrounding syntax untouched. The needle is grepped
# afterwards to verify the replacement actually happened.
update_file() {
    local file="$1" sed_expr="$2" needle="$3"
    if [[ ${DRY_RUN} -eq 1 ]]; then
        if grep -Fq "${needle}" "${file}"; then
            printf 'no change: %s (already %s)\n' "${file}" "${VERSION}"
        else
            printf 'would update %s to %s\n' "${file}" "${VERSION}"
        fi
        return
    fi
    sed -i -E "${sed_expr}" "${file}"
    grep -Fq "${needle}" "${file}" || die "failed to update ${file}"
    printf 'updated %s -> %s\n' "${file}" "${VERSION}"
}

update_file CMakeLists.txt \
    's/^(project\(glua VERSION )[^ ]+( LANGUAGES C\))/\1'"${VERSION}"'\2/' \
    "project(glua VERSION ${VERSION} LANGUAGES C)"

update_file build.zig.zon \
    's/^( *\.version = ")[^"]+(")/\1'"${VERSION}"'\2/' \
    ".version = \"${VERSION}\""

update_file flake.nix \
    's/^( *version = ")[^"]+(";)/\1'"${VERSION}"'\2/' \
    "version = \"${VERSION}\";"

[[ ${DRY_RUN} -eq 1 ]] && exit 0

# Bail out cleanly when the version is already up to date.
if git diff --quiet -- CMakeLists.txt build.zig.zon flake.nix; then
    printf 'version is already %s; nothing to do\n' "${VERSION}"
    exit 0
fi

if [[ ${NO_COMMIT} -eq 0 ]]; then
    git add CMakeLists.txt build.zig.zon flake.nix
    git commit -m "${MESSAGE}"
    printf 'committed %s\n' "${MESSAGE}"
fi

if [[ ${NO_TAG} -eq 0 ]]; then
    git tag -a "${TAG}" -m "${MESSAGE}"
    printf 'created tag %s\n' "${TAG}"
fi
