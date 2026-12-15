#!/bin/sh
# Xcode Cloud runs this after cloning. It writes the git-ignored
# Config/Signing.xcconfig from the workflow's environment variables, so a fork
# can sign under its own team and bundle identifier without changing
# Config/Base.xcconfig. Set these in the workflow's Environment section:
#
#   OPENSCREENS_TEAM_ID    your Apple Developer team ID, e.g. ABCDE12345
#   OPENSCREENS_BUNDLE_ID  a bundle identifier your team owns (optional)
#
# With neither set, nothing is written and Base.xcconfig's values are used.

set -eu

signing="$CI_PRIMARY_REPOSITORY_PATH/Config/Signing.xcconfig"

if [ -z "${OPENSCREENS_TEAM_ID:-}" ] && [ -z "${OPENSCREENS_BUNDLE_ID:-}" ]; then
    echo "No OPENSCREENS_TEAM_ID or OPENSCREENS_BUNDLE_ID set; using Base.xcconfig."
    exit 0
fi

{
    echo "// Written by ci_scripts/ci_post_clone.sh"
    [ -n "${OPENSCREENS_TEAM_ID:-}" ] && echo "DEVELOPMENT_TEAM = $OPENSCREENS_TEAM_ID"
    [ -n "${OPENSCREENS_BUNDLE_ID:-}" ] && echo "OPENSCREENS_BUNDLE_ID = $OPENSCREENS_BUNDLE_ID"
    true
} > "$signing"

echo "Wrote $signing:"
cat "$signing"
