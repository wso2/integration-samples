// Copyright (c) 2026, Choreo Labs LLC. (https://choreolabs.com).
//
// Choreo Labs licenses this file to you under the Apache License,
// Version 2.0 (the "License"); you may not use this file except
// in compliance with the License.
// You may obtain a copy of the License at
//
//   http://www.apache.org/licenses/LICENSE-2.0
//
// Unless required by applicable law or agreed to in writing,
// software distributed under the License is distributed on an
// "AS IS" BASIS, WITHOUT WARRANTIES OR CONDITIONS OF ANY
// KIND, either express or implied.  See the License for the
// specific language governing permissions and limitations
// under the License.

// The procurement systems for the demo, simulated: the tender register, the sealed bid box, the tax and debarment
// registers, award notices and contracts. The integration's activities call these. Two pages watch them: / (the
// agency's tender board, where the accounting officer signs in with Thunder and approves the award) and /suppliers
// (three suppliers, each chatting with its own bid assistant).
import http from 'node:http';
import https from 'node:https';
import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const PORT = Number(process.env.PORT || 8090);
const INTEGRATION_URL = process.env.INTEGRATION_URL || 'http://integration:9090';
const MANAGEMENT_URL = process.env.MANAGEMENT_URL || 'http://integration:8234';
const THUNDER_URL = process.env.THUNDER_URL || 'https://thunder:8090';
const ICP_URL = process.env.ICP_PUBLIC_URL || 'https://localhost:9446';
// 14 days each in a real tender; seconds here, so the demo runs in minutes.
const BID_WINDOW_SECONDS = Number(process.env.BID_WINDOW_SECONDS || 120);
const STANDSTILL_SECONDS = Number(process.env.STANDSTILL_SECONDS || 20);
const PUBLIC = path.join(path.dirname(fileURLToPath(import.meta.url)), 'public');

const REQUIRED = ['Tax compliance certificate', 'Business registration', 'Bid security'];
const TERMS = [
    'Supply, delivery and installation of 200 hospital beds at 12 county hospitals.',
    'Partial delivery is allowed in two lots: 100 beds within 6 weeks, the other 100 within 10 weeks.',
    'Prices include delivery, installation and a warranty of at least 3 years.',
    'Bids stay sealed until the closing time. Late bids are refused.',
    'The lowest-priced responsive bid wins. A bidder must be tax compliant and not debarred.',
];
// The suppliers registered on the portal, each with a draft bid. Unity's draft lacks its tax certificate.
const SUPPLIERS = {
    'SUP-201': { name: 'Lakeside Medical', price: 1840000, deliveryWeeks: 6, documents: [...REQUIRED] },
    'SUP-202': { name: 'Northstar Equipment', price: 1520000, deliveryWeeks: 8, documents: [...REQUIRED] },
    'SUP-203': { name: 'Unity Health Supplies', price: 1910000, deliveryWeeks: 5,
        documents: ['Business registration', 'Bid security'] },
};
// The public debarment list.
const DEBARRED = { 'SUP-202': 'Debarred until March 2027 for failing to deliver on an earlier public contract.' };

let seq = 41;
let state = fresh();
// The sealed box: what the suppliers bid. Never sent to a page until the bids are opened.
let box = {};
const clients = new Set();

function fresh() {
    return {
        tender: null,
        suppliers: Object.fromEntries(Object.entries(SUPPLIERS).map(([id, s]) => [id, {
            name: s.name, draft: { price: s.price, deliveryWeeks: s.deliveryWeeks, documents: [...s.documents] },
            bid: null, notices: [] }])),
        sealed: 0,
        opened: null,
        chats: {},
        waiting: {},
        assistants: [],
        requiredDocuments: REQUIRED,
        icpUrl: ICP_URL,
    };
}

function publish() {
    const data = `data: ${JSON.stringify(state)}\n\n`;
    for (const res of clients) {
        res.write(data);
    }
}

function step(system, label, detail) {
    const t = state.tender;
    if (t) {
        t.steps.push({ at: new Date().toISOString(), system, label, detail });
    }
    console.log(`[${t?.tenderId ?? '-'}] ${system} ${label}${detail ? `: ${detail}` : ''}`);
    publish();
}

