// http_404_organ.mjs — HTTP/1.1 Content-Negotiating 404, ISO Multi-Cross & CAS Server
// Run alongside broker_3221.mjs:
//   node broker_3221.mjs &
//   node http_404_organ.mjs
import http from 'node:http';
import { readFileSync } from 'node:fs';
import { execFile } from 'node:child_process';
import { promisify } from 'node:util';
import { sendModemCommand } from './modem_broker_adapter.mjs';

const execFileAsync = promisify(execFile);
const HTTP_PORT = 8080;

function runShell(cmd, args, opts = {}) {
  return new Promise((resolve, reject) => {
    const child = execFile(
      cmd,
      args,
      { maxBuffer: 32 * 1024 * 1024, ...opts },
      (err, stdout, stderr) => {
        if (err) {
          err.stderr = stderr;
          return reject(err);
        }
        resolve({ stdout, stderr });
      }
    );
    if (opts.input !== undefined) {
      child.stdin.end(opts.input);
    }
  });
}

async function renderDotToSvg(dotSource) {
  try {
    const { stdout } = await runShell('neato', ['-Tsvg'], { input: dotSource });
    return { svg: stdout, rendered: true };
  } catch {
    return { svg: null, rendered: false };
  }
}

function render404Html(reqPath, modemRes) {
  return `<!DOCTYPE html>
<html lang="en">
<head>
<meta charset="UTF-8">
<title>404 Not Found — Parity Organ Agent Surface</title>
<style>
  body { font-family: monospace; background: #141418; color: #e8e8ee; padding: 20px; max-width: 820px; margin: auto; }
  h1 { color: #ff6b6b; font-size: 18px; margin-bottom: 4px; }
  .sub { color: #ffd500; font-size: 12px; margin-bottom: 16px; }
  .card { background: #1e1e26; border: 1px solid #333; border-radius: 6px; padding: 12px; margin-bottom: 14px; font-size: 12px; line-height: 1.6; }
  .ok { color: #7ee787; font-weight: bold; }
  .grid { display: grid; grid-template-columns: repeat(6, 1fr); gap: 6px; margin-top: 10px; }
  a { color: #79c0ff; text-decoration: none; }
  a:hover { text-decoration: underline; }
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
    <div><strong>Live ISO Multi-Cross &amp; Atomic CAS Endpoints:</strong></div>
    <div>• <a href="/ISO/A/4/4" target="_blank">/ISO/A/4/4</a> (1 Cross, Prime 23, A4 SVG) | <a href="/ISO/C/4/4" target="_blank">/ISO/C/4/4</a> (2 Crosses, Prime 4567, C4 SVG) | <a href="/ISO/B/4/4" target="_blank">/ISO/B/4/4</a> (4 Crosses, Prime 89, B4 SVG)</div>
    <div>• <a href="/CAS/A/C/4/4" target="_blank">/CAS/A/C/4/4</a> (Atomic A4 → C4 SVG) | <a href="/CAS/A/C/4/4?delta=1" target="_blank">/CAS/A/C/4/4?delta=1</a> (Raw <code>diff -n</code> RCS Delta)</div>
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

  // 1. Root index -> HTTP 300 Multiple Choices
  if (pathname === '/') {
    const choices = [
      '300 Multiple Choices',
      'choice /parity',
      'choice /3D',
      'choice /atom/0..f',
      'choice /ISO/A/4/4',
      'choice /ISO/C/4/4',
      'choice /ISO/B/4/4',
      'choice /CAS/A/C/4/4',
      'choice /CAS/A/C/4/4?delta=1',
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

    // 2b. 3D Algorithmic Instrument: GET /3D or /INSTRUMENT
  if (pathname === '/3D' || pathname === '/INSTRUMENT') {
    try {
      const html = readFileSync('./dali_three_nested.html', 'utf-8');
      res.writeHead(200, {
        'Content-Type': 'text/html; charset=utf-8',
        'X-Parity-Instrument': 'Dali-3D-Unicode18-44.1kHz',
        'X-Parity-Departure': '218 This is fine',
      });
      return res.end(html);
    } catch (err) {
      res.writeHead(404, { 'Content-Type': 'text/plain; charset=utf-8' });
      return res.end('404 dali_three_nested.html not found\n218 This is fine\n');
    }
  }
  // 2c. Gate Proxy/Reflect Claims: GET /GATE or /GATE/wsn
  if (pathname === '/GATE' || pathname === '/GATE/wsn') {
    const isWsn = pathname.endsWith('/wsn') || url.searchParams.get('format') === 'wsn';
    try {
      const { stdout, stderr } = await runShell('node', isWsn ? ['./gate.mjs', 'wsn'] : ['./gate.mjs']);
      res.writeHead(200, {
        'Content-Type': isWsn ? 'text/plain; charset=utf-8' : 'text/vtt; charset=utf-8',
        'X-Parity-Gate-Summary': (stderr || '').trim(),
        'X-Parity-Departure': '218 This is fine',
      });
      return res.end(stdout);
    } catch (err) {
      res.writeHead(422, { 'Content-Type': 'text/plain; charset=utf-8' });
      return res.end(`422 Gate Claim Mismatch:\n${err.stdout || ''}\n${err.stderr || err.message}\n`);
    }
  }

  // 2d. 4-XOR Breadboard Nibble Adder: GET /ADDER/<A:0..15>/<B:0..15>/<CIN:0..1>
  const adderMatch = pathname.match(/^\/ADDER\/(\d+)\/(\d+)(?:\/([01]))?$/);
  if (adderMatch) {
    const a = Number(adderMatch[1]) & 0x0f;
    const b = Number(adderMatch[2]) & 0x0f;
    let carry = Number(adderMatch[3] || 0) & 1;

    // 4-stage XOR ripple-carry breadboard circuit (1 nibble = 4 bits)
    const stages = [];
    let sumNibble = 0;
    for (let bit = 0; bit < 4; bit++) {
      const ai = (a >> bit) & 1;
      const bi = (b >> bit) & 1;
      const p  = ai ^ bi;          // Half-adder XOR gate
      const s  = p ^ carry;        // Full-adder XOR gate (4 XORs across 4 bits!)
      const cout = (ai & bi) | (carry & p);
      stages.push({ bit, a: ai, b: bi, cin: carry, xor_p: p, sum: s, cout });
      sumNibble |= (s << bit);
      carry = cout;
    }

    res.writeHead(200, {
      'Content-Type': 'application/json; charset=utf-8',
      'X-Parity-Nibble-Sum': `0x${sumNibble.toString(16).toUpperCase()}`,
      'X-Parity-Carry-Out': String(carry),
      'X-Parity-Departure': '218 This is fine',
    });
    return res.end(JSON.stringify({
      circuit: '4-XOR Breadboard Ripple-Carry Nibble Adder',
      inputs: { a, b, cin: Number(adderMatch[3] || 0) & 1 },
      outputs: { sum: sumNibble, hex: `0x${sumNibble.toString(16).toUpperCase()}`, cout: carry },
      stages,
    }, null, 2));
  }

  // 3. Live Multi-Cross Generator: GET /ISO/<SERIES>/<ISO_I>/<N>
  const isoMatch = pathname.match(/^\/ISO\/([ACB])\/(\d+)\/(\d+)$/i);
  if (isoMatch) {
    const series = isoMatch[1].toUpperCase();
    const isoI   = Number(isoMatch[2]);
    const nGrid  = Number(isoMatch[3]);
    const base   = Number(url.searchParams.get('base') || 0);
    const mode   = url.searchParams.get('mode') || 'polyglot';
    const head   = (url.searchParams.get('head') || 'B').toUpperCase();

    if (isoI > 10 || nGrid < 1 || nGrid > 16 || base < 0 || base > 255) {
      res.writeHead(416, {
        'Content-Type': 'text/plain; charset=utf-8',
        'X-Parity-Departure': '218 This is fine',
      });
      return res.end('416 Range Not Satisfiable (iso_i: 0..10, N: 1..16, base: 0..255)\n218 This is fine\n');
    }

    try {
      const { stdout: dotOut } = await runShell('bash', [
        './polyglot_iso_apex.sh',
        series,
        String(isoI),
        String(nGrid),
        String(base),
        mode,
        head,
      ]);

      const wantsDot = url.searchParams.get('format') === 'dot' || accept.includes('text/vnd.graphviz');
      if (!wantsDot) {
        const { svg, rendered } = await renderDotToSvg(dotOut);
        if (rendered && svg) {
          res.writeHead(200, {
            'Content-Type': 'image/svg+xml; charset=utf-8',
            'X-Parity-Series': `${series}${isoI}`,
            'X-Parity-Grid-N': String(nGrid),
            'X-Parity-Departure': '218 This is fine',
          });
          return res.end(svg);
        }
      }

      res.writeHead(200, {
        'Content-Type': 'text/vnd.graphviz; charset=utf-8',
        'X-Parity-Series': `${series}${isoI}`,
        'X-Parity-Grid-N': String(nGrid),
        'X-Parity-Departure': '218 This is fine',
      });
      return res.end(dotOut);
    } catch (err) {
      res.writeHead(500, { 'Content-Type': 'text/plain; charset=utf-8' });
      return res.end(`500 Generator Error: ${err.stderr || err.message}\n`);
    }
  }

  // 4. Live Atomic CAS Transition: GET /CAS/<EXP>/<TGT>/<ISO_I>/<N>
  const casMatch = pathname.match(/^\/CAS\/([ACB])\/([ACB])\/(\d+)\/(\d+)$/i);
  if (casMatch) {
    const expSeries = casMatch[1].toUpperCase();
    const tgtSeries = casMatch[2].toUpperCase();
    const isoI      = Number(casMatch[3]);
    const nGrid     = Number(casMatch[4]);
    const base      = Number(url.searchParams.get('base') || 0);
    const mode      = url.searchParams.get('mode') || 'polyglot';
    const head      = (url.searchParams.get('head') || 'B').toUpperCase();
    const emitDelta = url.searchParams.get('delta') === '1' || accept.includes('text/x-rcs');

    if (isoI > 10 || nGrid < 1 || nGrid > 16 || base < 0 || base > 255) {
      res.writeHead(416, {
        'Content-Type': 'text/plain; charset=utf-8',
        'X-Parity-Departure': '218 This is fine',
      });
      return res.end('416 Range Not Satisfiable (iso_i: 0..10, N: 1..16, base: 0..255)\n218 This is fine\n');
    }

    try {
      const args = [
        './cas_patch.sh',
        expSeries,
        tgtSeries,
        String(isoI),
        String(nGrid),
        String(base),
        mode,
        head,
      ];

      // Mode A: Return raw diff -n RCS run-length delta
      if (emitDelta) {
        const { stdout: rcsDelta } = await runShell('bash', args, {
          env: { ...process.env, EMIT_DELTA: '1' },
        });
        res.writeHead(200, {
          'Content-Type': 'text/x-rcs; charset=utf-8',
          'X-Parity-CAS': `${expSeries}${isoI}->${tgtSeries}${isoI}`,
          'X-Parity-Departure': '218 This is fine',
        });
        return res.end(rcsDelta);
      }

      // Mode B: Generate EXP state, commit atomic CAS swap via cas_patch.sh, and render SVG/DOT
      const { stdout: expDot } = await runShell('bash', [
        './polyglot_iso_apex.sh',
        expSeries,
        String(isoI),
        String(nGrid),
        String(base),
        mode,
        head,
      ]);

      const { stdout: patchedDot, stderr: casLog } = await runShell('bash', args, {
        input: expDot,
      });
      const statusLine = (casLog || '').trim().replace(/\r?\n/g, ' | ');

      const wantsDot = url.searchParams.get('format') === 'dot' || accept.includes('text/vnd.graphviz');
      if (!wantsDot) {
const { svg, rendered } = await renderDotToSvg(patchedDot);
if (rendered && svg) {
res.writeHead(200, {
'Content-Type': 'image/svg+xml; charset=utf-8',
'X-Parity-CAS-Status': statusLine || 'OK',
'X-Parity-Departure': '218 This is fine',
});
return res.end(svg);
}
}
res.writeHead(200, {
'Content-Type': 'text/vnd.graphviz; charset=utf-8',
'X-Parity-CAS-Status': statusLine || 'OK',
'X-Parity-Departure': '218 This is fine',
});
return res.end(patchedDot);
} catch (err) {
res.writeHead(409, {
'Content-Type': 'text/plain; charset=utf-8',
'X-Parity-Departure': '218 This is fine',
});
return res.end("409 Conflict (CAS Aborted): ${err.stderr || err.message}\n218 This is fine\n)");
}
}
// 5. Any unmapped route -> HTTP 404 Chiral Agent Negotiation Organ
const shard = Number(url.searchParams.get('shard') || 41);
const naturalCmd = pathname.replace(/^\/\+/, '').replace(/\//g, ' ') || 'NULL';
try {
const modemRes = await sendModemCommand(naturalCmd, shard);
const etag = "${modemRes.modemFrame.slice(0, 8)}";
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
'X-Parity-Header-BCD': "0x${modemRes.brokerHeaderBCD}",
'X-Parity-Canonical': "${modemRes.canonicalCoords[0]},${modemRes.canonicalCoords[1]}",
'X-Parity-Port-Pivot': "3221->${modemRes.sourcePort}",
'X-Parity-Departure': '218 This is fine',
};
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
console.log(`HTTP/1.1 404 + ISO/CAS Organ listening on http://127.0.0.1:${HTTP_PORT}`);
});