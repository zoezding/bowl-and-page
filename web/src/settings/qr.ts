/*
  The QR code with a link to our bot. A library can draw any QR code there is. Ours is always the same size, so it
  takes less than a page: version 4 with error correction L, for up to 78 letters. Our longest link has 68, because
  Telegram gives a bot a name of at most 32.

  How such a code is made: https://en.wikipedia.org/wiki/QR_code#Design
*/

/** How many squares it is wide and high. */
export const SIZE = 33;
const WORDS = 80;
const CHECK_WORDS = 20;

/** Row by row, true where it is dark. */
export function qr(text: string): boolean[][] {
  const squares = Array.from({ length: SIZE }, () => new Array<boolean | undefined>(SIZE).fill(undefined));
  const put = (x: number, y: number, isDark: boolean) => {
    if (x >= 0 && y >= 0 && x < SIZE && y < SIZE) squares[y]![x] = isDark;
  };
  /** Dark and light rings around a point. */
  const rings = (x: number, y: number, size: number, isDark: (ring: number) => boolean) => {
    for (let dy = -size; dy <= size; dy++)
      for (let dx = -size; dx <= size; dx++) put(x + dx, y + dy, isDark(Math.max(Math.abs(dx), Math.abs(dy))));
  };

  // What a camera looks for: a dotted line each way, three big squares, and a small one.
  for (let i = 0; i < SIZE; i++) for (const [x, y] of [[i, 6], [6, i]] as const) put(x, y, i % 2 === 0);
  for (const [x, y] of [[3, 3], [SIZE - 4, 3], [3, SIZE - 4]] as const) rings(x, y, 4, (ring) => ring !== 2 && ring !== 4);
  rings(SIZE - 7, SIZE - 7, 2, (ring) => ring !== 1);

  // Twice: that the correction is L, and that the pattern below is the first of eight.
  const across = [0, 1, 2, 3, 4, 5, 7, 8, 8, 8, 8, 8, 8, 8, 8];
  [...bits(0b111011111000100, 15)].forEach((bit, i) => {
    put(across[i]!, across[14 - i]!, bit);
    if (i < 7) put(8, SIZE - 1 - i, bit);
    else put(SIZE - 15 + i, 8, bit);
  });
  put(8, SIZE - 8, true);

  // The rest in columns of two, from right to left, up and down in turn. The pattern keeps large areas from
  // being all dark or all light.
  const rest = bitsOf(text);
  for (let right = SIZE - 1, isUp = true; right > 0; right -= 2, isUp = !isUp) {
    if (right === 6) right--;
    for (let i = 0; i < SIZE; i++) {
      const y = isUp ? SIZE - 1 - i : i;
      for (const x of [right, right - 1]) {
        if (squares[y]![x] === undefined) put(x, y, (rest.next().value ?? false) !== ((x + y) % 2 === 0));
      }
    }
  }
  return squares as boolean[][];
}

function* bits(number: number, count: number) {
  for (let i = count - 1; i >= 0; i--) yield ((number >> i) & 1) === 1;
}

/** The text, and what a camera corrects its mistakes with. */
function* bitsOf(text: string) {
  const letters = new TextEncoder().encode(text);
  if (letters.length > WORDS - 2) throw new RangeError("Too long for our QR code");
  // Four bits say that letters follow, and eight how many. So each letter is shared by two words.
  const halves = [4, letters.length >> 4, letters.length & 15, ...[...letters].flatMap((l) => [l >> 4, l & 15]), 0];
  const words: number[] = [];
  for (let i = 0; i < halves.length; i += 2) words.push((halves[i]! << 4) | halves[i + 1]!);
  for (let i = 0; words.length < WORDS; i++) words.push(i % 2 ? 0x11 : 0xec);
  for (const word of [...words, ...checkWords(words)]) yield* bits(word, 8);
}

/** Reed and Solomon's way: what is left after dividing the words by a fixed polynomial. */
function checkWords(words: number[]) {
  let divisor = [1];
  for (let i = 0, root = 1; i < CHECK_WORDS; i++, root = times(root, 2)) {
    divisor = [...divisor, 0].map((factor, j) => factor ^ times(divisor[j - 1] ?? 0, root));
  }
  const left = [...words, ...new Array<number>(CHECK_WORDS).fill(0)];
  words.forEach((_, i) => {
    const factor = left[i]!;
    divisor.forEach((by, j) => (left[i + j]! ^= times(by, factor)));
  });
  return left.slice(WORDS);
}

/** In the field of 256 numbers that QR codes use. */
function times(a: number, b: number) {
  let product = 0;
  for (; b; b >>= 1, a = (a << 1) ^ (a & 128 ? 0x11d : 0)) if (b & 1) product ^= a;
  return product;
}
