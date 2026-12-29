#!/usr/bin/env bash
# Requires curl and a subscription to the public Latest Job Postings listing.
set -euo pipefail
: "${RAPIDAPI_KEY:?Set RAPIDAPI_KEY in your environment}"
host='latest-job-postings-company-career-sites.p.rapidapi.com'
printf 'X-RapidAPI-Key: %s\nX-RapidAPI-Host: %s\n' "$RAPIDAPI_KEY" "$host" |
    curl --fail --silent --show-error --max-time 20 --header @- --get "https://$host/v1/jobs/fresh" \
        --data-urlencode 'country=US' --data-urlencode 'date_basis=first_seen' \
        --data-urlencode 'window=24h' --data-urlencode 'limit=5'