const fail = (status, message) => Object.assign(new Error(message), { status });
const seconds = (d) => ((((d?.days ?? 0) * 24 + (d?.hours ?? 0)) * 60 + (d?.minutes ?? 0)) * 60) + (d?.seconds ?? 0);
const money = (n) => `$${Number(n).toLocaleString('en-US')}`;

function tenderOf(body) {
    if (!state.tender || state.tender.tenderId !== body.tenderId) {
        throw fail(404, `no tender ${body.tenderId}`);
    }
    return state.tender;
}

function supplierOf(body) {
    const s = state.suppliers[body.supplierId];
    if (!s) {
        throw fail(404, `no supplier ${body.supplierId}`);
    }
    return s;
}

const missing = (s) => REQUIRED.filter((d) => !s.draft.documents.includes(d));

// The systems the integration's activities call.
const systems = {
    'POST /tenders/publish': (body) => {
        const closesAt = new Date(Date.now() + seconds(body.bidWindow) * 1000).toISOString();
        state.tender = { tenderId: body.tenderId, agency: body.agency, title: body.title, quantity: body.quantity,
            requiredDocuments: body.requiredDocuments, standstillSeconds: seconds(body.standstill),
            publishedAt: new Date().toISOString(), closesAt, standstillEndsAt: null, stage: 'open', award: null,
            contractId: null, steps: [] };
        step('Portal', 'Tender published', `${body.tenderId}: ${body.title}. Bids close in 14 days.`);
        return { published: true };
    },
    'POST /tenders/documents': (body) => {
        const t = tenderOf(body);
        return { tenderId: t.tenderId, title: t.title, quantity: t.quantity, requiredDocuments: t.requiredDocuments,
            closesAt: t.closesAt, terms: TERMS };
    },
    'POST /registry/supplier': (body) => ({ supplierId: body.supplierId, name: supplierOf(body).name, tenderId: body.tenderId }),
    'POST /bids/draft': (body) => {
        const s = supplierOf(body);
        tenderOf(body);
        return { supplierId: body.supplierId, tenderId: body.tenderId, price: s.draft.price,
            deliveryWeeks: s.draft.deliveryWeeks, documents: s.draft.documents, missingDocuments: missing(s) };
    },
    'POST /bids/submit': (body) => {
        const t = tenderOf(body);
        const s = supplierOf(body);
        if (t.stage !== 'open' || Date.now() > Date.parse(t.closesAt)) {
            throw fail(409, `The tender closed at ${t.closesAt}. Late bids are refused.`);
        }
        if (missing(s).length) {
            throw fail(400, `The bid lacks: ${missing(s).join(', ')}.`);
        }
        const bidId = s.bid?.bidId ?? `BID-${t.tenderId.split('-').pop()}-${Object.keys(box).length + 1}`;
        box[body.supplierId] = { bidId, supplierId: body.supplierId, supplierName: s.name, price: s.draft.price,
            deliveryWeeks: s.draft.deliveryWeeks, documents: [...s.draft.documents] };
        s.bid = { bidId, at: new Date().toISOString() };
        state.sealed = Object.keys(box).length;
        step('Portal', 'Sealed bid received', `${bidId} from ${s.name}`);
        return { bidId, sealed: true };
    },
    'POST /bids/open': (body) => {
        const t = tenderOf(body);
        if (Date.now() < Date.parse(t.closesAt)) {
            throw fail(409, 'The bid window is still open: bids stay sealed until the closing time.');
        }
        t.stage = 'evaluating';
        state.opened = Object.values(box);
        step('Portal', 'Bids opened', `${state.opened.length} bids, after the closing time`);
        return state.opened;
    },
    'POST /registry/check': (body) => {
        const s = supplierOf(body);
        const debarred = body.supplierId in DEBARRED;
        step('Registry', debarred ? 'Supplier debarred' : 'Supplier clear', `${s.name}: tax compliant${debarred
            ? `, ${DEBARRED[body.supplierId]}` : ', not debarred'}`);
        return { supplierId: body.supplierId, taxCompliant: true, debarred, debarmentReason: DEBARRED[body.supplierId] ?? null };
    },
    'POST /awards/approved': (body) => {
        const t = tenderOf(body);
        t.award = { supplierId: body.supplierId, supplierName: body.supplierName, price: body.price, reason: body.reason };
        step('Accounting officer', 'Award approved', `${body.supplierName}, ${money(body.price)}`);
        return { recorded: true };
    },
    'POST /awards/none': (body) => {
        const t = tenderOf(body);
        t.stage = 'no award';
        step('Evaluation', 'No award', body.reason);
        return { recorded: true };
    },
    'POST /notices/standstill': (body) => {
        const t = tenderOf(body);
        t.stage = 'standstill';
        t.standstillEndsAt = new Date(Date.now() + t.standstillSeconds * 1000).toISOString();
        const winner = body.decision?.supplierName;
        for (const id of Object.keys(box)) {
            state.suppliers[id].notices.push(id === body.decision?.supplierId
                ? `Notice of intended award: your bid wins ${t.tenderId}. The contract follows the standstill period.`
                : `Notice of intended award: ${t.tenderId} goes to ${winner}. You may challenge it during the standstill period.`);
        }
        step('Portal', 'Standstill notices sent', `${Object.keys(box).length} bidders told; 14 days to challenge`);
        return { notified: Object.keys(box).length };
    },
    'POST /contracts/sign': (body) => {
        const t = tenderOf(body);
        t.contractId = `CON-${t.tenderId.split('-').pop()}`;
        t.stage = 'signed';
        step('Portal', 'Contract signed', `${t.contractId} with ${body.decision?.supplierName}`);
        return { contractId: t.contractId };
    },
};

