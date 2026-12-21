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

// Sign-in with Thunder for the store portal: OIDC authorization code with PKCE (a public client). The code is
// exchanged through the portal's /oidc/token; the access token is kept for this tab and sent on every API call.
const IDP = 'https://localhost:8095';
const CLIENT_ID = 'portal';
const SCOPES = 'openid profile email groups';
const redirectUri = () => `${location.origin}/callback/`;

const b64url = (bytes) => btoa(String.fromCharCode(...new Uint8Array(bytes)))
    .replace(/\+/g, '-').replace(/\//g, '_').replace(/=+$/, '');

function store(key, value) {
    try { value === null ? sessionStorage.removeItem(key) : sessionStorage.setItem(key, value); } catch { /* unavailable */ }
}
function read(key) {
    try { return sessionStorage.getItem(key); } catch { return null; }
}

// Sends the browser to Thunder; it comes back to /callback/ and then to `next`.
export async function signIn(next = location.pathname) {
    const verifier = b64url(crypto.getRandomValues(new Uint8Array(48)));
    const challenge = b64url(await crypto.subtle.digest('SHA-256', new TextEncoder().encode(verifier)));
    const state = b64url(crypto.getRandomValues(new Uint8Array(16)));
    store('pkce', JSON.stringify({ verifier, state, next }));
    const query = new URLSearchParams({
        response_type: 'code', client_id: CLIENT_ID, redirect_uri: redirectUri(), scope: SCOPES,
        state, code_challenge: challenge, code_challenge_method: 'S256',
    });
    location.assign(`${IDP}/oauth2/authorize?${query}`);
    return new Promise(() => {});
}

// Finishes the redirect back from Thunder and returns where to go next, or throws with the reason.
export async function completeSignIn() {
    const params = new URLSearchParams(location.search);
    const saved = JSON.parse(read('pkce') || '{}');
    store('pkce', null);
    if (params.get('error')) throw new Error(params.get('error_description') || params.get('error'));
    if (!params.get('code') || params.get('state') !== saved.state) throw new Error('The sign-in response did not match this browser.');
    const res = await fetch('/oidc/token', {
        method: 'POST',
        headers: { 'Content-Type': 'application/x-www-form-urlencoded' },
        body: new URLSearchParams({
            grant_type: 'authorization_code', code: params.get('code'), redirect_uri: redirectUri(),
            client_id: CLIENT_ID, code_verifier: saved.verifier,
        }),
    });
    if (!res.ok) throw new Error(`Sign-in failed (${res.status}).`);
    store('token', (await res.json()).access_token);
    const next = saved.next || '/';
    return next.startsWith('/') && !next.startsWith('//') ? next : '/';
}

const token = () => read('token');

// The signed-in user from the token's claims, or null: { name, groups }.
export function user() {
    const t = token();
    if (!t) return null;
    try {
        const bytes = Uint8Array.from(atob(t.split('.')[1].replace(/-/g, '+').replace(/_/g, '/')), (ch) => ch.charCodeAt(0));
        const c = JSON.parse(new TextDecoder().decode(bytes));
        if (c.exp && c.exp * 1000 < Date.now()) return null;
        const groups = Array.isArray(c.groups) ? c.groups : String(c.groups ?? '').split(/[ ,]+/).filter(Boolean);
        return { name: [c.given_name, c.family_name].filter(Boolean).join(' ') || c.username, groups };
    } catch {
        return null;
    }
}

export function signOut() {
    store('token', null);
    location.href = '/';
}

// The Workflow Management API, as the signed-in user. A rejected token clears the session.
export async function api(path, init = {}) {
    const res = await fetch(`/api/workflow/${path}`, { ...init,
        headers: { 'Content-Type': 'application/json', ...(init.headers || {}), Authorization: `Bearer ${token()}` } });
    if (res.status === 401) {
        store('token', null);
        location.reload();
    }
    if (!res.ok) throw new Error(`${path}: HTTP ${res.status}`);
    return res.status === 204 ? null : res.json().catch(() => null);
}
