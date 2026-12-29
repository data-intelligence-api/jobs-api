# Fresh Jobs API

Use Fresh Jobs for job alerts, time-window exports and finding recently detected or published vacancies from company career sites.

- [Latest Job Postings Actor](https://apify.com/data-intelligence/latest-job-postings-company-career-sites) for Dataset exports.
- [Latest Job Postings on RapidAPI](https://rapidapi.com/data-intelligence-apis-dihub/api/latest-job-postings-company-career-sites) for direct REST access to `GET /v1/jobs/fresh`.

## Filters and dates

The default date basis is `first_seen` and the default window is 24 hours. `published` uses the source’s publication date when available. Use `window` with `24h`, `7d` or `30d`, or provide both `start` and `end` with offsets. Baseline imports and outdated sources are excluded by default.

Filter by `company_id`, `country`, `city`, `title`, `workplace`, `employment` and structured salary fields. Salary bounds require `salary_currency` and a specific `salary_period`. Use `any` as a neutral workplace, employment or salary-period selector.

## Example Actor input

```json
{"country":"US","date_basis":"first_seen","window":"24h","maxItems":5}
```

Apify handles cursor pagination internally. `maxItems` limits total records and `limit` sets the page size up to 50. RapidAPI uses `limit` up to 50 and returns `next_cursor`, which you pass back with the same filters to continue.

Illustrative Dataset item:

```json
{"id":421,"title":"Data Engineer","company":{"id":7,"name":"Example Company"},"source":{"id":12,"provider":"greenhouse"},"first_seen_at":"2026-12-28T10:00:00Z","published_at":null,"job_url":"https://example.org/jobs/421"}
```

[Apify API guide](apify-api.md) · [RapidAPI curl example](../examples/curl/fresh-rapidapi.sh) · [Published Tasks](apify-tasks.md)