async function readBodyOf(res) {
    const text = await res.text();
    if (!res.ok) {
        throw fail(502, text);
    }
    return text;
}

// What the pages do.
const actions = {
    // The agency publishes the tender: the integration starts the tender's run with the tender ID as its ID.
    'POST /api/publish': async () => {
        if (state.tender) {
            throw fail(409, 'A tender is already published. Reset the demo for a new one.');
        }
        const tender = { tenderId: `MOH-${String(seq).padStart(3, '0')}`, agency: 'Ministry of Health',
            title: 'Supply of 200 hospital beds', quantity: 200, requiredDocuments: REQUIRED,
            bidWindow: { seconds: BID_WINDOW_SECONDS }, standstill: { seconds: STANDSTILL_SECONDS } };
        await readBodyOf(await fetch(`${INTEGRATION_URL}/tenders`, {
            method: 'POST', headers: { 'Content-Type': 'application/json' }, body: JSON.stringify(tender) }));
        return { tenderId: tender.tenderId };
    },
    // A supplier writes: their own bid assistant answers on the same call.
    'POST /api/chat': async (body) => {
        const id = String(body.supplierId ?? '');
        const text = String(body.text ?? '').trim();
        if (!state.suppliers[id] || !text || !state.tender) {
            throw fail(400, 'a published tender, a supplierId and text are required');
        }
        const thread = (state.chats[id] ??= []);
        thread.push({ at: new Date().toISOString(), from: 'me', text });
        state.waiting[id] = true;
        if (!state.assistants.includes(id)) {
            state.assistants.push(id);
        }
        publish();
        try {
            const answer = await readBodyOf(await fetch(`${INTEGRATION_URL}/tenders/${encodeURIComponent(state.tender.tenderId)}`
                + `/suppliers/${encodeURIComponent(id)}/chat`, {
                method: 'POST', headers: { 'Content-Type': 'application/json' }, body: JSON.stringify({ text }) }));
            const reply = answer.trim().startsWith('"') ? JSON.parse(answer) : answer;
            thread.push({ at: new Date().toISOString(), from: 'agent', text: reply });
            return { reply };
        } finally {
            state.waiting[id] = false;
            publish();
        }
    },
    // A supplier uploads the documents its draft lacks.
    'POST /api/upload': (body) => {
        const s = supplierOf(body);
        s.draft.documents = [...REQUIRED];
        publish();
        return { documents: s.draft.documents };
    },
    'POST /api/reset': () => {
        seq += 1;
        state = fresh();
        box = {};
        publish();
        return { reset: true };
    },
};

