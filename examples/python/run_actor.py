"""Run a public Data Intelligence Actor with Python 3 and no dependencies."""
import argparse
import json
import os
import time
from urllib.error import HTTPError, URLError
from urllib.request import HTTPRedirectHandler, Request, build_opener

BASE = "https://api.apify.com/v2"
PRODUCTS = {
    "fresh": ("latest-job-postings", {"country": "US", "date_basis": "first_seen", "window": "24h"}),
    "feed": ("jobs-feed", {"keyword": "Python"}),
    "remote": ("remote-jobs", {"mode": "fresh", "date_basis": "first_seen", "window": "24h"}),
    "changes": ("job-changes", {}),
}
PENDING = {"READY", "RUNNING", "TIMING-OUT", "ABORTING"}


class RejectRedirects(HTTPRedirectHandler):
    def redirect_request(self, req, fp, code, msg, headers, newurl):
        return None


OPENER = build_opener(RejectRedirects())


def request(token, path, body=None):
    headers = {"Authorization": f"Bearer {token}", "Accept": "application/json"}
    data = None
    if body is not None:
        headers["Content-Type"] = "application/json"
        data = json.dumps(body).encode()
    with OPENER.open(Request(BASE + path, data=data, headers=headers), timeout=20) as response:
        return json.load(response)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("product", choices=PRODUCTS)
    parser.add_argument("--cursor", help="Saved cursor for the changes product")
    args = parser.parse_args()
    if args.cursor is not None and (args.product != "changes" or not 1 <= len(args.cursor) <= 1024):
        parser.error("--cursor requires 1–1024 characters and the changes product")
    token = os.environ.get("APIFY_TOKEN")
    if not token:
        parser.error("Set APIFY_TOKEN in your environment.")
    slug, filters = PRODUCTS[args.product]
    payload = {**filters, "maxItems": 5, "limit": 5}
    if args.cursor is not None:
        payload["cursor"] = args.cursor
    try:
        started = request(token, f"/actors/data-intelligence~{slug}-company-career-sites/runs", payload)
    except (HTTPError, URLError, TimeoutError, ValueError) as exc:
        raise SystemExit("Actor start was not confirmed. Check Apify runs before restarting.") from exc
    run_id = started["data"]["id"]
    try:
        for _ in range(12):
            run = request(token, f"/actor-runs/{run_id}?waitForFinish=10")["data"]
            if run["status"] == "SUCCEEDED":
                break
            if run["status"] not in PENDING:
                raise SystemExit(f"Run {run_id} finished with {run['status']}.")
            time.sleep(2)
        else:
            raise SystemExit(f"Polling limit reached for run {run_id}.")
        rows = request(token, f"/actor-runs/{run_id}/dataset/items?format=json")
        output = {"items": rows}
        if args.product == "changes":
            store = run["defaultKeyValueStoreId"]
            output["checkpoint"] = request(token, f"/key-value-stores/{store}/records/OUTPUT")
        print(json.dumps(output, indent=2, ensure_ascii=False))
    except (HTTPError, URLError, TimeoutError, ValueError) as exc:
        raise SystemExit(f"Could not read results for run {run_id}. Inspect it before restarting.") from exc


if __name__ == "__main__":
    main()
