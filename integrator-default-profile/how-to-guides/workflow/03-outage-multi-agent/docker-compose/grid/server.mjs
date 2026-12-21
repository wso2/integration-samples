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


// The utility's systems for the outage demo, simulated: outage management (OMS), switching (SCADA), customer
// records and messages (CRM), crew dispatch (WFM) and the smart street lights on Feeder 12, which report faults over
// MQTT. The integration's activities call these; three screens watch them: /customers (the customers' phones, each
// chatting with its own customer agent), /crew (the field crew's tablet) and / (the control room, where the operator
// signs in with Thunder and approves switching through the Workflow Management API).
import http from 'node:http';
import net from 'node:net';
import https from 'node:https';
import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const PORT = Number(process.env.PORT || 8090);
const INTEGRATION_URL = process.env.INTEGRATION_URL || 'http://integration:9090';
const MANAGEMENT_URL = process.env.MANAGEMENT_URL || 'http://integration:8234';
const THUNDER_URL = process.env.THUNDER_URL || 'https://thunder:8090';
const ICP_URL = process.env.ICP_PUBLIC_URL || 'https://localhost:9446';
const MQTT_URL = process.env.MQTT_URL || 'mqtt://mosquitto:1883';
const PUBLIC = path.join(path.dirname(fileURLToPath(import.meta.url)), 'public');

// The customers CRM knows. Feeder 12 has smart street lights; Feeder 14 has none, so there a customer reports first.
const CUSTOMERS = {
    'CUS-1042': { customerId: 'CUS-1042', name: 'Elena', address: '18 Mill Road, Riverside', feederId: '12' },
    'CUS-1077': { customerId: 'CUS-1077', name: 'Raj', address: '4 Mill Road, Riverside', feederId: '12' },
    'CUS-1090': { customerId: 'CUS-1090', name: 'Maya', address: '31 Mill Road, Riverside', feederId: '12' },
    'CUS-1408': { customerId: 'CUS-1408', name: 'Tom', address: '7 Ferry Lane, Riverside', feederId: '14' },
};
const FAULTS = { '12': ['Pole 12-47, Mill Road', 214], '14': ['Pole 14-08, Ferry Lane', 96] };
const FEEDERS = ['Feeder 10', 'Feeder 11', 'Feeder 12', 'Feeder 13', 'Feeder 14'];
// The smart street lights along Mill Road, all on Feeder 12.
const LIGHTS = Array.from({ length: 8 }, (_, i) => `SL-12${String(i + 1).padStart(2, '0')}`);

let state = fresh();
const clients = new Set();

function fresh() {
    return {
        feeders: Object.fromEntries(FEEDERS.map((f) => [f, 'live'])),
        // The four systems; the control room can take one down to show the agent's failure handling.
        systems: { OMS: 'up', SCADA: 'up', CRM: 'up', WFM: 'up' },
        lights: Object.fromEntries(LIGHTS.map((id) => [id, 'on'])),
        // What reached the integration: street-light messages and customer reports.
        reports: { lights: 0, filtered: 0, customers: 0 },
        // The customers on the phones page, each one's chat with their agent, and who has an agent.
        connected: ['CUS-1042', 'CUS-1077'],
        customers: Object.fromEntries(Object.entries(CUSTOMERS).map(([id, c]) => [id, { name: c.name, address: c.address, feederId: c.feederId }])),
        chats: {},
        waiting: {},
        customerAgents: [],
        // One case per breakdown agent: the case ID is the agent's run ID (breakdown-feeder-12).
        cases: {},
        icpUrl: ICP_URL,
    };
}

function publish() {
    const data = `data: ${JSON.stringify(state)}\n\n`;
    for (const res of clients) {
        res.write(data);
    }
}

function step(c, system, label, detail) {
    c.steps.push({ at: new Date().toISOString(), system, label, detail });
    console.log(`[${c.caseId}] ${system} ${label}${detail ? `: ${detail}` : ''}`);
    publish();
}

