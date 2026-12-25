export const clamp = (v, a, b) => Math.min(b, Math.max(a, v))
export const mix = (a, b, t) => a + (b - a) * t
export const ease = (t) => t * t * (3 - 2 * t)
export const calm = matchMedia('(prefers-reduced-motion:reduce)')
export const INK = '#1e2b3a' // the ink colour of the badge drawings
export const load = (src) => new Promise((ok) => { const i = new Image(); i.onload = () => ok(i); i.onerror = () => ok(null); i.src = src })
export const tone = (n) => getComputedStyle(document.documentElement).getPropertyValue(n).trim()
// Random numbers that come out the same every time, so the drawing does not jump about
export const seeded = (s) => () => { s = (s + 0x6d2b79f5) | 0; let t = Math.imul(s ^ (s >>> 15), 1 | s); t = (t + Math.imul(t ^ (t >>> 7), 61 | t)) ^ t; return ((t ^ (t >>> 14)) >>> 0) / 4294967296 }
// A canvas that follows the size of its box, and a loop that stops when nothing moves
export function board(stage, { size, step, draw }) {
  const cv = stage.querySelector('canvas'), g = cv.getContext('2d'), b = { cv, g, W: 0, H: 0, k: 1 }
  let raf = 0, last = 0
  const paint = () => { g.setTransform(b.k, 0, 0, b.k, 0, 0); g.clearRect(0, 0, b.W, b.H); draw(b) }
  const tick = (now) => { const dt = Math.min(.034, (now - last) / 1000 || .016); last = now; const busy = step(dt, now, b); paint(); raf = busy ? requestAnimationFrame(tick) : 0 }
  b.wake = () => { if (!raf && b.W) { last = performance.now(); raf = requestAnimationFrame(tick) } }
  b.paint = () => { if (b.W) paint() }
  b.at = (e) => { const r = cv.getBoundingClientRect(); return { x: e.clientX - r.left, y: e.clientY - r.top } }
  new ResizeObserver(() => {
    if (!stage.clientWidth) return
    b.W = stage.clientWidth; b.H = stage.clientHeight; b.k = Math.min(2, devicePixelRatio || 1); cv.width = Math.round(b.W * b.k); cv.height = Math.round(b.H * b.k)
    size(b); paint(); b.wake()
  }).observe(stage)
  addEventListener('dye', () => b.wake())
  return b
}
// Coloured pencil, as on the badges: white, a light wash, slanted strokes, then the ink line
export function crayon(g, shape, colour, [x0, y0, x1, y1], { gap = 5.5, line = 2.6, lean = .62, jig = () => 0, wash = '80' } = {}) {
  const p = new Path2D(); shape(p); const h = y1 - y0
  g.save(); g.fillStyle = '#fff'; g.fill(p); g.clip(p); g.fillStyle = colour + wash; g.fillRect(x0, y0, x1 - x0, h)
  g.strokeStyle = colour; g.lineWidth = 2.1; g.lineCap = 'round'; g.beginPath(); for (let x = x0 - h * lean; x < x1; x += gap) { g.moveTo(x + jig(), y1); g.lineTo(x + h * lean + jig(), y0) } g.stroke(); g.restore()
  if (line) { g.strokeStyle = INK; g.lineWidth = line; g.lineJoin = g.lineCap = 'round'; g.stroke(p) }
}
