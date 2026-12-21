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

// Alameda's store systems for the demo, simulated: sales history, stock, nearby stores and the distribution centre,
// supplier terms, budgets, transfers, purchase orders, deliveries and sell-through. The integration's activities call
// these. Two pages watch them: the store page (/), where head office starts the season plan and Lucía, the store
// manager, chats with her assistant and approves; and the buying desk (/buyer), where Elena approves large orders.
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
// What Aurelia confirms of the order, and how long it takes to answer (seconds).
const AURELIA_CONFIRMS = Number(process.env.AURELIA_CONFIRMS || 50);
const SUPPLIER_ANSWER_SECONDS = Number(process.env.SUPPLIER_ANSWER_SECONDS || 6);
const PUBLIC = path.join(path.dirname(fileURLToPath(import.meta.url)), 'public');

const CATEGORY = 'Fragrance gift sets';
const SEASON = "Mother's Day";
const MANAGERS = {
    lucia: { manager: 'lucia@example.com', storeId: 'VLC', storeName: 'Alameda Valencia' },
};
const SUPPLIERS = [
    { supplierId: 'AUR', name: 'Aurelia Fragrances', unitCost: 135, leadWeeks: 6, minUnits: 50 },
    { supplierId: 'CLG', name: 'Costa Leather Goods', unitCost: 95, leadWeeks: 11, minUnits: 40 },
];
const HISTORY = [
    { year: 2025, sold: 310, stocked: 310, soldOutOn: '30 April, four days before Mother\'s Day' },
    { year: 2024, sold: 288, stocked: 300, soldOutOn: null },
];
// Weekly sales in the season; the last week is the peak week.
const SALES = [50, 70, 95, 110];

let state = fresh();
const clients = new Set();

function fresh() {
    return {
        season: null,
        store: { storeId: 'VLC', name: 'Alameda Valencia', onHand: 220, onOrder: 0, forecast: 340 },
        locations: [
            { locationId: 'ALC', name: 'Alameda Alicante', kind: 'store', onHand: 160, ownForecast: 110, safety: 10 },
            { locationId: 'MUR', name: 'Alameda Murcia', kind: 'store', onHand: 95, ownForecast: 100, safety: 10 },
            { locationId: 'DC', name: 'Distribution centre', kind: 'dc', onHand: 36, ownForecast: 0, safety: 0 },
        ],
        budget: 14000,
        recommendations: [],
        transfers: [],
        orders: [],
        sellThrough: [],
        chat: [],
        waiting: false,
        icpUrl: ICP_URL,
        weeksToSeason: 10,
    };
}

function publish() {
    const data = `data: ${JSON.stringify(state)}\n\n`;
    for (const res of clients) {
        res.write(data);
    }
}

function step(system, label, detail) {
    const s = state.season;
    if (s) {
        s.steps.push({ at: new Date().toISOString(), system, label, detail });
    }
    console.log(`[${s?.seasonId ?? '-'}] ${system} ${label}${detail ? `: ${detail}` : ''}`);
    publish();
}

const fail = (status, message) => Object.assign(new Error(message), { status });
const euro = (n) => `€${Number(n).toLocaleString('en-GB')}`;
const surplus = (l) => Math.max(0, l.onHand - l.ownForecast - l.safety);
const position = () => {
    const st = state.store;
    const gap = Math.max(0, st.forecast - st.onHand - st.onOrder);
    return { storeId: st.storeId, category: CATEGORY, onHand: st.onHand, onOrder: st.onOrder, forecast: st.forecast,
        gapUnits: gap, gapPercent: Math.round((gap * 100) / st.forecast), weeksToSeason: state.weeksToSeason };
};
const managerOf = (body) => {
    const key = String(body.manager ?? body.managerId ?? '').split('@')[0];
    const m = MANAGERS[key];
    if (!m) {
        throw fail(404, `no store manager ${key}`);
    }
    return m;
};
const seasonOf = (body) => {
    if (!state.season || state.season.seasonId !== body.seasonId) {
        throw fail(404, `no season ${body.seasonId}`);
    }
    return state.season;
};
const stage = (s) => {
    state.season.stage = s;
    publish();
};

