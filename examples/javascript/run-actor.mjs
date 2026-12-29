// Run with Node.js 20+ and APIFY_TOKEN set in the environment.
import { setTimeout as delay } from 'node:timers/promises';

const base = 'https://api.apify.com/v2';
const products = new Map([
    ['fresh', ['latest-job-postings', { country: 'US', date_basis: 'first_seen', window: '24h' }]],
    ['feed', ['jobs-feed', { keyword: 'Python' }]],
    ['remote', ['remote-jobs', { mode: 'fresh', date_basis: 'first_seen', window: '24h' }]],
    ['changes', ['job-changes', {}]],
]);
const [product, cursor] = process.argv.slice(2);
const token = process.env.APIFY_TOKEN;
if (!products.has(product) || !token || (cursor !== undefined
    && (product !== 'changes' || cursor.length < 1 || cursor.length > 1024))) {
    console.error('Set APIFY_TOKEN. Usage: node run-actor.mjs fresh|feed|remote|changes [saved-changes-cursor]');
    process.exit(1);
}

async function request(path, body) {
    const response = await fetch(base + path, {
        method: body === undefined ? 'GET' : 'POST',
        headers: { Authorization: `Bearer ${token}`, Accept: 'application/json', 'Content-Type': 'application/json' },
        body: body === undefined ? undefined : JSON.stringify(body),
        redirect: 'error',
        signal: AbortSignal.timeout(20_000),
    });
    if (!response.ok) throw new Error(`Apify returned HTTP ${response.status}.`);
    return response.json();
}

async function main() {
    const [slug, filters] = products.get(product);
    const input = { ...filters, maxItems: 5, limit: 5 };
    if (cursor !== undefined) input.cursor = cursor;
    let start;
    try {
        start = await request(`/actors/data-intelligence~${slug}-company-career-sites/runs`, input);
    } catch {
        throw new Error('Actor start was not confirmed. Check Apify runs before restarting.');
    }
    const runId = start.data.id;
    for (let attempt = 0; attempt < 12; attempt += 1) {
        const { data: run } = await request(`/actor-runs/${runId}?waitForFinish=10`);
        if (run.status === 'SUCCEEDED') {
            const output = { items: await request(`/actor-runs/${runId}/dataset/items?format=json`) };
            if (product === 'changes') {
                output.checkpoint = await request(`/key-value-stores/${run.defaultKeyValueStoreId}/records/OUTPUT`);
            }
            console.log(JSON.stringify(output, null, 2));
            return;
        }
        if (!['READY', 'RUNNING', 'TIMING-OUT', 'ABORTING'].includes(run.status)) {
            throw new Error(`Run ${runId} finished with ${run.status}.`);
        }
        await delay(2000);
    }
    throw new Error(`Polling limit reached for run ${runId}. Inspect it before restarting.`);
}

main().catch((error) => {
    console.error(error.message);
    process.exitCode = 1;
});
