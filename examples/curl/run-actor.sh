#!/usr/bin/env bash
# Requires curl, jq and APIFY_TOKEN. Optional second argument is the Changes cursor.
set -euo pipefail
: "${APIFY_TOKEN:?Set APIFY_TOKEN in your environment}"
base='https://api.apify.com/v2'
product=${1:-}
case "$product" in
    fresh) slug=latest-job-postings; input='{"country":"US","date_basis":"first_seen","window":"24h"}' ;;
    feed) slug=jobs-feed; input='{"keyword":"Python"}' ;;
    remote) slug=remote-jobs; input='{"mode":"fresh","date_basis":"first_seen","window":"24h"}' ;;
    changes) slug=job-changes; input='{}' ;;
    *) printf 'Usage: %s fresh|feed|remote|changes [saved-changes-cursor]\n' "$0" >&2; exit 2 ;;
esac
input=$(jq -c '. + {maxItems: 5, limit: 5}' <<< "$input")
if (( $# > 1 )); then
    if [[ "$product" != changes || -z "$2" || ${#2} -gt 1024 ]]; then
        printf 'Provide a valid cursor only for changes.\n' >&2
        exit 2
    fi
    input=$(jq -c --arg cursor "$2" '.cursor = $cursor' <<< "$input")
fi
api() {
    printf 'Authorization: Bearer %s\n' "$APIFY_TOKEN" |
        curl --fail --silent --show-error --max-time 20 --header @- "$@"
}
if ! start=$(api --header 'Content-Type: application/json' --data "$input" \
    "$base/actors/data-intelligence~$slug-company-career-sites/runs"); then
    printf 'Actor start was not confirmed. Check Apify runs before restarting.\n' >&2
    exit 1
fi
id=$(jq -er '.data.id' <<< "$start")
for ((attempt=0; attempt<12; attempt++)); do
    run=$(api "$base/actor-runs/$id?waitForFinish=10")
    status=$(jq -er '.data.status' <<< "$run")
    case "$status" in
        SUCCEEDED)
            items=$(api "$base/actor-runs/$id/dataset/items?format=json")
            if [[ "$product" == changes ]]; then
                store=$(jq -er '.data.defaultKeyValueStoreId' <<< "$run")
                checkpoint=$(api "$base/key-value-stores/$store/records/OUTPUT")
                jq -n --argjson items "$items" --argjson checkpoint "$checkpoint" '{items:$items,checkpoint:$checkpoint}'
            else
                jq '{items: .}' <<< "$items"
            fi
            exit 0 ;;
        READY|RUNNING|TIMING-OUT|ABORTING) sleep 2 ;;
        *) printf 'Apify run %s finished with %s.\n' "$id" "$status" >&2; exit 1 ;;
    esac
done
printf 'Polling limit reached for run %s. Inspect it before restarting.\n' "$id" >&2
exit 1
