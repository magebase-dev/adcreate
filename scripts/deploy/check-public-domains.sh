#!/usr/bin/env bash
set -euo pipefail

primary_host="${PRIMARY_HOST:-autopublishai.com}"
urls=(
	"${DEPLOY_MAIN_URL:-https://${primary_host}/}"
	"${DEPLOY_MAIN_HEALTH_URL:-https://${primary_host}/api/health}"
	"${DEPLOY_HELP_URL:-https://help.${primary_host}/}"
)

timeout_seconds="${DEPLOY_PUBLIC_DOMAINS_TIMEOUT_SECONDS:-900}"
poll_interval_seconds="${DEPLOY_PUBLIC_DOMAINS_POLL_INTERVAL_SECONDS:-15}"
deadline=$((SECONDS + timeout_seconds))

curl_status() {
	local url="$1"

	curl \
		--silent \
		--location \
		--output /dev/null \
		--write-out '%{http_code}' \
		--max-time 30 \
		"$url" 2>/dev/null || printf '000'
}

wait_for_ready_domains() {
	local all_ready=true

	for url in "${urls[@]}"; do
		status="$(curl_status "$url")"

		if [[ "$status" != "200" ]]; then
			echo "waiting for $url (status $status)" >&2
			all_ready=false
		else
			echo "ready $url"
		fi
	done

	[[ "$all_ready" == true ]]
}

while (( SECONDS < deadline )); do
	if wait_for_ready_domains; then
		echo "Public domains are ready."
		exit 0
	fi

	sleep "$poll_interval_seconds"
done

echo "Timed out waiting for public domains to return HTTP 200" >&2
for url in "${urls[@]}"; do
	echo "$url -> $(curl_status "$url")" >&2
done

exit 1