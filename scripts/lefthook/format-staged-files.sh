#!/usr/bin/env bash
set -euo pipefail

repo_root="$(git rev-parse --show-toplevel)"
cd "$repo_root"

required_env_vars=(
	CLOUDFLARE_ACCOUNT_ID
	CLOUDFLARE_R2_BUCKET
	R2_ACCESS_KEY_ID
	R2_SECRET_ACCESS_KEY
)

for var_name in "${required_env_vars[@]}"; do
	if [[ -z "${!var_name:-}" ]]; then
		if [[ -f "$repo_root/.env" ]]; then
			value="$(grep -E "^${var_name}=" "$repo_root/.env" | head -n 1 | cut -d= -f2-)"
			if [[ -n "$value" ]]; then
				export "$var_name=$value"
			fi
		fi
	fi

	if [[ -z "${!var_name:-}" ]]; then
		printf '%s is missing. Copy .env.example to .env and set it before running format_staged_files.\n' "$var_name" >&2
		exit 1
	fi
done

mapfile -t staged_files < <(
	git diff --cached --name-only --diff-filter=ACMR
)

elixir_files=()
asset_frontend_files=()
root_frontend_files=()

for file_path in "${staged_files[@]}"; do
	case "$file_path" in
		*.ex|*.exs)
			elixir_files+=("$file_path")
			;;
		assets/*)
			case "$file_path" in
				*.js|*.jsx|*.ts|*.tsx|*.mjs|*.cjs|*.mts|*.cts|*.svelte)
					asset_frontend_files+=("$file_path")
					;;
			esac
			;;
		*.js|*.jsx|*.ts|*.tsx|*.mjs|*.cjs|*.mts|*.cts|*.svelte)
			root_frontend_files+=("$file_path")
			;;
	esac
done

if ((${#elixir_files[@]} > 0)); then
	mix format "${elixir_files[@]}"
	git add -- "${elixir_files[@]}"
fi

if ((${#asset_frontend_files[@]} > 0)); then
	(
		cd assets
		./node_modules/.bin/prettier --write "${asset_frontend_files[@]#assets/}"
	)
	git add -- "${asset_frontend_files[@]}"
fi

if ((${#root_frontend_files[@]} > 0)); then
	root_frontend_files_abs=()
	for file_path in "${root_frontend_files[@]}"; do
		root_frontend_files_abs+=("$repo_root/$file_path")
	done
	(
		cd assets
		./node_modules/.bin/prettier --write "${root_frontend_files_abs[@]}"
	)
	git add -- "${root_frontend_files[@]}"
fi