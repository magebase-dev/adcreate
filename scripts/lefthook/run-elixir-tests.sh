#!/usr/bin/env bash
set -euo pipefail

repo_root="$(git rev-parse --show-toplevel)"
cd "$repo_root"

mapfile -t staged_files < <(
	git diff --cached --name-only --diff-filter=ACMR
)

run_elixir_tests=false

for file_path in "${staged_files[@]}"; do
	case "$file_path" in
		*.ex|*.exs|mix.lock)
			run_elixir_tests=true
			break
			;;
	esac
done

if [[ "$run_elixir_tests" == true ]]; then
	bash scripts/coverage-check.sh
fi