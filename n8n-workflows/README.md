# Data Intelligence workflow templates for n8n

Use public Data Intelligence Actors on Apify to turn company career-site data into a Google Sheets job feed, Telegram alerts, or PostgreSQL hiring-event history. The templates use standard n8n nodes and are exported inactive. The workflows read the maintained catalog through the public Apify API.

| Workflow | Import file | Outcome |
| --- | --- | --- |
| Daily Job Postings to Google Sheets with Apify | [Workflow JSON](daily-job-postings-to-google-sheets.json) | Daily job-posting upserts keyed by job ID |
| Automated Remote Job Alerts to Telegram with Apify | [Workflow JSON](automated-remote-job-alerts-to-telegram.json) | One compact alert per newly delivered job |
| Track Job Posting Changes and Hiring Signals in PostgreSQL with Apify | [Workflow JSON](track-job-posting-changes-in-postgresql.json) | Event history with a transactional resume cursor |

## Common setup

1. Import one JSON file into an n8n workspace with the standard nodes enabled. The Telegram template also needs n8n Data Tables. The templates were validated on n8n 3.7.6.
2. Create an Apify API token under your own account. In n8n, create an **HTTP Header Auth** credential with Name `Authorization` and Value `Bearer <your Apify token>`, then select it on every Apify HTTP Request node in that workflow.
3. Configure the destination and its credentials as described below. Run manually first. The daily trigger defaults to 08:00 UTC. Set the workflow time zone and schedule before activating it.
4. Schedule one execution at a time for each destination. Avoid starting a second manual run while a scheduled run is writing to the same worksheet or Telegram table. Duplicate suppression assumes a single writer for those two destinations.

Each workflow sends one paid Actor start request and polls the resulting run up to 12 times with a two-second pause between checks. Status and storage GETs can retry once. Results are read only after `SUCCEEDED`. If the start response is ambiguous, look for the run in Apify before starting another execution. Check the n8n execution and the corresponding Apify run for terminal errors. A stop in n8n does not cancel an Actor that is already running.

## Daily job postings to Google Sheets

