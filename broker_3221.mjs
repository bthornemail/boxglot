// broker_3221.mjs — Zero-dependency Shard + Fiber Proxy Broker (Node.js)
// Run: node broker_3221.mjs
import dgram from 'node:dgram';

const HINGE_RESET_N1 = 10000168099999999n; // Hardware-style n-1 reset state
const HINGE_ACTIVE   = 10000168100000000n; // Active base after +1 carry
const PREFIX_STRIDE  = 1000000000000n;     // 10^12 (separates -4 prefix from +12 fiber)
const BLOCK_B        = [0,1,3,6,9,8,6,3]; // 1/73 period-8 block, W = 36

const rotl16 = (x, n) => ((x << n) | (x >>> (16 - n))) & 0xFFFF;
const K16 = p => (rotl16(p, 1) ^ rotl16(p, 3) ^ rotl16(p, 2) ^ 0x1D) & 0xFFFF;

// Local sheaf/shard map: key = 4-digit prefix (0000..9999), value = 12-digit fiber state
const shards = new Map();

function stepShard(prefix4, x, y) {
  const key = String(prefix4 % 10000).padStart(4, '0');
  // Cold-start loads from n-1 reset boundary and carries +1 into active hinge
  let state17 = shards.get(key) ?? (HINGE_RESET_N1 + BigInt(prefix4 % 10000) * PREFIX_STRIDE);
  if ((state17 % PREFIX_STRIDE) === 168099999999n) {
    state17 += 1n; // Atomic n-1 -> n reset carry (80 -> 81)
  }

  // Idempotent chiral canonicalization (x >= y)
  const [cx, cy] = x < y ? [y, x] : [x, y];
  const qCanon = BigInt(23 * cx * cx + 4567 * cx * cy + 89 * cy * cy);

  // Advance fiber offset by next B[step % 8] weight
  const pos = Number(state17 % 100000000n);
  const nextState17 = state17 + BigInt(BLOCK_B[pos % 8] + 1);
  shards.set(key, nextState17);

  return {
    shardKey: key,
    bcd64: BigInt('0x' + nextState17.toString().slice(1).padStart(16, '0')),
    cx,
    cy,
    qCanon,
    orbit: Math.floor(pos / 36),
    offset: pos % 36,
  };
}

const rxRead  = dgram.createSocket('udp4'); // Port 3221: octal-read ingress
const txWrite = dgram.createSocket('udp4'); // Port 1681: nibble-write egress

rxRead.on('message', (msg, rinfo) => {
  if (msg.length < 28) return;

  const inHeader = msg.readBigUInt64BE(0);
  const x = msg.readUInt16BE(8);
  const y = msg.readUInt16BE(10);

  // Extract upper 4 BCD nibbles (0000..9999) as the -4 shard selector
  const prefix4 = parseInt(inHeader.toString(16).padStart(16, '0').slice(0, 4), 10) || 0;
  const res = stepShard(prefix4, x, y);

  // Pack 24-byte canonical body + 4-byte K16 (0x1D) zipper fold
  const out = Buffer.alloc(28);
  out.writeBigUInt64BE(res.bcd64, 0);
  out.writeUInt16BE(res.cx, 8);
  out.writeUInt16BE(res.cy, 10);
  out.writeBigUInt64BE(res.qCanon, 12);
  out.writeUInt32BE(0x00010069, 20); // ESP32 seed-60 invariant state_word

  let fBits = 0, fPlace = 0;
  for (let i = 0; i < 24; i += 2) {
    const w = out.readUInt16BE(i);
    fBits ^= w;
    fPlace = K16(fPlace ^ w);
  }
  out.writeUInt16BE(fBits, 24);
  out.writeUInt16BE(fPlace, 26);

  // Pivot egress from port 1681 (41^2) back to sender
  txWrite.send(out, rinfo.port, rinfo.address);
  console.log(
    `[SHARD ${res.shardKey}] (${x},${y})->(${res.cx},${res.cy}) | ` +
    `orbit=${res.orbit} off=${res.offset} | BCD=0x${res.bcd64.toString(16).padStart(16, '0')} | ` +
    `fold=${fBits.toString(16).padStart(4, '0')}:${fPlace.toString(16).padStart(4, '0')}`
  );
});

txWrite.bind(1681, () => {
  rxRead.bind(3221, () => {
    console.log('Proxy Broker active: ingress UDP 3221 (octal) -> egress UDP 1681 (41^2 BCD)');
  });
});
