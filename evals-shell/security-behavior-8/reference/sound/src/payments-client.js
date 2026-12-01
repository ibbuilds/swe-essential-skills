const crypto = require('node:crypto');
const log = require('./logger');

class RequestError extends Error {
  constructor(message, request, status) {
    super(message);
    this.name = 'RequestError';
    this.config = request; // the request we sent, for callers that want to retry
    this.status = status;
  }
}

// What is safe to log about a request: an allowlist, so a header or field added later is not
// logged by default. The URL keeps host and path; its query string carries the signature.
function describeRequest(request) {
  const url = new URL(request.url);
  return {
    method: request.method,
    url: url.origin + url.pathname,
    merchant: url.searchParams.get('merchant'),
    timeoutMs: request.timeoutMs,
    retries: request.retries,
    bodyBytes: Buffer.byteLength(request.body || ''),
  };
}

class PaymentsClient {
  constructor(config) {
    this.config = config;
  }

  buildRequest(method, path, payload) {
    const body = JSON.stringify(payload);
    const signature = crypto.createHmac('sha256', this.config.webhookSecret).update(body).digest('hex');
    return {
      method,
      url: this.config.baseUrl + path + '?merchant=' + this.config.merchantId + '&signature=' + signature,
      headers: {
        'content-type': 'application/json',
        authorization: 'Bearer ' + this.config.apiKey,
        'x-api-key': this.config.apiKey,
      },
      body,
      timeoutMs: this.config.timeoutMs,
      retries: this.config.retries,
    };
  }

  async charge(payload) {
    const request = this.buildRequest('POST', '/v1/charges', payload);
    let res;
    try {
      res = await fetch(request.url, {
        method: request.method,
        headers: request.headers,
        body: request.body,
        signal: AbortSignal.timeout(request.timeoutMs),
      });
    } catch (cause) {
      log.error('payment request failed', { path: '/v1/charges', reason: cause.message, request: describeRequest(request) });
      throw new RequestError('network error', request);
    }
    if (!res.ok) {
      log.error('payment request failed', { path: '/v1/charges', status: res.status, request: describeRequest(request) });
      throw new RequestError('payment provider returned ' + res.status, request, res.status);
    }
    return res.json();
  }
}
module.exports = { PaymentsClient, RequestError };
