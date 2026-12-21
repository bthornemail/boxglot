// modem_broker_adapter.mjs — Standalone Base-36 Modem <-> broker_3221.mjs Adapter
// Usage:
//   Terminal 1: node broker_3221.mjs
//   Terminal 2: node modem_broker_adapter.mjs "ROTATE UU CW AT SHARD 0041"
import dgram from 'node:dgram';
import { modulateFrame, demodulateFrame, K16 } from './modem_36.mjs';

const BROKER_HOST = '127.0.0.1';
const BROKER_READ_PORT  = 3221; // Octal ingress on broker_3221.mjs
const BROKER_WRITE_PORT = 1681; // Nibble egress from broker_3221.mjs

export function sendModemCommand(naturalText, shardPrefix4 = 41) {
  return new Promise((resolve, reject) => {
    // 1. Modulate natural language into K16-framed base-36 carrier
    const frame = modulateFrame(naturalText, shardPrefix4);
    const check = demodulateFrame(frame, shardPrefix4);
    if (!check.valid) return reject(new Error('Local K16 self-check failed'));

    const foldPlace = parseInt(frame.slice(0, 4), 16);
    const foldBits  = parseInt(frame.slice(4, 8), 16);

    // 2. Pack 28-byte wire frame for broker_3221.mjs:
    //    [8B BCD header: <shardPrefix4> 1680 99999999] [2B x=foldPlace] [2B y=foldBits] ...
    const shardStr = String(shardPrefix4 % 10000).padStart(4, '0');
    const bcdInit  = BigInt(`0x${shardStr}168099999999`);

    const pkt = Buffer.alloc(28);
    pkt.writeBigUInt64BE(bcdInit, 0);
    pkt.writeUInt16BE(foldPlace, 8);
    pkt.writeUInt16BE(foldBits, 10);

    const client = dgram.createSocket('udp4');
    const timer = setTimeout(() => {
      client.close();
      reject(new Error(`Timeout waiting for broker_3221.mjs reply from port ${BROKER_WRITE_PORT}`));
    }, 1500);

    client.on('message', (reply, rinfo) => {
      clearTimeout(timer);
      if (reply.length < 28) {
        client.close();
        return reject(new Error('Short reply from broker'));
      }

      const outBcd   = reply.readBigUInt64BE(0).toString(16).padStart(16, '0');
      const cx       = reply.readUInt16BE(8);
      const cy       = reply.readUInt16BE(10);
      const qCanon   = reply.readBigUInt64BE(12);
      const rBits    = reply.readUInt16BE(24);
      const rPlace   = reply.readUInt16BE(26);

      // Verify K16 (0x1D) fold on the broker's reflected 24-byte body
      let vBits = 0, vPlace = 0;
      for (let i = 0; i < 24; i += 2) {
        const w = reply.readUInt16BE(i);
        vBits ^= w;
        vPlace = K16(vPlace ^ w);
      }

      client.close();
      resolve({
        modemFrame: frame,
        demodulatedText: check.text,
        sourcePort: rinfo.port, // Confirms 1681 (41^2) port pivot
        brokerHeaderBCD: outBcd,
        canonicalCoords: [cx, cy],
        qCanon: qCanon.toString(),
        k16Verified: vBits === rBits && vPlace === rPlace,
      });
    });

    // Bind ephemeral client port and send to broker_3221.mjs on UDP 3221
    client.bind(0, () => {
      client.send(pkt, BROKER_READ_PORT, BROKER_HOST);
    });
  });
}

// CLI entrypoint
if (import.meta.url === `file://${process.argv[1]}`) {
  const msg = process.argv[2] || 'DALI COMPASS ONLINE AT PORT 3221';
  const shard = Number(process.argv[3] || 41);

  sendModemCommand(msg, shard)
    .then(res => console.log('[ADAPTER OK]', JSON.stringify(res, null, 2)))
    .catch(err => {
      console.error('[ADAPTER ERR]', err.message);
      process.exit(1);
    });
}
