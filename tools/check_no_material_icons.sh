#!/usr/bin/env bash
# Fails when app code names a Material icon instead of HermesIcons.
#
#   tools/check_no_material_icons.sh [ROOT]     (default ROOT: lib)
#
# Flags `Icons.<name>` in Dart files under ROOT. Every icon comes from
# lib/core/theme/hermes_icons.dart (Phosphor, plus the listed Material
# exceptions), so that file is the only one allowed to name `Icons.`.
# A new icon gets a semantic name there first (openspec phosphor-icons).
set -euo pipefail

root="${1:-lib}"
pattern='(^|[^A-Za-z0-9_])Icons\.[a-zA-Z_]'

offenders=$(grep -rnE --include='*.dart' "$pattern" "$root" \
  | grep -vE '(^|/)core/theme/hermes_icons\.dart:' || true)

if [[ -n "$offenders" ]]; then
  echo "Material icons used directly; add or use a HermesIcons name:" >&2
  printf '%s\n' "$offenders" >&2
  exit 1
fi
echo "No direct Material icons under $root."
