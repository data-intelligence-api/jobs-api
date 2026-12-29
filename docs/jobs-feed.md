# Jobs Feed API

Use the [Jobs API Actor](https://apify.com/data-intelligence/jobs-feed-company-career-sites) to search or export active job listings for a job board, recruitment workflow or labor market analysis.

## Filters

Select listings by `keyword`, `title`, `department`, `company_id`, `country`, `city`, `workplace`, `employment` or salary. Keyword matching uses eligible fields under the source policy. Salary bounds require a currency and a specific pay period. The default excludes outdated sources, and `include_outdated` controls that filter. Active status reflects the latest available catalog state.

```json
{"keyword":"Python","country":"US","maxItems":5}
```

Illustrative Dataset item:

```json
{"id":422,"title":"Backend Engineer","company":{"id":7,"name":"Example Company"},"source":{"id":12,"provider":"greenhouse"},"workplace":"hybrid","locations":[{"raw":"Berlin, Germany","country":"DE","region":null,"city":"Berlin"}]}
```

Actor pages have a maximum size of 50. A run can request up to 10,000 items, subject to source availability and budget. Upsert repeated job records by `id`. Use [Fresh Jobs](fresh-jobs.md) for date-window discovery and [Job Changes](job-changes.md) for incremental posting events.

[Apify API guide](apify-api.md) · [Published Tasks](apify-tasks.md)
