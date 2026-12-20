#!/usr/bin/env bash
# Fails if app code outside DesignSystem/ sets colors, fonts or spacing by hand (SPEC-design-system §4).
# Screens must use Color.token(_:), .alebrijeFont(_:) and Metrics instead. Usage: scripts/design-check.sh [dir]
set -euo pipefail
root=${1:-MiAlebrije}

# Each rule: a grep -E pattern, then what to use instead.
rules=(
  '#[0-9A-Fa-f]{6}([0-9A-Fa-f]{2})?\b'   'a hex color: use Color.token(_:)'
  '(UI)?Color\((red|hue|white):'          'a color from numbers: use Color.token(_:)'
  '(UI)?Color\((named: )?"'               'a color by name: use Color.token(_:)'
  'Color\(ColorToken\.'                   'Color(ColorToken…): use Color.token(_:)'
  '\.system\(size:'                       'a font size: use .alebrijeFont(_:)'
  '(Font\.custom|\.custom)\('             'a custom font: use .alebrijeFont(_:)'
  '\.padding\([^)]*[0-9]'                 'a numeric padding: use Metrics'
)

failed=0
for ((i = 0; i < ${#rules[@]}; i += 2)); do
  if matches=$(grep -rnE --include='*.swift' --exclude-dir=DesignSystem "${rules[i]}" "$root"); then
    while IFS= read -r line; do
      echo "design-check: ${line%%:*}:$(cut -d: -f2 <<<"$line"): ${rules[i + 1]}"
    done <<<"$matches"
    failed=1
  fi
done

if ((failed)); then
  echo "design-check: failed. Styling belongs in MiAlebrije/DesignSystem/ (docs/modules/design-system.md)." >&2
  exit 1
fi
echo "design-check: OK"
