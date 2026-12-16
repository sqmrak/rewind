#!/usr/bin/env bash
set -euo pipefail
entitlements="$("$1" -e "$2")"
if [[ "$entitlements" == *com.apple.private.security.no-sandbox* ]]; then
    printf 'ipa executable carries the no-sandbox entitlement\n' >&2
    exit 1
fi
