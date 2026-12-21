// modem_36.mjs — In-Stream Base-36 (/[A-Z0-9]/g, W=36) + K16 (0x1D) Algorithmic Modem
const ALPHABET_36 = '0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZ'; // Exact 36-char /[A-Z0-9]/ set
const BLOCK_B     = [0,1,3,6,9,8,6,3];             // 1/73 period-8 block, sum W = 36
const HINGE_17    = 10000168100000000n;

const rotl16 = (x, n) => ((x << n) | (x >>> (16 - n))) & 0xFFFF;
const rotr16 = (x, n) => rotl16(x, 16 - n);
const K16    = p => (rotl16(p, 1) ^ rotl16(p, 3) ^ rotr16(p, 2) ^ 0x1D) & 0xFFFF;

// BigInt Euclidean divmod(pos, 36n) -> { orbit, offset, symbol, phaseDigit }
export function divmod36(posBig) {
  const orbit  = posBig / 36n;
  const offset = Number(posBig % 36n); // 0..35 -> maps 1-to-1 to /[0-9A-Z]/
  const step   = Number(posBig % 8n);
  return {
    orbit,
    offset,
    symbol: ALPHABET_36[offset],
    phaseDigit: BLOCK_B[step],
  };
}

// Encode natural language text into multiplexed [4-nibble K16 header + base-36 carrier stream]
export function modulateFrame(text, shardPrefix4 = 41) {
  // Normalize natural language to strict /[A-Z0-9]/g stream (spaces -> '0' separator)
  const clean = text.toUpperCase().replace(/[^A-Z0-9]+/g, '0').replace(/^0+|0+$/g, '');
  let pos = HINGE_17 + BigInt(shardPrefix4 % 10000) * 1000000000000n;
  let foldBits = 0, foldPlace = 0;
  let carrier = '';

  for (let i = 0; i < clean.length; i++) {
    const symVal = BigInt(ALPHABET_36.indexOf(clean[i]));
    // Advance pos by weight step + symbol offset, then project via divmod(pos, 36n)
    const { symbol, phaseDigit } = divmod36(pos + symVal);
    carrier += symbol;

    // Pairwise 4-nibble (16-bit) K16 zipper fold
    const word16 = ((Number(symVal) << 8) | (phaseDigit * 17)) & 0xFFFF;
    foldBits ^= word16;
    foldPlace = K16(foldPlace ^ word16);
    pos += BigInt(phaseDigit + 1);
  }

  // 4-nibble hex frame header + base-36 carrier payload
  const hexTag = foldPlace.toString(16).toUpperCase().padStart(4, '0');
  const hexBits = foldBits.toString(16).toUpperCase().padStart(4, '0');
  return `${hexTag}${hexBits}:${carrier}`;
}

// --- Quick Demo ---
const frame = modulateFrame('DALI COMPASS ONLINE AT PORT 3221', 41);
console.log('Multiplexed Frame:', frame);
