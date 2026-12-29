# Data Intelligence Jobs API

Build job boards, hiring signals dashboards and recruitment automation with structured job market data from employer career sites. The four products cover recent postings, active listings, remote jobs and posting history.

| Product | Use it for | Access |
| --- | --- | --- |
| [Latest Job Postings](docs/fresh-jobs.md) | Find newly detected or recently published vacancies | [Apify](https://apify.com/data-intelligence/latest-job-postings-company-career-sites) · [RapidAPI](https://rapidapi.com/data-intelligence-apis-dihub/api/latest-job-postings-company-career-sites) |
| [Jobs Feed](docs/jobs-feed.md) | Search active listings by keyword, title, company and other supported filters | [Apify](https://apify.com/data-intelligence/jobs-feed-company-career-sites) |
| [Remote Jobs](docs/remote-jobs.md) | Find active or recent remote job listings | [Apify](https://apify.com/data-intelligence/remote-jobs-company-career-sites) |
| [Job Changes](docs/job-changes.md) | Track visible posting events and resume from a cursor | [Apify](https://apify.com/data-intelligence/job-changes-company-career-sites) |

## What the data contains

Job records can include stable IDs, employer names, job titles, original posting and application links, location, workplace, employment type and structured salary data where available. Full job descriptions are excluded. Coverage and field visibility vary by source, freshness and applicable data policy.

The public catalog includes supported career sites on Greenhouse, Lever, Personio, Recruitee and Teamtailor. Follow the original link to verify posting status and employer requirements.

## Quick start

1. Create an [Apify API token](https://docs.apify.com/platform/integrations/api) and set `APIFY_TOKEN` in your shell.
2. From this repository, run one of the examples. Each defaults to up to five records.

   ```bash
   python3 examples/python/run_actor.py fresh
   node examples/javascript/run-actor.mjs remote
   bash examples/curl/run-actor.sh changes
   ```

3. Read the output from the run’s Dataset. For incremental Job Changes, save the returned cursor after processing the batch and pass it to the next run.

[Python](examples/python/run_actor.py) · [JavaScript](examples/javascript/run-actor.mjs) · [curl](examples/curl/run-actor.sh) · [Fresh Jobs via RapidAPI](examples/curl/fresh-rapidapi.sh)

## Pricing

The four Apify Actors charge **$1.25 per 1,000 records written to the Dataset**. For Job Changes, each record is an event. At that rate, 100 records cost $0.125 and 1,000 cost $1.25 in Actor item charges. Available data and run budgets can reduce output. Check the selected Actor’s pricing for applicable charges. RapidAPI plans are listed separately on the [Latest Job Postings pricing page](https://rapidapi.com/data-intelligence-apis-dihub/api/latest-job-postings-company-career-sites/pricing).

## Ready-to-run tasks and workflows

- [12 Published Tasks on Apify](docs/apify-tasks.md) with saved presets for all four products.
- [n8n workflows](n8n-workflows/README.md) for Google Sheets, Telegram and PostgreSQL. Import the inactive templates into your own n8n workspace.

## FAQ

### Which jobs API should I use for a job board?

Use Jobs Feed to search or export active listings. Use Fresh Jobs for newly detected or recently published postings. Use Job Changes to process visible creation, update, removal and reopening events incrementally.

### What does first seen mean?

It records when Data Intelligence first detected the posting. The source-supplied publication date is a separate field and may be absent.

### Does the Remote Jobs API show worldwide eligibility?

Remote is a workplace classification. The public response currently withholds hiring geography and time-zone eligibility. Confirm restrictions at the original posting.

### Do hiring signals show how many people were hired?

Job Changes records visible posting activity. A removal or update does not establish a hiring outcome.

### Can I reuse the source data or request removal?

Usage depends on the [Terms of Use](TERMS-OF-USE.md), [data-use conditions](DATA-USE.md) and applicable source rules. Follow the [Data Removal Policy](DATA-REMOVAL-POLICY.md) for a correction, removal or opt-out.

## Support

Contact [dataintelligence.support@gmail.com](mailto:dataintelligence.support@gmail.com). Report vulnerabilities using [SECURITY.md](SECURITY.md).
