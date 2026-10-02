import http from 'node:http';

const port = Number(process.env.PORT || 10000);
const apiUrl = process.env.AI_API_URL?.trim();
const apiKey = process.env.AI_API_KEY?.trim();
const model = process.env.AI_MODEL?.trim();
const origins = new Set(
  (process.env.ALLOWED_ORIGINS || '*')
    .split(',')
    .map((value) => value.trim())
    .filter(Boolean),
);
const windowMs = Number(process.env.RATE_LIMIT_WINDOW_MS || 60_000);
const maxRequests = Number(process.env.RATE_LIMIT_MAX || 30);
const upstreamTimeoutMs = Number(process.env.AI_TIMEOUT_MS || 45_000);
const clients = new Map();

function corsOrigin(req) {
  const requestOrigin = req.headers.origin || '';
  if (origins.has('*')) return '*';
  // Native mobile clients normally do not send an Origin header.
  if (!requestOrigin) return '*';
  return origins.has(requestOrigin) ? requestOrigin : null;
}

function send(res, status, payload, origin = '*') {
  const headers = {
    'Content-Type': 'application/json; charset=utf-8',
    'Cache-Control': 'no-store',
    'Access-Control-Allow-Origin': origin,
    'Access-Control-Allow-Headers': 'Content-Type',
    'Access-Control-Allow-Methods': 'POST, OPTIONS, GET',
  };
  res.writeHead(status, headers);
  res.end(JSON.stringify(payload));
}

function clientAllowed(ip) {
  const now = Date.now();
  const state = clients.get(ip);
  if (!state || now - state.startedAt >= windowMs) {
    clients.set(ip, { startedAt: now, count: 1 });
    return true;
  }
  if (state.count >= maxRequests) return false;
  state.count += 1;
  return true;
}

async function readBody(req) {
  const chunks = [];
  let size = 0;
  for await (const chunk of req) {
    size += chunk.length;
    if (size > 20_000) throw new Error('Payload too large');
    chunks.push(chunk);
  }
  try {
    return JSON.parse(Buffer.concat(chunks).toString('utf8') || '{}');
  } catch {
    throw new Error('Invalid JSON');
  }
}

async function callProvider(prompt) {
  const controller = new AbortController();
  const timer = setTimeout(() => controller.abort(), upstreamTimeoutMs);
  try {
    const upstream = await fetch(apiUrl, {
      method: 'POST',
      signal: controller.signal,
      headers: {
        'Content-Type': 'application/json',
        Authorization: `Bearer ${apiKey}`,
      },
      body: JSON.stringify({
        model,
        messages: [{ role: 'user', content: prompt }],
        temperature: 0.4,
      }),
    });

    const text = await upstream.text();
    let data = {};
    try {
      data = JSON.parse(text);
    } catch {
      throw new Error(`Upstream returned HTTP ${upstream.status}`);
    }

    if (!upstream.ok) {
      throw new Error(
        data?.error?.message || `Upstream returned HTTP ${upstream.status}`,
      );
    }

    const reply = data?.choices?.[0]?.message?.content;
    if (typeof reply !== 'string' || !reply.trim()) {
      throw new Error('Upstream returned an empty AI response');
    }
    return reply.trim();
  } finally {
    clearTimeout(timer);
  }
}

async function handle(req, res) {
  const origin = corsOrigin(req);

  if (req.method === 'OPTIONS') {
    return send(res, origin ? 204 : 403, {}, origin || '*');
  }

  if (req.method === 'GET' && req.url === '/health') {
    return send(res, 200, {
      ok: true,
      configured: Boolean(apiUrl && apiKey && model),
    });
  }

  if (req.url !== '/v1/ai/chat' || req.method !== 'POST') {
    return send(res, 404, { error: 'Not found' }, origin || '*');
  }

  if (!origin) {
    return send(res, 403, { error: 'Origin not allowed' }, '*');
  }

  if (!apiUrl || !apiKey || !model) {
    return send(res, 503, { error: 'AI gateway is not configured' }, origin);
  }

  if (!clientAllowed(req.socket.remoteAddress || 'unknown')) {
    return send(res, 429, { error: 'Rate limit exceeded' }, origin);
  }

  try {
    const body = await readBody(req);
    const prompt = typeof body.prompt === 'string' ? body.prompt.trim() : '';
    if (!prompt || prompt.length > 8_000) {
      return send(res, 400, { error: 'Prompt must be 1-8000 characters' }, origin);
    }

    const reply = await callProvider(prompt);
    return send(res, 200, { reply }, origin);
  } catch (error) {
    const message = error?.name === 'AbortError'
      ? 'AI provider request timed out'
      : error instanceof Error ? error.message : 'Gateway error';
    return send(res, 502, { error: message }, origin);
  }
}

setInterval(() => {
  const cutoff = Date.now() - windowMs * 2;
  for (const [ip, state] of clients) {
    if (state.startedAt < cutoff) clients.delete(ip);
  }
}, windowMs).unref();

http.createServer(handle).listen(port, '0.0.0.0', () => {
  console.log(`Thaker AI gateway listening on :${port}`);
});
