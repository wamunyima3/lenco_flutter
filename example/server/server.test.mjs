// node --test example/server/server.test.mjs
import assert from 'node:assert/strict';
import { spawn } from 'node:child_process';
import { createHash, createHmac } from 'node:crypto';
import { once } from 'node:events';
import http from 'node:http';
import { after, before, test } from 'node:test';
import { fileURLToPath } from 'node:url';

const payments = new Map();
let server;
let url;
let log = '';

/** A stand-in for Lenco. Payments succeed when looked up. */
const lenco = http.createServer(async (req, res) => {
  let body = '';
  for await (const chunk of req) body += chunk;
  const send = (status, json) => {
    res.writeHead(status, { 'Content-Type': 'application/json' });
    res.end(JSON.stringify(json));
  };
  assert.equal(req.headers.authorization, 'Bearer test-key');
  if (req.method === 'POST') {
    const { reference, amount } = JSON.parse(body);
    const data = { reference, amount: amount.toFixed(2), currency: 'ZMW', status: 'pay-offline' };
    payments.set(reference, data);
    return send(200, { status: true, data });
  }
  const data = payments.get(req.url.split('/').pop());
  if (!data) {
    const message = 'Collection details was not found';
    return send(400, { status: false, errorCode: '10', message, data: null });
  }
  data.status = 'successful';
  send(200, { status: true, data });
});

before(async () => {
  lenco.listen(0, '127.0.0.1');
  await once(lenco, 'listening');
  const spare = http.createServer().listen(0, '127.0.0.1');
  await once(spare, 'listening');
  const { port } = spare.address();
  spare.close();
  url = `http://127.0.0.1:${port}`;
  server = spawn(process.execPath, [fileURLToPath(new URL('server.mjs', import.meta.url))], {
    env: {
      ...process.env,
      LENCO_API_KEY: 'test-key',
      LENCO_URL: `http://127.0.0.1:${lenco.address().port}`,
      DEMO_TOKEN: 'demo',
      PORT: `${port}`,
    },
  });
  server.stdout.on('data', (data) => (log += data));
  await once(server.stdout, 'data');
});

after(() => {
  server.kill();
  lenco.close();
});

async function call(method, path, body, headers = { Authorization: 'Bearer demo' }) {
  const response = await fetch(`${url}/${path}`, { method, headers, body });
  return { status: response.status, body: await response.json() };
}

const pay = (reference, amount, headers) =>
  call('POST', 'collections/mobile-money', JSON.stringify({ reference, amount }), headers);

test('refuses anything a customer should not do', async () => {
  assert.equal((await pay('order1-a', 5, {})).status, 401);
  assert.equal((await pay('order1-a', 1)).status, 400);
  assert.equal((await pay('order9-a', 5)).status, 404);
  assert.equal((await call('POST', 'transfers/mobile-money', '{}')).status, 404);
  assert.equal((await call('GET', 'collections/status/order1-x')).status, 404);
  assert.equal(payments.size, 0);
});

test('delivers a paid order once', async () => {
  assert.equal((await pay('order1-a', 5)).body.data.status, 'pay-offline');

  const event = JSON.stringify({
    event: 'collection.successful',
    data: { reference: 'order1-a' },
  });
  const webhook = (signature) =>
    call('POST', 'webhook', event, { 'X-Lenco-Signature': signature });
  assert.equal((await webhook('00')).status, 401);
  assert.doesNotMatch(log, /Paid/);

  const key = createHash('sha256').update('test-key').digest('hex');
  const signature = createHmac('sha512', key).update(event).digest('hex');
  assert.equal((await webhook(signature)).status, 200);
  assert.equal((await webhook(signature)).status, 200);
  assert.equal((await call('GET', 'collections/status/order1-a')).status, 200);
  assert.equal(log.match(/Paid: order1/g).length, 1);
  assert.equal((await pay('order1-b', 5)).status, 409);
});
