#!/bin/sh
set -eu

find . -type f -name '*.md' \
  -not -path './alire/*' \
  -not -path './obj/*' \
  -not -path './lib/*' \
  -not -path './tests/obj/*' \
  -not -path './examples/obj/*' \
  -print |
while IFS= read -r file; do
  links=$(grep -oE '\]\([^)]*\)' "$file" || true)
  [ -n "$links" ] || continue

  printf '%s\n' "$links" |
  sed -e 's/^](//' -e 's/)$//' |
  while IFS= read -r link; do
    case "$link" in
      ''|'#'*|http://*|https://*|mailto:*)
        continue
        ;;
    esac

    target=${link%%#*}
    if [ ! -e "$(dirname "$file")/$target" ]; then
      printf 'broken local link: %s -> %s\n' "$file" "$link" >&2
      exit 1
    fi
  done
done

test -f LICENSE
grep -Eq '^licenses = "MIT"$' alire.toml
grep -Fq 'Copyright (c) 2026 ReoShiozawa' LICENSE

printf 'documentation and license checks passed\n'