const feederNo = (v) => String(v ?? '').replace(/\D/g, '') || '12';
const feederName = (v) => `Feeder ${feederNo(v)}`;

// One case per breakdown agent: the case ID is its run ID (breakdown-feeder-12). It opens on the agent's first call to
// a system, or on a customer's report; a new breakdown after a restore opens a fresh case.
function caseOf(body, fresh = false) {
    if (!body.caseId) {
        throw Object.assign(new Error('no caseId'), { status: 400 });
    }
    const old = state.cases[body.caseId];
    if (!old || (fresh && old.restored)) {
        const feederId = feederNo(body.caseId);
        const c = { caseId: body.caseId, workflowId: body.caseId, feederId, steps: [], messages: [], crew: null,
            restored: false, reportedAt: new Date().toISOString() };
        delete state.cases[body.caseId];
        state.cases[body.caseId] = c;
        step(c, 'Integration', 'Breakdown agent started', `${c.caseId}, ${feederName(feederId)}`);
    }
    return state.cases[body.caseId];
}

// What anyone may know about a feeder's power: no customer data.
function statusOf(feederId) {
    const c = state.cases[`breakdown-feeder-${feederId}`];
    const none = { feederId, stage: 'no known outage', faultLocation: null, crewId: null, eta: null, customersAffected: 0 };
    if (!c) {
        return none;
    }
    const stage = c.restored ? 'power restored'
        : c.crew?.status === 'line clear' ? 'line clear, re-energising once the operator approves'
        : c.crew?.status === 'repair continues' ? 'repair continues'
        : c.crew ? 'crew on the way'
        : c.faultLocation ? 'fault located, crew being dispatched'
        : 'outage reported, fault being located';
    return { feederId, stage, faultLocation: c.faultLocation ?? null, crewId: c.crew?.crewId ?? null,
        eta: c.crew && !c.restored ? c.crew.eta : null, customersAffected: c.customersAffected ?? 0 };
}

// Publishes MQTT 3.1.1 messages at QoS 0 on one connection; `each` runs before each message is sent.
function mqttPublish(messages, each = () => undefined, gapMs = 0) {
    const url = new URL(MQTT_URL);
    const str = (v) => {
        const b = Buffer.from(v);
        return Buffer.concat([Buffer.from([b.length >> 8, b.length & 255]), b]);
    };
    const packet = (type, body) => {
        const len = [];
        let n = body.length;
        do {
            let digit = n % 128;
            n = Math.floor(n / 128);
            len.push(n > 0 ? digit | 128 : digit);
        } while (n > 0);
        return Buffer.concat([Buffer.from([type, ...len]), body]);
    };
    return new Promise((resolve, reject) => {
        const sock = net.connect(Number(url.port || 1883), url.hostname);
        sock.on('error', reject);
        sock.on('connect', () => sock.write(packet(0x10, Buffer.concat([str('MQTT'), Buffer.from([4, 2, 0, 60]),
            str(`grid-${Date.now()}`)]))));
        sock.once('data', async (ack) => {
            if (ack[0] !== 0x20 || ack[3] !== 0) {
                sock.destroy();
                return reject(new Error('the MQTT broker refused the connection'));
            }
            for (const [i, m] of messages.entries()) {
                each(m, i);
                sock.write(packet(0x30, Buffer.concat([str(m.topic), Buffer.from(JSON.stringify(m.payload))])));
                await new Promise((r) => setTimeout(r, gapMs));
            }
            sock.end(packet(0xe0, Buffer.alloc(0)), resolve);
        });
    });
}

const lightFault = (lightId, errorCode) => ({ topic: `streetlights/${lightId}/fault`,
    payload: { lightId, feederId: '12', errorCode, location: `Mill Road, lamp ${Number(lightId.slice(-2))}` } });

async function readBodyOf(res) {
    const text = await res.text();
    if (!res.ok) {
        throw Object.assign(new Error(text), { status: 502 });
    }
    return text;
}

