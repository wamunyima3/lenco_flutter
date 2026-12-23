// A small server between your app and Lenco. Node 20 or later, no packages.
//
//   LENCO_API_KEY=... node server.mjs
//
// Your app sends payments here. This server adds the API key and forwards them,
// so the key never leaves the server and Lenco only ever sees one IP address.
import { createHash, createHmac, timingSafeEqual } from 'node:crypto';
import http from 'node:http';

const API_KEY = process.env.LENCO_API_KEY;
const LENCO_URL = process.env.LENCO_URL ?? 'https://api.lenco.co/access/v2';
const PORT = Number(process.env.PORT ?? 3000);
if (!API_KEY) throw new Error('Set LENCO_API_KEY.');

// ---------------------------------------------------------------------------
// REPLACE THIS PART with your own sign-in, database and delivery.
// ---------------------------------------------------------------------------

/** Returns the id of the signed-in user, or null. */
async function getUserId(token) {
  // For example, with Firebase: (await getAuth().verifyIdToken(token)).uid
  // DEMO_TOKEN is only for trying this out. Do not set it in production.
  return process.env.DEMO_TOKEN && token === process.env.DEMO_TOKEN ? 'demo-user' : null;
}

/** Your orders. Use a database: this list is lost when the server restarts. */
const orders = new Map([
  ['order1', { id: 'order1', userId: 'demo-user', amount: 5, currency: 'ZMW', isPaid: false }],
]);

/** Called once per paid order. Give the customer what they paid for. */
async function deliver(order) {
  console.log('Paid:', order.id);
}

// ---------------------------------------------------------------------------
// The rest works as it is.
// ---------------------------------------------------------------------------

class HttpError extends Error {
  constructor(status, message) {
    super(message);
    this.status = status;
  }
}

/** Sends a request to Lenco. */
async function lenco(method, path, body) {
  try {
    const response = await fetch(`${LENCO_URL}/${path}`, {
      method,
      headers: {
        Authorization: `Bearer ${API_KEY}`,
        Accept: 'application/json',
        ...(body && { 'Content-Type': 'application/json' }),
      },
      body: body && JSON.stringify(body),
      signal: AbortSignal.timeout(25_000),
    });
    const answer = await response.json();
    // Lenco answers 400 for an unknown reference. The SDK expects 404.
    const isMissing =
      method === 'GET' && response.status === 400 && /not found/i.test(answer.message ?? '');
    return { status: isMissing ? 404 : response.status, body: answer };
  } catch (error) {
    console.error('Lenco did not answer:', error.name);
    // 502 tells the SDK the result is unknown, so it checks before retrying.
    throw new HttpError(502, 'The payment provider did not respond.');
  }
}

/** References look like `<order id>-<random>`, so a payment finds its order. */
function findOrder(reference, userId) {
  const order = orders.get(String(reference ?? '').split('-')[0]);
  if (!order || (userId && order.userId !== userId)) throw new HttpError(404, 'Order not found.');
  return order;
}

/** Marks the order as paid if Lenco says the full amount arrived. */
async function confirm(result) {
  const payment = result.body?.data;
  if (result.status !== 200 || payment?.status !== 'successful') return result;
  const order = findOrder(payment.reference);
  if (payment.currency !== order.currency || Number(payment.amount) < order.amount) {
    console.error('Wrong amount for', order.id);
    throw new HttpError(409, 'The payment does not match the order.');
  }
  if (!order.isPaid) {
    order.isPaid = true; // In a database, do this in a transaction.
    await deliver(order);
  }
  return result;
}

const status = (reference) =>
  lenco('GET', `collections/status/${encodeURIComponent(reference)}`).then(confirm);

async function route(method, path, headers, rawBody) {
  const body = rawBody.length ? JSON.parse(rawBody) : {};

  // Lenco calls this, so a payment counts even if the customer closed the app.
  if (method === 'POST' && path === 'webhook') {
    const key = createHash('sha256').update(API_KEY).digest('hex');
    const expected = createHmac('sha512', key).update(rawBody).digest();
    const actual = Buffer.from(headers['x-lenco-signature'] ?? '', 'hex');
    if (actual.length !== expected.length || !timingSafeEqual(actual, expected)) {
      throw new HttpError(401, 'Bad signature.');
    }
    if (body.event === 'collection.successful' && orders.has(body.data?.reference?.split('-')[0])) {
      // An error here makes Lenco send the message again later.
      const result = await status(body.data.reference);
      if (result.status !== 200) throw new HttpError(502, 'Could not confirm the payment.');
    }
    return { status: 200, body: { status: true } };
  }

  const userId = await getUserId(headers.authorization?.replace(/^Bearer /, ''));
  if (!userId) throw new HttpError(401, 'Sign in to continue.');

  // Only what a checkout needs. Never forward /transfers.
  switch (`${method} ${path}`) {
    case 'GET encryption-key':
      return lenco('GET', path);

    case 'POST collections/mobile-money': {
      const { reference, phone, operator, country } = body;
      const order = findOrder(reference, userId);
      if (order.isPaid) throw new HttpError(409, 'This order is already paid.');
      // The app can be modified, so the price comes from the order.
      if (Number(body.amount) !== order.amount) throw new HttpError(400, 'The price has changed.');
      return confirm(
        await lenco('POST', path, { amount: order.amount, reference, phone, operator, country }),
      );
    }

    case 'POST collections/mobile-money/submit-otp':
      return confirm(
        await lenco('POST', path, { collectionId: body.collectionId, otp: body.otp }),
      );

    case 'POST collections/card':
      // The card is encrypted. confirm() checks the amount afterwards.
      return confirm(await lenco('POST', path, { encryptedPayload: body.encryptedPayload }));
  }

  const reference = path.match(/^collections\/status\/([\w.-]+)$/)?.[1];
  if (method === 'GET' && reference) {
    findOrder(reference, userId);
    return status(reference);
  }
  throw new HttpError(404, 'Not found.');
}

http
  .createServer(async (req, res) => {
    let result;
    try {
      const chunks = [];
      let size = 0;
      for await (const chunk of req) {
        size += chunk.length;
        if (size > 100_000) throw new HttpError(413, 'Too large.');
        chunks.push(chunk);
      }
      const path = new URL(req.url, 'http://localhost').pathname.replace(/^\/+|\/+$/g, '');
      result = await route(req.method, path, req.headers, Buffer.concat(chunks));
    } catch (error) {
      const isExpected = error instanceof HttpError;
      if (!isExpected) console.error(error);
      const code = isExpected ? error.status : error instanceof SyntaxError ? 400 : 500;
      const message = isExpected ? error.message : 'Something went wrong.';
      result = { status: code, body: { status: false, message, data: null } };
    }
    res.writeHead(result.status, { 'Content-Type': 'application/json' });
    res.end(JSON.stringify(result.body));
  })
  .listen(PORT, () => console.log(`Listening on port ${PORT}`));
