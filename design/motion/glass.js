// What keeps you full. Two hourglasses turn together, and what is inside decides how fast each one runs.
import { board, calm, clamp, crayon, mix, seeded, INK } from './util.js'

const KINDS = [
  { name: ['A glass', 'of juice'], neck: .215, thick: 0, cols: ['#ee9544', '#f3b04f', '#ee9544'] },
  { name: ['Eggs on whole', 'grain toast'], neck: .118, thick: 9, cols: ['#f0c64a', '#a87650', '#fdfbf4', '#d8ab6b', '#f0c64a'] },
]
const N = 24, R = .076, B = .6

export function glass(stage) {
  let A = 100, th = 0, to = 0, vt = 0, held = null, W = 0, H = 0, wash = null, t0 = 0
  const width = (y, n) => { const u = Math.min(1, Math.abs(y) / .8), e = u * u * (3 - 2 * u); return n + (B - n) * e }
  const g2 = KINDS.map((k, i) => { const r = seeded(20 + i); return { ...k, balls: Array.from({ length: N }, (_, j) => ({ x: (r() - .5) * .5, y: .3 + r() * .5, vx: 0, vy: 0, c: k.cols[j % k.cols.length], a: r() * 6 })) } })
  const art = {}

  function size(b) {
    W = b.W; H = b.H; A = Math.min(H * .36, W * .236); const k = b.k, q = A * R
    for (const c of new Set(KINDS.flatMap((o) => o.cols))) { const m = document.createElement('canvas'); m.width = m.height = Math.ceil(q * 2.5 * k); const g = m.getContext('2d'); g.translate(m.width / 2, m.height / 2); g.scale(k, k); crayon(g, (p) => p.ellipse(0, 0, q, q * .93, .4, 0, 7), c, [-q, -q, q, q], { gap: q * .34, line: Math.max(1.8, q * .17) }); art[c] = m }
    wash = document.createElement('canvas'); wash.width = W * k; wash.height = H * k; const g = wash.getContext('2d'); g.scale(k, k); g.strokeStyle = '#f2b9b0'; g.lineWidth = 7; g.lineCap = 'round'; const z = seeded(9); g.beginPath(); for (let x = -H; x < W + H; x += 15) { g.moveTo(x + z() * 6, H + 9); g.lineTo(x + H * .62 + z() * 6, -9) } g.stroke()
  }
  const outline = (g, n) => { g.beginPath(); for (let i = -20; i <= 20; i++) { const y = i / 20 * .86; g.lineTo(width(y, n) * A, y * A) } for (let i = 20; i >= -20; i--) { const y = i / 20 * .86; g.lineTo(-width(y, n) * A, y * A) } g.closePath() }

  function draw({ g, k }) {
    if (!wash) return
    g.drawImage(wash, 0, 0, W, H)
    g2.forEach((o, i) => {
      const cx = W * (i ? .745 : .255), cy = H * .445
      g.save(); g.translate(cx, cy); g.rotate(th); g.lineJoin = g.lineCap = 'round'
      g.fillStyle = 'rgba(255,253,248,.93)'; outline(g, o.neck); g.fill()
      for (const p of o.balls) { const m = art[p.c], z = m.width / k; g.save(); g.translate(p.x * A, p.y * A); g.rotate(p.a); g.drawImage(m, -z / 2, -z / 2, z, z); g.restore() }
      g.strokeStyle = INK; g.lineWidth = 3.4; outline(g, o.neck); g.stroke()
      g.strokeStyle = 'rgba(38,43,58,.25)'; g.lineWidth = 3; g.beginPath(); g.arc(-A * .16, -A * .58, A * .27, 2.7, 3.7); g.stroke()
      const rnd = seeded(2), jig = () => rnd() * 1.5
      for (const s of [-1, 1]) { crayon(g, (p) => p.roundRect(-A * .72, s * A * .94 - A * .085, A * 1.44, A * .17, 5), '#a87650', [-A * .72, s * A * .94 - A * .085, A * .72, s * A * .94 + A * .085], { jig, line: 3.2 }) }
      g.restore()
      g.fillStyle = INK; g.textAlign = 'center'; g.textBaseline = 'alphabetic'; const f = clamp(W * .036, 15, 19); g.font = `600 ${f}px Literata, Georgia, serif`; o.name.forEach((x, j) => g.fillText(x, cx, H - f * (2.25 - j * 1.25)))
    })
  }
  function step(dt) {
    const old = th
    if (held) th = mix(th, held.th, 1 - Math.exp(-dt * 24))
    else { vt += ((to - th) * 42 - vt * 9) * dt; th += vt * dt; if (calm.matches) { th = to; vt = 0 } }
    const n = 6, d = dt / n, gx = Math.sin(th) * 3.4, gy = Math.cos(th) * 3.4; let move = Math.abs(th - old) > .0004 ? 1 : 0
    // The narrow one jams, so let one ball through every so often
    const dir = Math.cos(th) > 0 ? 1 : -1, upright = Math.abs(Math.cos(th)) > .8
    for (const o of g2) if (o.thick) {
      const up = o.balls.filter((p) => p.y * dir < -.02)
      if (o.pass && (o.pass.y * dir > .2 || !upright)) o.pass = null
      if (up.length && upright) { t0 = 0; move = 1; o.wait = (o.wait || 0) + dt; if (!o.pass && o.wait > .4) { o.pass = up.sort((a, c) => c.y * dir - a.y * dir)[0]; o.wait = 0 } }
    }
    for (const o of g2) for (let s = 0; s < n; s++) {
      for (const p of o.balls) {
        p.vx += gx * d; p.vy += gy * d
        if (p === o.pass) p.vx -= p.x * 60 * d
        if (o.thick) { const c = Math.exp(-((p.y / .2) ** 2)); p.vx *= Math.exp(-d * o.thick * c); p.vy *= Math.exp(-d * o.thick * c * 1.9); if (Math.abs(p.y) < .22) p.vx += (Math.random() - .5) * 9 * d }
        p.ox = p.x; p.oy = p.y; p.x += p.vx * d; p.y += p.vy * d
      }
      for (let it = 0; it < 3; it++) {
        for (let i = 0; i < N; i++) for (let j = i + 1; j < N; j++) { const a = o.balls[i], c = o.balls[j]; if (a === o.pass || c === o.pass) continue; const x = c.x - a.x, y = c.y - a.y, q = x * x + y * y; if (q < 4 * R * R && q > 1e-9) { const l = Math.sqrt(q), e = (2 * R - l) / 2 / l; a.x -= x * e; a.y -= y * e; c.x += x * e; c.y += y * e } }
        for (const p of o.balls) {
          const w = width(p.y, o.neck), m = (width(p.y + .01, o.neck) - width(p.y - .01, o.neck)) / .02, l = Math.hypot(1, m), q = (w - Math.abs(p.x)) / l
          if (q < R) { const e = (R - q) / l; p.x -= Math.sign(p.x || 1) * e; p.y += m * e }
          p.y = clamp(p.y, -.86 + R, .86 - R)
        }
      }
      for (const p of o.balls) { p.vx = (p.x - p.ox) / d * .996; p.vy = (p.y - p.oy) / d * .996; const v = Math.hypot(p.vx, p.vy); if (v > 4) { p.vx *= 4 / v; p.vy *= 4 / v } p.a += (p.vx * Math.cos(th) - p.vy * Math.sin(th)) * d / R * .5; if (v > .05) move = 1 }
    }
    t0 = move ? 0 : t0 + dt
    return !!held || t0 < .6
  }
  const b = board(stage, { size, step, draw })
  const turn = () => { to = Math.round(to / Math.PI) * Math.PI + Math.PI; t0 = 0; b.wake() }
  const ang = (q) => { const cx = W * (q.x > W / 2 ? .745 : .255); return Math.atan2(q.y - H * .445, q.x - cx) }
  stage.addEventListener('pointerdown', (e) => { if (e.button) return; const q = b.at(e); held = { th, a: ang(q), side: q.x > W / 2, gone: 0 }; stage.setPointerCapture(e.pointerId); b.wake() })
  stage.addEventListener('pointermove', (e) => { if (!held) return; const q = b.at(e), cx = W * (held.side ? .745 : .255), a = Math.atan2(q.y - H * .445, q.x - cx); let d = a - held.a; d -= Math.round(d / 6.2832) * 6.2832; held.a = a; held.th += d; held.gone += Math.abs(d); t0 = 0; b.wake() })
  const drop = (e) => { if (!held) return; const h = held; held = null; if (h.gone < .06 && e.type === 'pointerup') return turn(); to = Math.round(h.th / Math.PI) * Math.PI; vt = 0; b.wake() }
  stage.addEventListener('pointerup', drop); stage.addEventListener('pointercancel', drop)
  stage.addEventListener('keydown', (e) => { if (e.key !== 'Enter' && e.key !== ' ') return; e.preventDefault(); turn() })
  return { turn, low: () => g2.map((o) => o.balls.filter((p) => (p.y * Math.cos(th) + 0) > 0).length) }
}
