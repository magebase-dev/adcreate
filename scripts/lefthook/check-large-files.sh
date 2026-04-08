#!/usr/bin/env bash
set -euo pipefail

MAX_FILE_SIZE_BYTES=5242880

repo_root="$(git rev-parse --show-toplevel)"
cd "$repo_root"

mapfile -t staged_files < <(
	git diff --cached --name-only --diff-filter=ACMR
)

oversized_files=()

for file_path in "${staged_files[@]}"; do
	if [[ ! -e "$file_path" ]]; then
		continue
	fi

	file_size_bytes="$(git show ":$file_path" | wc -c | tr -d '[:space:]')"
	if (( file_size_bytes > MAX_FILE_SIZE_BYTES )); then
		oversized_files+=("$file_path:$file_size_bytes")
	fi
done

if (( ${#oversized_files[@]} == 0 )); then
	exit 0
fi

echo "Pre-commit large file check failed. Files larger than ${MAX_FILE_SIZE_BYTES} bytes are not allowed:"
for oversized_file in "${oversized_files[@]}"; do
	file_path="${oversized_file%%:*}"
	file_size_bytes="${oversized_file##*:}"
	echo "- ${file_path} (${file_size_bytes} bytes)"
done

exit 1