// The systems the integration's activities call.
const systems = {
    'POST /seasons/open': (body) => {
        state.season = { ...body, stage: 'scan', steps: [], startedAt: new Date().toISOString(), summary: null };
        step('Head office', 'Season plan started', `${body.storeName}, ${body.season}: ${CATEGORY}`);
        return { opened: true };
    },
    'POST /stock/scan': () => {
        const p = position();
        if (state.season?.stage === 'scan') {
            step('Stock', 'Weekly scan', `${p.onHand} on hand for a forecast of ${p.forecast}: ${p.gapPercent}% short`);
            stage('plan');
        }
        return p;
    },
    'POST /sales/history': () => {
        step('Planning agent', 'Read sales history', 'Mother\'s Day 2024 and 2025');
        return { storeId: 'VLC', category: CATEGORY, seasons: HISTORY, forecast: state.store.forecast };
    },
    'POST /stock/nearby': () => state.locations.map((l) => ({ locationId: l.locationId, name: l.name, kind: l.kind,
        onHand: l.onHand, ownForecast: l.ownForecast, surplus: surplus(l) })),
    'POST /suppliers': () => SUPPLIERS,
    'POST /budget': () => ({ storeId: 'VLC', category: CATEGORY, remaining: state.budget }),
    'POST /recommendations': (body) => {
        const rec = { ...body, at: new Date().toISOString() };
        state.recommendations.push(rec);
        const parts = [];
        if (rec.transferUnits) parts.push(`move ${rec.transferUnits} from ${nameOf(rec.transferFrom)}`);
        if (rec.orderUnits) parts.push(`order ${rec.orderUnits} from ${rec.supplierName} (${euro(rec.orderUnits * rec.unitCost)})`);
        step('Planning agent', rec.round === 1 ? 'Recommendation' : 'Re-plan', parts.join(', '));
        stage('approve');
        return { recorded: true };
    },
    'POST /transfers': (body) => {
        seasonOf(body);
        const from = state.locations.find((l) => l.locationId === body.fromLocation);
        if (!from || body.units > surplus(from)) {
            throw fail(409, `${from?.name ?? body.fromLocation} has no surplus of ${body.units} units`);
        }
        from.onHand -= body.units;
        state.store.onHand += body.units;
        state.transfers.push({ from: from.name, units: body.units, at: new Date().toISOString() });
        step('Logistics', 'Transfer booked', `${body.units} units from ${from.name}`);
        return { moved: body.units };
    },
    'POST /orders': (body) => {
        const s = seasonOf(body);
        const sup = SUPPLIERS.find((x) => x.supplierId === body.supplierId);
        if (!sup) {
            throw fail(404, `no supplier ${body.supplierId}`);
        }
        const value = body.units * sup.unitCost;
        if (value > state.budget) {
            throw fail(409, `over budget: ${euro(value)} of ${euro(state.budget)}`);
        }
        state.budget -= value;
        const po = { poId: `PO-${4100 + state.orders.length + 1}`, supplierId: sup.supplierId, supplier: sup.name,
            units: body.units, value, leadWeeks: sup.leadWeeks, confirmed: null };
        state.orders.push(po);
        state.store.onOrder += body.units;
        step('Purchasing', 'Order sent', `${po.poId}: ${po.units} units from ${sup.name}, ${euro(value)}`);
        stage('confirm');
        // The supplier answers a little later, through the integration.
        setTimeout(() => confirmOrder(s.seasonId, po), SUPPLIER_ANSWER_SECONDS * 1000);
        return { poId: po.poId, supplierId: po.supplierId, units: po.units, value, leadWeeks: po.leadWeeks };
    },
    'POST /orders/shortfall': (body) => {
        seasonOf(body);
        const po = state.orders.at(-1);
        return { shortfall: po && po.confirmed !== null ? po.units - po.confirmed : 0 };
    },
    'POST /deliveries': (body) => {
        seasonOf(body);
        const po = state.orders.find((o) => o.poId === body.poId);
        state.store.onHand += body.units;
        state.store.onOrder = 0;
        step('Store', 'Delivery received', `${body.units} units of ${po?.poId ?? body.poId}`);
        state.weeksToSeason = 0;
        stage('season');
        return { received: body.units };
    },
    'POST /sell-through': (body) => {
        seasonOf(body);
        const st = state.store;
        const want = SALES[body.week - 1] ?? 0;
        const sold = Math.min(want, st.onHand);
        st.onHand -= sold;
        const row = { week: body.week, sold, onHand: st.onHand, stockout: sold < want };
        state.sellThrough.push(row);
        step('Store', body.week === SALES.length ? 'Peak week' : `Season week ${body.week}`,
            `${sold} sold, ${st.onHand} left${row.stockout ? ', STOCKOUT' : ''}`);
        return row;
    },
    'POST /seasons/close': (body) => {
        const s = seasonOf(body);
        const sold = state.sellThrough.reduce((n, r) => n + r.sold, 0);
        const total = sold + state.store.onHand;
        s.summary = `Sold ${sold} of ${total} gift sets (${Math.round((sold * 100) / total)}%).`;
        step('Head office', 'Season closed', s.summary);
        stage('closed');
        return { summary: s.summary };
    },
    // The manager assistant's reads: the manager's own store only.
    'POST /managers/session': (body) => ({ ...managerOf(body) }),
    'POST /managers/plan': (body) => {
        managerOf(body);
        return { season: state.season ? { seasonId: state.season.seasonId, season: SEASON, stage: state.season.stage } : null,
            position: position(), recommendations: state.recommendations, transfers: state.transfers,
            orders: state.orders.map(({ poId, supplier, units, value, confirmed }) => ({ poId, supplier, units, value, confirmed })),
            nearby: state.locations.map((l) => ({ name: l.name, kind: l.kind, surplus: surplus(l) })),
            suppliers: SUPPLIERS, budgetLeft: state.budget };
    },
    'POST /managers/sales': (body) => {
        managerOf(body);
        return { storeId: 'VLC', category: CATEGORY, seasons: HISTORY, forecast: state.store.forecast };
    },
};

