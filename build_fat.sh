#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
exec "${MEOW:-meow}" build app-bundle
