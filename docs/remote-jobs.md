# Remote Jobs API

Use the [Remote Jobs Actor](https://apify.com/data-intelligence/remote-jobs-company-career-sites) for remote job listings and recent remote job alerts. `mode=active` returns active listings. `mode=fresh` uses a date window and a date basis.

Filter by title, keyword, department, company, listed city, employment and structured salary. Salary bounds require a currency and specific pay period. Fresh mode supports `first_seen` or `published` and a preset window or a custom start and end.

```json
{"mode":"fresh","date_basis":"first_seen","window":"24h","maxItems":5}
```

## Hiring eligibility

The public Dataset currently returns a null `eligibility.scope` and empty eligibility lists. Omit the `country`, `region`, `timezone` and `worldwide` eligibility filters. The `city` filter uses the listing’s location. Follow the original URL to verify where the employer hires.

Illustrative Dataset item:

```json
{"id":423,"title":"Software Engineer","company":{"id":7,"name":"Example Company"},"source":{"id":12,"provider":"greenhouse"},"workplace":"remote","eligibility":{"scope":null,"allowed_countries":[],"excluded_countries":[],"allowed_regions":[],"timezones":[]}}
```

[Apify API guide](apify-api.md) · [Published Tasks](apify-tasks.md)