function readBody(req) {
    return new Promise((resolve, reject) => {
        let raw = '';
        req.on('data', (d) => { raw += d; });
        req.on('end', () => {
            try {
                resolve(raw ? JSON.parse(raw) : {});
            } catch (e) {
                reject(Object.assign(e, { status: 400 }));
            }
        });
    });
}

const TYPES = { '.html': 'text/html', '.css': 'text/css', '.js': 'text/javascript', '.svg': 'image/svg+xml' };
const PAGES = { '/': 'board.html', '/suppliers': 'suppliers.html', '/callback/': 'callback.html' };

// Thunder serves TLS with the demo's own certificate, so these calls skip its check.
const insecure = new https.Agent({ rejectUnauthorized: false });

// Passes a request on to `target` and streams the answer back. `headers` replaces or (with '') drops request headers.
function proxy(req, res, target, headers = {}) {
    const url = new URL(target);
    const out = { ...req.headers, host: url.host };
    for (const [k, v] of Object.entries(headers)) {
        if (v) {
            out[k] = v;
        } else {
            delete out[k];
        }
    }
    const client = url.protocol === 'https:' ? https : http;
    const upstream = client.request(url, { method: req.method, headers: out, agent: url.protocol === 'https:' ? insecure : undefined },
        (answer) => {
            res.writeHead(answer.statusCode ?? 502, answer.headers);
            answer.pipe(res);
        });
    upstream.on('error', (e) => send(res, 502, { error: e.message }));
    req.pipe(upstream);
}

// Sign-in and approvals for the board: the token exchange and Thunder's signing keys (the Workflow Management API
// fetches them from here, over plain HTTP), and the API itself. The officer's access token goes on in
// X-JWT-Assertion; identity headers from the browser are dropped.
function forward(req, res, url) {
    if (url.pathname === '/oidc/token') {
        return proxy(req, res, `${THUNDER_URL}/oauth2/token`), true;
    }
    if (url.pathname === '/oidc/jwks') {
        return proxy(req, res, `${THUNDER_URL}/oauth2/jwks`), true;
    }
    if (url.pathname.startsWith('/api/workflow/')) {
        return proxy(req, res, `${MANAGEMENT_URL}${url.pathname.slice(4)}${url.search}`, {
            'x-jwt-assertion': req.headers.authorization ?? '', authorization: '', 'x-user-id': '', 'x-user-roles': '',
            'x-api-key': '',
        }), true;
    }
    return false;
}

http.createServer(async (req, res) => {
    const url = new URL(req.url, 'http://localhost');
    const key = `${req.method} ${url.pathname}`;
    try {
        if (forward(req, res, url)) {
            return;
        }
        if (key === 'GET /api/state') {
            return send(res, 200, state);
        }
        if (key === 'GET /api/events') {
            res.writeHead(200, { 'Content-Type': 'text/event-stream', 'Cache-Control': 'no-cache', Connection: 'keep-alive' });
            res.write(`data: ${JSON.stringify(state)}\n\n`);
            clients.add(res);
            req.on('close', () => clients.delete(res));
            return;
        }
        const handler = systems[key] ?? actions[key];
        if (handler) {
            return send(res, 200, await handler(await readBody(req)));
        }
        const file = PAGES[url.pathname] ?? url.pathname.slice(1);
        const full = path.join(PUBLIC, path.normalize(file));
        if (req.method === 'GET' && full.startsWith(PUBLIC) && fs.existsSync(full) && fs.statSync(full).isFile()) {
            res.writeHead(200, { 'Content-Type': TYPES[path.extname(full)] ?? 'application/octet-stream' });
            return fs.createReadStream(full).pipe(res);
        }
        send(res, 404, { error: `no route ${key}` });
    } catch (e) {
        console.error(`${key}: ${e.message}`);
        send(res, e.status ?? 500, { error: e.message });
    }
}).listen(PORT, () => console.log(`procurement systems on :${PORT}, integration at ${INTEGRATION_URL}`));

function send(res, status, body) {
    res.writeHead(status, { 'Content-Type': 'application/json' });
    res.end(JSON.stringify(body));
}
