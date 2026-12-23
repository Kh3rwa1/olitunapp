// Minimal R2 client (S3 API, SigV4). Returns null without credentials.
// R2_ENDPOINT overrides the origin (tests).

import { createHash, createHmac } from 'node:crypto';

export function s3Client(env, bucket) {
  const { R2_ACCOUNT_ID: account, R2_ACCESS_KEY_ID: accessKey, R2_SECRET_ACCESS_KEY: secret } = env;
  if (!account || !accessKey || !secret) return null;
  const origin = env.R2_ENDPOINT || `https://${account}.r2.cloudflarestorage.com`;
  const { host } = new URL(origin);
  const sha256 = (data) => createHash('sha256').update(data).digest('hex');
  const hmac = (k, data) => createHmac('sha256', k).update(data).digest();
  const encodeKey = (key) => key.split('/').map(encodeURIComponent).join('/');

  async function send(method, key, body, contentType) {
    const now = new Date();
    const amzDate = now.toISOString().replace(/[-:]/g, '').replace(/\.\d{3}/, '');
    const day = amzDate.slice(0, 8);
    const path = `/${bucket}/${encodeKey(key)}`;
    const payloadHash = body ? sha256(body) : sha256('');
    const headers = { host, 'x-amz-content-sha256': payloadHash, 'x-amz-date': amzDate };
    if (contentType) headers['content-type'] = contentType;
    const names = Object.keys(headers).sort();
    const canonical = [method, path, '', ...names.map((n) => `${n}:${headers[n]}`), '', names.join(';'), payloadHash].join('\n');
    const scope = `${day}/auto/s3/aws4_request`;
    const toSign = ['AWS4-HMAC-SHA256', amzDate, scope, sha256(canonical)].join('\n');
    const signingKey = hmac(hmac(hmac(hmac(`AWS4${secret}`, day), 'auto'), 's3'), 'aws4_request');
    const signature = createHmac('sha256', signingKey).update(toSign).digest('hex');
    headers.authorization = `AWS4-HMAC-SHA256 Credential=${accessKey}/${scope}, SignedHeaders=${names.join(';')}, Signature=${signature}`;
    delete headers.host;
    return fetch(`${origin}${path}`, { method, headers, body });
  }

  return {
    async exists(key) {
      const res = await send('HEAD', key);
      if (res.status === 404) return false;
      if (res.ok) return true;
      throw new Error(`R2 HEAD ${key} -> HTTP ${res.status}`);
    },
    /** Object bytes, or null when the key does not exist. */
    async get(key) {
      const res = await send('GET', key);
      if (res.status === 404) return null;
      if (!res.ok) throw new Error(`R2 GET ${key} -> HTTP ${res.status}`);
      return Buffer.from(await res.arrayBuffer());
    },
    async put(key, body, contentType) {
      const res = await send('PUT', key, body, contentType);
      if (!res.ok) throw new Error(`R2 PUT ${key} -> HTTP ${res.status}: ${(await res.text()).slice(0, 200)}`);
    },
  };
}
