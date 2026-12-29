# Run Data Intelligence Actors with the Apify API

Use an Apify API token in the `Authorization: Bearer <APIFY_TOKEN>` header. Keep it in a credential store or environment variable.

1. Start `POST https://api.apify.com/v2/actors/data-intelligence~<actor-slug>/runs` with the product input JSON. A start can be billable. If the response is ambiguous, inspect runs in Apify before starting another one.
2. Poll `GET https://api.apify.com/v2/actor-runs/<RUN_ID>` until the run reaches a terminal state. Fetch results after `SUCCEEDED`.
3. Read `GET https://api.apify.com/v2/actor-runs/<RUN_ID>/dataset/items?format=json`. The response is a JSON array. Use Dataset pagination for exports larger than a single response.
4. For Job Changes, read the separate record at `GET https://api.apify.com/v2/key-value-stores/<STORE_ID>/records/OUTPUT`. Use the run’s `defaultKeyValueStoreId`. Persist `nextCursor` after successfully processing the Dataset.

The examples bound polling and use small batches. Start with [Python](../examples/python/run_actor.py), [JavaScript](../examples/javascript/run-actor.mjs) or [curl](../examples/curl/run-actor.sh). Apify provides [Schedules](https://docs.apify.com/actors/running/schedules) and [MCP](https://docs.apify.com/mcp) for authenticated automation.

See the [Apify start-run reference](https://docs.apify.com/api/v2/actors-runs-post), [run-status reference](https://docs.apify.com/api/v2/actor-run-get) and [Dataset Items reference](https://docs.apify.com/api/v2/actor-run-dataset-items-get).