// The systems the integration's activities call.
const systems = {
    // One customer's record, for that customer's agent.
    'POST /crm/customer': (body) => {
        const customer = CUSTOMERS[body.customerId];
        if (!customer) {
            throw Object.assign(new Error('unknown customer'), { status: 404 });
        }
        return customer;
    },
    'POST /oms/status': (body) => statusOf(feederNo(body.feederId)),
    // A customer's agent reports an outage the grid has not seen yet.
    'POST /oms/report': (body) => {
        const feederId = feederNo(body.feederId);
        state.reports.customers += 1;
        state.feeders[feederName(feederId)] = state.feeders[feederName(feederId)] === 'live' ? 'fault' : state.feeders[feederName(feederId)];
        const c = caseOf({ caseId: `breakdown-feeder-${feederId}` }, true);
        step(c, 'Customer', 'Outage reported by a customer', `${body.customerId}, ${feederName(feederId)}`);
        return { reported: true };
    },
    'POST /oms/assess': (body) => {
        const c = caseOf(body, true);
        const [faultLocation, customersAffected] = FAULTS[c.feederId] ?? FAULTS['12'];
        Object.assign(c, { faultLocation, customersAffected });
        state.feeders[feederName(c.feederId)] = 'fault';
        step(c, 'OMS', 'Fault located', `${c.faultLocation}, ${c.customersAffected} customers`);
        return { feederId: c.feederId, faultLocation, customersAffected };
    },
    'POST /scada/switching-plan': (body) => {
        const c = caseOf(body);
        const n = c.feederId;
        c.plan = { planId: `SW-22${n}`, steps: `Open breaker ${n}A; close a tie switch to back-feed part of the feeder` };
        state.feeders[feederName(n)] = 'isolated';
        step(c, 'SCADA', 'Switching planned', c.plan.steps);
        return c.plan;
    },
    'POST /crm/notify': (body) => {
        const c = caseOf(body);
        // Every customer on the feeder: their phones show it.
        c.messages.push({ at: new Date().toISOString(), text: String(body.message ?? '') });
        step(c, 'CRM', 'Customers updated', body.message);
        return { delivered: true };
    },
    'POST /wfm/dispatch': (body) => {
        const c = caseOf(body);
        if (state.systems.WFM === 'down') {
            step(c, 'WFM', 'Dispatch failed', 'Workforce system unavailable (503)');
            throw Object.assign(new Error('workforce system unavailable'), { status: 503 });
        }
        c.crew = { crewId: 'Crew 7', eta: '35 min', status: 'dispatched', location: body.faultLocation };
        step(c, 'WFM', 'Crew dispatched', `Crew 7 to ${body.faultLocation}, ETA 35 min`);
        return { crewId: c.crew.crewId, eta: c.crew.eta };
    },
    'POST /scada/restore': (body) => {
        const c = caseOf(body);
        // The agent may name the feeder "12" or "Feeder 12".
        state.feeders[feederName(c.feederId)] = 'live';
        if (c.feederId === '12') {
            for (const id of LIGHTS) {
                if (state.lights[id] === 'dark') {
                    state.lights[id] = 'on';
                }
            }
        }
        c.restored = true;
        step(c, 'SCADA', 'Line re-energised', `${body.feederId}: ${body.action}`);
        return { status: 'energised' };
    },
};

