# Job Changes API and hiring signals

Use the [Job Posting Changes Actor](https://apify.com/data-intelligence/job-changes-company-career-sites) to process company posting events, maintain a job board or analyze visible hiring activity. Creation, update, removal and reopening events can be returned. History fields and coverage depend on source policies. Posting events do not confirm hiring outcomes.

## Pagination and output

Supply `cursor` to resume, `limit` for page size up to 50 and `maxItems` for the maximum events per run. With the cursor omitted, a run starts at the earliest accessible history and may include baseline imports. Filter by event type, employer or affected field in your downstream system.

```json
{"maxItems":5,"limit":5}
```

Illustrative Dataset event:

```json
{"id":1024,"job_id":421,"company_id":7,"event":"updated","occurred_at":"2026-12-28T10:00:00Z","source":{"id":12,"provider":"greenhouse"},"version":null,"baseline":null,"changed_fields":["title"],"previous":{"title":"Data Engineer"},"updated":{"title":"Senior Data Engineer"}}
```

The run also writes `OUTPUT` to its default key-value store. It contains `nextCursor`, `savedEvents` and `stopReason`. Keep the cursor with the processed batch. A budget stop can leave the cursor at the previous fully processed page. Replays can include events already seen. Deduplicate by event `id` and use `job_id` to identify the associated listing. Review an invalid cursor before resynchronizing.

Resume with the Python example after loading your saved cursor into a shell variable:

```bash
python3 examples/python/run_actor.py changes "$SAVED_CURSOR"
```

[Apify API guide](apify-api.md) · [Published Tasks](apify-tasks.md) · [PostgreSQL workflow](../n8n-workflows/README.md)