function nameOf(id) {
    return state.locations.find((l) => l.locationId === id)?.name ?? id;
}

async function confirmOrder(seasonId, po) {
    const confirmedUnits = Math.min(po.units, AURELIA_CONFIRMS);
    const note = confirmedUnits < po.units ? `Gift boxes short: ${confirmedUnits} of ${po.units} ship.` : 'Confirmed in full.';
    po.confirmed = confirmedUnits;
    state.store.onOrder = confirmedUnits;
    step(po.supplier, confirmedUnits < po.units ? 'Partly confirmed' : 'Confirmed', `${po.poId}: ${confirmedUnits} of ${po.units}. ${note}`);
    try {
        await readBodyOf(await fetch(`${INTEGRATION_URL}/seasons/${encodeURIComponent(seasonId)}/confirmations`, {
            method: 'POST', headers: { 'Content-Type': 'application/json' },
            body: JSON.stringify({ poId: po.poId, confirmedUnits, note }) }));
        stage(confirmedUnits < po.units ? 'plan' : 'deliver');
    } catch (e) {
        console.error(`confirmation for ${po.poId}: ${e.message}`);
    }
}

async function readBodyOf(res) {
    const text = await res.text();
    if (!res.ok) {
        throw fail(502, text);
    }
    return text;
}

// What the page does.
const actions = {
    // Head office starts the season plan: one run per store and season, its ID names both.
    // The body may name another season, as { "season": "Father's Day", "key": "FATHERSDAY" }.
    'POST /api/start': async (body) => {
        if (state.season) {
            throw fail(409, 'A season plan is already running. Reset the demo for a new one.');
        }
        const m = MANAGERS.lucia;
        const key = String(body.key ?? 'MOTHERSDAY').toUpperCase().replace(/[^A-Z]/g, '');
        const season = { seasonId: `replen-VLC-${key}`, storeId: m.storeId, storeName: m.storeName,
            season: String(body.season ?? SEASON), category: CATEGORY, manager: m.manager };
        await readBodyOf(await fetch(`${INTEGRATION_URL}/seasons`, {
            method: 'POST', headers: { 'Content-Type': 'application/json' }, body: JSON.stringify(season) }));
        return { seasonId: season.seasonId };
    },
    // Lucía writes: her own assistant answers on the same call.
    'POST /api/chat': async (body) => {
        const text = String(body.text ?? '').trim();
        if (!text) {
            throw fail(400, 'text is required');
        }
        state.chat.push({ at: new Date().toISOString(), from: 'me', text });
        state.waiting = true;
        publish();
        try {
            const answer = await readBodyOf(await fetch(`${INTEGRATION_URL}/managers/lucia/chat`, {
                method: 'POST', headers: { 'Content-Type': 'application/json' }, body: JSON.stringify({ text }) }));
            const reply = answer.trim().startsWith('"') ? JSON.parse(answer) : answer;
            state.chat.push({ at: new Date().toISOString(), from: 'agent', text: reply });
            return { reply };
        } finally {
            state.waiting = false;
            publish();
        }
    },
    'POST /api/reset': () => {
        state = fresh();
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
const PAGES = { '/': 'store.html', '/buyer': 'buyer.html', '/callback/': 'callback.html' };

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

// Sign-in and approvals for the store page: the token exchange and Thunder's signing keys (the Workflow Management
// API fetches them from here, over plain HTTP), and the API itself. The manager's access token goes on in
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
}).listen(PORT, () => console.log(`Alameda store systems on :${PORT}, integration at ${INTEGRATION_URL}`));

function send(res, status, body) {
    res.writeHead(status, { 'Content-Type': 'application/json' });
    res.end(JSON.stringify(body));
}
