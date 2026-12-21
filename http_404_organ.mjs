// http_404_organ.mjs — HTTP/1.1 Content-Negotiating 404 Agent & Dali-Cross Server
// Run alongside broker_3221.mjs:
//   node broker_3221.mjs &
//   node http_404_organ.mjs
import http from 'node:http';
import { modulateFrame, demodulateFrame } from './modem_36.mjs';
import { sendModemCommand } from './modem_broker_adapter.mjs';

const HTTP_PORT = 8080;

function render404Html(reqPath, modemRes) {
  return `<!DOCTYPE html>
<html lang="en">
<head>
<meta charset="UTF-8">
<title>404 Not Found — Parity Organ Agent Surface</title>
<style>
  body { font-family: monospace; background: #141418; color: #e8e8ee; padding: 20px; max-width: 760px; margin: auto; }
  h1 { color: #ff6b6b; font-size: 18px; margin-bottom: 4px; }
  .sub { color: #ffd500; font-size: 12px; margin-bottom: 16px; }
  .card { background: #1e1e26; border: 1px solid #333; border-radius: 6px; padding: 12px; margin-bottom: 14px; font-size: 12px; line-height: 1.6; }
  .ok { color: #7ee787; font-weight: bold; }
  .grid { display: grid; grid-template-columns: repeat(6, 1fr); gap: 6px; margin-top: 10px; }
  button { background: #262630; color: #fff; border: 1px solid #444; padding: 8px; font-family: monospace; cursor: pointer; border-radius: 4px; }
  button:hover { border-color: #ffd500; background: #343442; }
  pre { background: #111116; padding: 10px; border-radius: 4px; overflow-x: auto; font-size: 11px; }
</style>
</head>
<body>
  <h1>HTTP/1.1 404 Not Found — Chiral Agent Negotiation Surface</h1>
  <div class="sub">Departure: 218 This is fine | Port Pivot: UDP 3221 (octal) → UDP 1681 (41² BCD)</div>

  <div class="card">
    <div>Requested Path: <span class="ok">${reqPath}</span></div>
    <div>Modem Frame: <span class="ok">${modemRes.modemFrame}</span></div>
    <div>Demodulated Carrier: <span class="ok">${modemRes.demodulatedText}</span></div>
    <div>Broker BCD Header: <span class="ok">0x${modemRes.brokerHeaderBCD}</span> | Canonical Coords: <span class="ok">(${modemRes.canonicalCoords.join(', ')})</span></div>
  </div>

  <div class="card">
    <div><strong>Dispatch 2D Dali-Cross Move via Base-36 Modem:</strong></div>
    <div class="grid">
      <button onclick="sendMove('UU', 'CW')">Uu CW</button>
      <button onclick="sendMove('LL', 'CW')">Ll CW</button>
      <button onclick="sendMove('FF', 'CW')">Ff CW</button>
      <button onclick="sendMove('RR', 'CW')">Rr CW</button>
      <button onclick="sendMove('BB', 'CW')">Bb CW</button>
      <button onclick="sendMove('DD', 'CW')">Dd CW</button>
    </div>
    <pre id="out">${JSON.stringify(modemRes, null, 2)}</pre>
  </div>

<script>
async function sendMove(face, dir) {
  const res = await fetch('/ROTATE/' + face + '/' + dir + '/AT/SHARD/0041', {
    headers: { 'Accept': 'application/json' }
  });
  const data = await res.json();
  document.getElementById('out').textContent =
    'HTTP ' + res.status + ' ' + res.statusText + '\\n' + JSON.stringify(data, null, 2);
}
</script>
</body>
</html>`;
}

const server = http.createServer(async (req, res) => {
  const url = new URL(req.url || '/', `http://${req.headers.host || 'localhost'}`);
  const pathname = decodeURIComponent(url.pathname);
  const accept = req.headers['accept'] || '';

  // 1. Root index -> HTTP 300 Multiple Choices (matching ESP32 GET /)
  if (pathname === '/') {
    const choices = [
      '300 Multiple Choices',
      'choice /parity',
      'choice /atom/0..f',
      'choice /m/0-128',
      'choice /ROTATE/UU/CW/AT/SHARD/0041',
      '218 This is fine',
    ].join('\n');
    res.writeHead(300, {
      'Content-Type': 'text/plain; charset=utf-8',
      'X-Parity-Departure': '218 This is fine',
    });
    return res.end(choices + '\n');
  }

  // 2. Dual redirect -> HTTP 307 Temporary Redirect for /atom/8..f (a ^ 15)
  const atomMatch = pathname.match(/^\/atom\/([0-9a-fA-F])$/);
  if (atomMatch) {
    const a = parseInt(atomMatch[1], 16);
    if (a >= 8) {
      res.writeHead(307, {
        'Location': `/atom/${(a ^ 15).toString(16)}`,
        'X-Parity-Departure': '218 This is fine',
      });
      return res.end();
    }
  }

  // 3. Any unmapped route becomes the HTTP 404 Chiral Agent Negotiation Organ
  const shard = Number(url.searchParams.get('shard') || 41);
  const naturalCmd = pathname.replace(/^\/+/, '').replace(/\//g, ' ') || 'NULL';

  try {
    const modemRes = await sendModemCommand(naturalCmd, shard);
    const etag = `"${modemRes.modemFrame.slice(0, 8)}"`;

    // HTTP 304 Not Modified if agent already holds matching K16 ETag
    if (req.headers['if-none-match'] === etag) {
      res.writeHead(304, {
        'ETag': etag,
        'X-Parity-Departure': '218 This is fine',
      });
      return res.end();
    }

    const commonHeaders = {
      'ETag': etag,
      'Vary': 'Accept',
      'X-Parity-Modem-Frame': modemRes.modemFrame,
      'X-Parity-Header-BCD': `0x${modemRes.brokerHeaderBCD}`,
      'X-Parity-Canonical': `${modemRes.canonicalCoords[0]},${modemRes.canonicalCoords[1]}`,
      'X-Parity-Port-Pivot': `3221->${modemRes.sourcePort}`,
      'X-Parity-Departure': '218 This is fine',
    };

    // Content negotiation: JSON for agents, plain text for CLI/curl, HTML Dali-Cross for browsers
    if (accept.includes('application/json')) {
      res.writeHead(404, { ...commonHeaders, 'Content-Type': 'application/json' });
      return res.end(JSON.stringify({
        status: 404,
        departure: '218 This is fine',
        negotiated: 'application/json',
        ...modemRes,
      }, null, 2));
    }

    if (accept.includes('text/html')) {
      res.writeHead(404, { ...commonHeaders, 'Content-Type': 'text/html; charset=utf-8' });
      return res.end(render404Html(pathname, modemRes));
    }

    // Default text/plain agent response (curl / UART-style)
    res.writeHead(404, { ...commonHeaders, 'Content-Type': 'text/plain; charset=utf-8' });
    res.end(
      `404 Not Found\n` +
      `modem ${modemRes.modemFrame}\n` +
      `text ${modemRes.demodulatedText}\n` +
      `bcd 0x${modemRes.brokerHeaderBCD}\n` +
      `canon ${modemRes.canonicalCoords[0]} ${modemRes.canonicalCoords[1]}\n` +
      `218 This is fine\n`
    );
  } catch (err) {
    res.writeHead(502, { 'Content-Type': 'application/json' });
    res.end(JSON.stringify({ error: err.message }));
  }
});

server.listen(HTTP_PORT, '127.0.0.1', () => {
  console.log(`HTTP/1.1 404 Content-Negotiating Organ listening on http://127.0.0.1:${HTTP_PORT}`);
});
