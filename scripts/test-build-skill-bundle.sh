#!/usr/bin/env bash
# A failed rebuild must not replace the last working install bundle.
set -euo pipefail

cd "$(dirname "$0")/.."
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

mkdir -p "$TMP/scripts" "$TMP/skills/itr-india/"{evals,references} "$TMP/bin"
cp scripts/build-skill-bundle.sh "$TMP/scripts/"
printf '# Synthetic skill\n' > "$TMP/skills/itr-india/SKILL.md"
printf '{}\n' > "$TMP/skills/itr-india/evals/evals.json"
printf '# Synthetic reference\n' > "$TMP/skills/itr-india/references/example.md"

bash "$TMP/scripts/build-skill-bundle.sh"
cp "$TMP/itr-india.skill" "$TMP/expected.skill"

# Force zip to leave a partial archive at the path it was given, then fail.
cat > "$TMP/bin/zip" <<'EOF'
#!/usr/bin/env bash
printf 'partial archive\n' > "$3"
exit 23
EOF
chmod +x "$TMP/bin/zip"
if PATH="$TMP/bin:$PATH" bash "$TMP/scripts/build-skill-bundle.sh"; then
  echo "expected the rebuild to fail" >&2
  exit 1
else
  [ "$?" -eq 23 ]
fi

cmp "$TMP/expected.skill" "$TMP/itr-india.skill"
if compgen -G "$TMP/.itr-india-build.*" >/dev/null; then
  echo "temporary bundle directory was not removed" >&2
  exit 1
fi