// What the screens do.
const actions = {
    // A customer writes: their own customer agent answers on the same call.
    'POST /api/chat': async (body) => {
        const id = String(body.customerId ?? '');
        const text = String(body.text ?? '').trim();
        if (!CUSTOMERS[id] || !text) {
            throw Object.assign(new Error('customerId and text are required'), { status: 400 });
        }
        const thread = (state.chats[id] ??= []);
        thread.push({ at: new Date().toISOString(), from: 'me', text });
        state.waiting[id] = true;
        if (!state.customerAgents.includes(id)) {
            state.customerAgents.push(id);
        }
        publish();
        try {
            const answer = await readBodyOf(await fetch(`${INTEGRATION_URL}/customers/${encodeURIComponent(id)}/chat`, {
                method: 'POST',
                headers: { 'Content-Type': 'application/json' },
                body: JSON.stringify({ text }),
            }));
            const reply = answer.trim().startsWith('"') ? JSON.parse(answer) : answer;
            thread.push({ at: new Date().toISOString(), from: 'agent', text: reply });
            return { reply };
        } finally {
            state.waiting[id] = false;
            publish();
        }
    },
    // Another customer opens the app on the phones page.
    'POST /api/customers/connect': (body) => {
        const id = String(body.customerId ?? '').trim().toUpperCase();
        if (!CUSTOMERS[id]) {
            throw Object.assign(new Error(`No customer ${id}. Try CUS-1090 or CUS-1408.`), { status: 404 });
        }
        if (!state.connected.includes(id)) {
            state.connected.push(id);
            publish();
        }
        return { connected: id };
    },
    // Feeder 12 loses supply: every street light on it goes dark and reports NO_SUPPLY over MQTT.
    'POST /api/lights/supply-lost': async () => {
        state.feeders['Feeder 12'] = 'fault';
        await mqttPublish(LIGHTS.map((id) => lightFault(id, 'NO_SUPPLY')), (m) => {
            state.lights[m.payload.lightId] = 'dark';
            state.reports.lights += 1;
            publish();
        }, 350);
        return { published: LIGHTS.length };
    },
    // One lamp fails: a maintenance job, not an outage. The integration filters it out.
    'POST /api/lights/lamp-fault': async (body) => {
        const lightId = LIGHTS.includes(body.lightId) ? body.lightId : 'SL-1205';
        await mqttPublish([lightFault(lightId, 'LAMP_FAULT')], () => {
            state.lights[lightId] = 'lamp fault';
            state.reports.filtered += 1;
            publish();
        });
        return { published: 1 };
    },
    // The crew reports back from the field.
    'POST /api/crew-report': async (body) => {
        const c = caseOf(body);
        const report = { crewId: c.crew?.crewId ?? 'Crew 7', lineClear: body.lineClear !== false, notes: String(body.notes ?? '') };
        const res = await fetch(`${INTEGRATION_URL}/breakdowns/${encodeURIComponent(c.workflowId)}/crew-report`, {
            method: 'POST',
            headers: { 'Content-Type': 'application/json' },
            body: JSON.stringify(report),
        });
        if (!res.ok) {
            throw Object.assign(new Error(await res.text()), { status: 502 });
        }
        if (c.crew) {
            c.crew.status = report.lineClear ? 'line clear' : 'repair continues';
        }
        step(c, 'Crew', 'Crew report sent', `${report.lineClear ? 'Line clear' : 'Not clear'}: ${report.notes}`);
        return { sent: true };
    },
    // Takes a system down or brings it back: {name: 'WFM', status: 'down' | 'up'}.
    'POST /api/systems': (body) => {
        if (!(body.name in state.systems) || !['up', 'down'].includes(body.status)) {
            throw Object.assign(new Error('name must be OMS, SCADA, CRM or WFM; status up or down'), { status: 400 });
        }
        state.systems[body.name] = body.status;
        publish();
        return state.systems;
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
const PAGES = { '/': 'control.html', '/customers': 'customers.html', '/customer': 'customers.html', '/crew': 'crew.html',
    '/callback/': 'callback.html' };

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

// Sign-in and approvals for the control room: the token exchange and Thunder's signing keys (the Workflow Management
// API fetches them from here, over plain HTTP), and the API itself. The operator's access token goes on in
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
}).listen(PORT, () => console.log(`grid systems on :${PORT}, integration at ${INTEGRATION_URL}`));

function send(res, status, body) {
    res.writeHead(status, { 'Content-Type': 'application/json' });
    res.end(JSON.stringify(body));
}
