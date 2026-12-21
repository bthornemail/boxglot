import assert from 'node:assert/strict';

export function resolveMagnitudeRollover(directiveIndex9 = 7) {
  // Pre-rollover saturated wings: 10^4 - 1 | 41^2 - 1 | 10^8 - 1
  const leftWingPre  = 10n ** 4n - 1n;   // 9999 (4 digits)
  const hingePre     = 41n ** 2n - 1n;   // 1680
  const rightWingPre = 10n ** 8n - 1n;   // 99999999 (8 digits)

  // Simultaneous magnitude shifts (not flat scalar addition)
  const leftWingPost  = leftWingPre + 1n;                  // 10000 (jumps 4 -> 5 digits: 10^4)
  const hingePost     = hingePre + 1n;                     // 1681  (41^2 invariant center)
  const rightWingPost = (rightWingPre + 1n) % (10n ** 8n); // 00000000 (wraps 10^8 magnitude)

  const preStr  = `${leftWingPre}${hingePre}${rightWingPre}`;
  const postStr = `${leftWingPost}${hingePost}${rightWingPost.toString().padStart(8, '0')}`;

  assert.equal(preStr,  '9999168099999999');
  assert.equal(postStr, '10000168100000000');
  assert.equal(BigInt(postStr), 10000168100000000n);

  const magnitudes = {
    'n-2': '10^2 (16 | 81 split & "11" wire tile)',
    'n-1': '10^4 - 1 -> 10^4 (9999 -> 10000 left magnitude jump)',
    'n':   '41^2 (1681 invariant center hinge)',
    'n+1': '10^8 (00000000 right magnitude reset)',
    'n+2': '10^16 (10000168100000000n 17-digit envelope)',
  };

  const directives = [
    'How Often', 'How Many', 'Which',
    'Who', 'What', 'When',
    'Where', 'Why', 'How'
  ];

  return {
    preStr,
    postStr,
    magnitudes,
    activeQuestion: directives[((directiveIndex9 % 9) + 9) % 9],
    john1Span: {
      center_c: ['Word', 'God'],
      radius_r: ['Is', 'Of', 'Was'],
      pole_left: 'c - r (0x80 / Pre-manifest)',
      pole_right: 'c + r (0x81 / Manifest)',
    }
  };
}

export function compilePunchCardCube(N = 3, folded = true) {
  const ruler = '0@P`p/?O_o"3DUfw!';
  const faces = ['U', 'L', 'F', 'R', 'B', 'D'];
  const deck = {};

  for (let f = 0; f < faces.length; f++) {
    const rows = [];
    for (let r = 0; r < N; r++) {
      let rowStr = '';
      const holeCol = (r + f) % N;
      for (let c = 0; c < N; c++) {
        rowStr += (c === holeCol) ? 'o' : ruler[(f * N + r + c) % ruler.length];
      }
      rows.push(rowStr);
    }
    deck[faces[f]] = rows;
  }

  const revRows = (rows) => rows.map((line) => [...line].reverse().join(''));
  const tacRows = (rows) => [...rows].reverse();

  const totalHoles = 6 * N;
  const betti = folded
    ? { b0: 1, b1: totalHoles, b2: 1, schlafli: '{4,3} -> {4,3,3} (4D Hyper-Node S^4)' }
    : { b0: 1, b1: totalHoles, b2: 0, schlafli: '{4,4} Planar Tiling Net' };

  return {
    dimension: `${N}x${N}x${N} (${N} holes/face)`,
    betti,
    deck,
    symmetries: {
      horiz_rev_F: revRows(deck.F),
      vert_tac_F:  tacRows(deck.F),
    }
  };
}

if (import.meta.url === `file://${process.argv[1]}`) {
  console.log('=== SIMULTANEOUS MAGNITUDE ROLLOVER ===');
  console.log(resolveMagnitudeRollover(7));
  console.log('=== PUNCH-CARD SCHLÄFLI RESOLUTION (N=3) ===');
  console.log(compilePunchCardCube(3, true));
}
