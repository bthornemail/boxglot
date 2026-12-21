// modem_36.mjs — Bidirectional Base-36 (/[A-Z0-9]/g, W=36) + K16 (0x1D) Algorithmic Modem
const ALPHABET_36 = '0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZ'; // 36 symbols = W = 36
const BLOCK_B     = [0,1,3,6,9,8,6,3];             // 1/73 period-8 block, sum W = 36
const HINGE_17    = 10000168100000000n;

const rotl16 = (x, n) => ((x << n) | (x >>> (16 - n))) & 0xFFFF;
const rotr16 = (x, n) => rotl16(x, 16 - n);
export const K16 = p => (rotl16(p, 1) ^ rotl16(p, 3) ^ rotr16(p, 2) ^ 0x1D) & 0xFFFF;

export function divmod36(posBig) {
  const orbit  = posBig / 36n;
  const offset = Number(posBig % 36n);
  const step   = Number(posBig % 8n);
  return {
    orbit,
    offset,
    symbol: ALPHABET_36[offset],
    phaseDigit: BLOCK_B[step],
  };
}

export function modulateFrame(text, shardPrefix4 = 41) {
  const clean = text.toUpperCase().replace(/[^A-Z0-9]+/g, '0').replace(/^0+|0+$/g, '');
  let pos = HINGE_17 + BigInt(shardPrefix4 % 10000) * 1000000000000n;
  let foldBits = 0, foldPlace = 0;
  let carrier = '';

  for (let i = 0; i < clean.length; i++) {
    const symVal = BigInt(ALPHABET_36.indexOf(clean[i]));
    const { symbol, phaseDigit } = divmod36(pos + symVal);
    carrier += symbol;

    const word16 = ((Number(symVal) << 8) | (phaseDigit * 17)) & 0xFFFF;
    foldBits ^= word16;
    foldPlace = K16(foldPlace ^ word16);
    pos += BigInt(phaseDigit + 1);
  }

  const hexTag  = foldPlace.toString(16).toUpperCase().padStart(4, '0');
  const hexBits = foldBits.toString(16).toUpperCase().padStart(4, '0');
  return `${hexTag}${hexBits}:${carrier}`;
}

export function demodulateFrame(frameStr, shardPrefix4 = 41) {
  const sepIdx = frameStr.indexOf(':');
  if (sepIdx !== 8) {
    throw new Error('Malformed frame: expected 8-nibble K16 header followed by ":"');
  }

  const expectedHeader = frameStr.slice(0, 8).toUpperCase();
  const carrier = frameStr.slice(9).toUpperCase();

  let pos = HINGE_17 + BigInt(shardPrefix4 % 10000) * 1000000000000n;
  let foldBits = 0, foldPlace = 0;
  let recovered = '';

  for (let i = 0; i < carrier.length; i++) {
    const cIdx = ALPHABET_36.indexOf(carrier[i]);
    if (cIdx < 0) throw new Error(`Invalid base-36 carrier symbol: ${carrier[i]}`);

    // Invert (pos + symVal) mod 36n == cIdx
    const baseMod = Number(pos % 36n);
    const symVal  = ((cIdx - baseMod) % 36 + 36) % 36;
    const phaseDigit = BLOCK_B[Number((pos + BigInt(symVal)) % 8n)];

    recovered += ALPHABET_36[symVal];

    const word16 = ((symVal << 8) | (phaseDigit * 17)) & 0xFFFF;
    foldBits ^= word16;
    foldPlace = K16(foldPlace ^ word16);
    pos += BigInt(phaseDigit + 1);
  }

  const actualHeader =
    foldPlace.toString(16).toUpperCase().padStart(4, '0') +
    foldBits.toString(16).toUpperCase().padStart(4, '0');

  return {
    valid: actualHeader === expectedHeader,
    expectedHeader,
    actualHeader,
    rawBase36: recovered,
    text: recovered.replace(/0+/g, ' '),
    endPos: pos,
  };
}

// Run self-test when executed directly
if (import.meta.url === `file://${process.argv[1]}`) {
  const encoded = modulateFrame('DALI COMPASS ONLINE AT PORT 3221', 41);
  const decoded = demodulateFrame(encoded, 41);
  console.log('Encoded :', encoded);
  console.log('Decoded :', decoded);
}
