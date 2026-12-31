#!/usr/bin/env bash
# Check repository-relative links without network access or executing linked files.
set -euo pipefail
cd "$(dirname "$0")/.."

for entry in CLAUDE.md GEMINI.md; do
    grep -Fxq '@./AGENTS.md' "$entry" || { echo "$entry must import AGENTS.md" >&2; exit 1; }
done
for entry in .github/copilot-instructions.md CONTRIBUTING.md; do
    grep -Fq '[AGENTS.md](' "$entry" || { echo "$entry must link to AGENTS.md" >&2; exit 1; }
done

for entry in AGENTS.md .github/copilot-instructions.md CONTRIBUTING.md Docs/Interaction.md; do
    test -s "$entry" || { echo "Missing or empty $entry" >&2; exit 1; }
    while IFS= read -r link; do
        path=${link:2:${#link}-3}
        case "$path" in https://*|http://*|'#'*) continue ;; esac
        if [[ ! -e "$(dirname "$entry")/${path%%#*}" ]]; then
            echo "$entry has a broken local link to $path" >&2
            exit 1
        fi
    done < <(grep -Eo '\]\([^)]+\)' "$entry" || true)
done
echo "Agent imports and local guidance links passed."