Use the [Latest Job Postings API Actor](https://apify.com/data-intelligence/latest-job-postings-company-career-sites) for a daily spreadsheet of newly detected vacancies.

1. Create a worksheet called `Jobs`. Paste the following tab-separated column names into row 1.

   ```text
   job_id	title	company	department	locations	workplace	employment	published_at	first_seen_at	ats	job_url	apply_url
   ```

2. Connect a Google Sheets credential to **Upsert Google Sheets by Job ID**, then select the spreadsheet and worksheet. Use a clean tab, or remove any pre-existing duplicate `job_id` rows before the first run.
3. Edit country, optional title, window and `maxItems` in **Prepare Apify API Input**. Supported preset windows are `24h`, `7d` and `30d`. The template uses `first_seen`, the date Data Intelligence first detected the posting. The source-supplied publication date is stored separately when available.

Initial Actor input:

```json
{"country":"US","date_basis":"first_seen","window":"24h","maxItems":100,"limit":50}
```

Illustrative worksheet row, shown as JSON:

```json
{"job_id":"421","title":"Data Engineer","company":"Example Company","locations":"Boston, MA","published_at":"","first_seen_at":"2026-12-28T10:00:00Z","job_url":"https://example.org/jobs/421"}
```

The Actor output links to a Dataset. The workflow maps its structured job fields to the headers above. It removes repeated IDs in the export and upserts by `job_id`. Sheets uses RAW input and formula-like strings are additionally escaped for copied or exported cells. An empty run returns a normal summary. Read **Log Truncated Rows and Report** in the completed execution. A result count at the requested maximum means more matching jobs may exist. Refreshes can overlap between date windows and will update the same row.

## Remote jobs alerts to Telegram

Use the [Remote Jobs API Actor](https://apify.com/data-intelligence/remote-jobs-company-career-sites) to alert a channel or chat about recently detected remote jobs.

1. Create a Telegram bot and grant it permission to send messages to your destination. Select the Telegram credential on **Send Telegram message** and enter the destination chat ID in **Build Apify input**. Test with a private destination first.
2. Create a Data Table named `Delivered remote jobs` in the workflow’s n8n project. Add a string column named `job_id`. Select the same table in **Look up delivered job ID** and **Remember job ID after delivery**. Use a separate table for each chat or audience.
3. Optionally configure title or keyword. To filter compensation, use fields such as `salaryCurrency = 'USD'`, `salaryPeriod = 'year'` and `salaryMin = '50000'` in the config node. Salary amounts must be decimal strings. Bounds require a currency and specific period. The template omits remote hiring eligibility filters. Displayed location is the listing location. Check the original posting for applicable hiring restrictions.

Initial Actor input:

```json
{"mode":"fresh","date_basis":"first_seen","window":"24h","maxItems":20,"limit":20}
```

Illustrative message:

```text
Data Engineer
Example Company
Listed location: Boston, MA
Salary: 95000–120000 USD / year
https://example.org/jobs/421
```

The workflow sends one message with escaped listing text per unsent job, omits unavailable fields and limits long text. Empty results send no message. A confirmed Telegram send precedes the Data Table write. An interruption between those operations may deliver the same message twice. Telegram send is not retried by the workflow. Review the chat before replaying an ambiguous execution. Data Table capacity depends on your n8n plan and instance settings.

## Job posting changes and hiring signals in PostgreSQL

Use the [Job Posting Changes API Actor](https://apify.com/data-intelligence/job-changes-company-career-sites) for append-only history and the [Jobs API Actor](https://apify.com/data-intelligence/jobs-feed-company-career-sites) for an optional reference export.

1. Apply [job-posting-changes.sql](job-posting-changes.sql) to a PostgreSQL database you control. The schema is `data_intelligence_n8n`. Connect a PostgreSQL credential to the three database nodes. The workflow account requires schema usage, read access to the checkpoint, insert/update rights on the destination tables as used by the SQL, and permission to execute `apply_change_batch`. Use a dedicated database role.
2. Run **Choose Changes or Feed reference** with `operation = 'changes'` for incremental exports. The first run without a saved cursor starts at the earliest accessible history and can include baseline imports. Subsequent runs read the saved cursor and send it to the Actor.
3. For a separate reference sample, leave the workflow inactive, set `operation = 'reference'`, and run manually once. This requests up to 50 active jobs and writes only `feed_reference`. Switch back to `changes` before enabling the schedule. The reference sample is bounded. It does not establish a complete mirror or synthesize an initial Changes checkpoint.

Initial Changes Actor input:

```json
{"maxItems":200,"limit":50}
```

Illustrative Dataset event and separate `OUTPUT` record:

```json
{"id":1024,"job_id":421,"company_id":7,"version":null,"event":"updated","occurred_at":"2026-12-28T10:00:00Z","source":{"id":12,"provider":"greenhouse"},"baseline":null,"changed_fields":["title"],"previous":{"title":"Data Engineer"},"updated":{"title":"Senior Data Engineer"}}
```

```json
{"nextCursor":"<opaque cursor from the completed Actor run>","savedEvents":1,"stopReason":"complete"}
```

Always read the actual `OUTPUT.nextCursor`. The workflow checks `savedEvents` against the entire downloaded batch and rejects a budget-stopped run. The SQL function writes the events and cursor in one statement. A bad record or stale checkpoint revision rolls back the batch. Previously applied event IDs are ignored on replay. An empty batch with a valid cursor can advance the checkpoint. The reference table remains separate from history, so historical events do not overwrite the reference sample.

If the Actor rejects the stored cursor, the workflow stops. Review the last successful run and any change in access scope or restore before deciding how to resynchronize. For an intentional resynchronization, stop scheduling, preserve the prior checkpoint and follow the Actor’s recovery guidance. Use event IDs to deduplicate historical replays. `baseline` is available only where the source policy allows it. Posting activity can inform hiring analysis. It does not establish that a hire occurred.

## Cost examples

At **$1.25 per 1,000 Dataset records or events**, 100 Fresh jobs cost $0.125, 20 Remote jobs cost $0.025, 200 Changes events cost $0.25 and 50 reference jobs cost $0.0625 in item charges. Actual item charges depend on rows written to each Apify Dataset. A job returned and billed by Apify may still be skipped downstream because it was previously delivered. Check the Actor Pricing tab for current rates and your Apify spending limits. n8n and external service costs are separate.

## Data Removal Policy and retention

Keep original links and source attribution when displaying listings. Follow the [Data Removal Policy](https://apify.com/data-intelligence/latest-job-postings-company-career-sites#data-removal-policy) and contact [dataintelligence.support@gmail.com](mailto:dataintelligence.support@gmail.com?subject=Data%20Removal%20Request) with the subject **Data Removal Request**.

On a confirmed notice, remove matching worksheet rows, Telegram messages you control and affected PostgreSQL reference rows or historical events as the notice requires. Review n8n execution logs, Dataset exports, shared copies and backups. Keep the minimum internal identifiers needed to prevent reimport or redelivery where permitted. Retain an alert delivery ID for suppression only when appropriate under the request. Reapply confirmed removals when restoring a backup. A catalog removal event is distinct from a rights-holder removal notice.

## FAQ

### Can I use the latest job postings API for automated daily alerts?

Yes. Use the Fresh template with an n8n daily schedule and a rolling window. `first_seen` records when Data Intelligence first detected a job. Use the original source to verify publication and current availability.

### Does the remote jobs feed show which countries an employer hires from?

Hiring eligibility is withheld under the current policy. The remote job alerts present listings classified as remote and link to the employer for hiring requirements.

### How does the hiring signals workflow avoid missing events after a write error?

PostgreSQL commits the Changes event batch and resume cursor together. The next execution reads the last committed cursor. Review rejected cursors before resynchronizing.

### Can I use the Jobs API reference sample as a full job board sync?

The template requests up to 50 reference jobs. Use this sample for context. Keep it separate from the incremental job posting changes feed and decide how to initialize any broader catalog separately.

## References

- [n8n template submission guidelines](https://n8n.notion.site/Template-submission-guidelines-9959894476734da3b402c90b124b1f77)
- [Apify start-run API](https://docs.apify.com/api/v2/actors-runs-post)
- [Apify run status API](https://docs.apify.com/api/v2/actor-run-get)
