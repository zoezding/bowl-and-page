// Vitamin C helps iron. The cart of iron has no wheels. Fit two orange slices and it rolls off by itself.
import { board, calm, clamp, crayon, mix, seeded, INK } from './util.js'

export function cart(stage, say) {
  const orange = document.createElement('canvas')
  let r = 30, L = 120, s = 0, vs = 0, tilt = [0, 0], wheels = [], held = null, W = 0, H = 0, wash = null, told = -1
  // One pencil line: high at both ends, with a small bump in the middle
  const bump = (u, at, wide, high) => high * Math.exp(-(((u - at) / wide) ** 2))
  const ground = (x) => { const u = x / W; return H * (.76 - bump(u, .1, .26, .26) - bump(u, -.06, .07, .3) - bump(u, .54, .07, .045) - bump(u, 1.08, .12, .5)) }
  const slope = (x) => (ground(x + 2) - ground(x - 2)) / 4

  function size(b) {
    const u = W ? s / W : .27, w = wheels.map((o) => ({ ...o, u: o.x / (W || 1) })); W = b.W; H = b.H; r = clamp(H * .082, 24, 38); L = r * 3.7; s = u * W
    wheels = w.length ? w.map((o) => ({ ...o, x: o.u * W })) : [.6, .8].map((x) => ({ x: x * W, y: H * .3, vx: 0, vy: 0, a: x * 9, on: -1 }))
    const k = b.k, R = r * k; orange.width = orange.height = Math.ceil(R * 2.3); const g = orange.getContext('2d'), rnd = seeded(8), c = orange.width / 2; g.translate(c, c)
    crayon(g, (p) => p.arc(0, 0, R, 0, 7), '#ee9544', [-R, -R, R, R], { gap: R * .15, line: R * .11, jig: () => rnd() * 2 })
    g.fillStyle = '#fffdf8'; g.beginPath(); g.arc(0, 0, R * .8, 0, 7); g.fill()
    for (let i = 0; i < 8; i++) { g.save(); g.rotate(i * Math.PI / 4); crayon(g, (p) => { p.moveTo(R * .16, 0); p.lineTo(R * .66, -R * .2); p.quadraticCurveTo(R * .78, 0, R * .66, R * .2); p.closePath() }, '#f3c64f', [0, -R * .3, R * .8, R * .3], { gap: R * .11, line: R * .06 }); g.restore() }
    wash = document.createElement('canvas'); wash.width = b.W * k; wash.height = b.H * k; const q = wash.getContext('2d'); q.scale(k, k); q.strokeStyle = '#cdc2e8'; q.lineWidth = 7; q.lineCap = 'round'; const z = seeded(3); q.beginPath(); for (let x = -H; x < W + H; x += 15) { q.moveTo(x + z() * 6, H + 9); q.lineTo(x + H * .62 + z() * 6, -9) } q.stroke()
  }
  const count = () => wheels.filter((o) => o.on >= 0).length
  const axle = (i) => { const x = s + (i ? L / 2 : -L / 2); return { x, y: ground(x) - mix(r * .34, r, tilt[i]) } }

  function draw({ g, k }) {
    if (!wash) return
    g.drawImage(wash, 0, 0, W, H)
    g.fillStyle = '#fffdf8'; g.beginPath(); g.moveTo(-10, H + 10); for (let x = -10; x <= W + 10; x += 8) g.lineTo(x, ground(x)); g.lineTo(W + 10, H + 10); g.closePath(); g.fill(); g.strokeStyle = INK; g.lineWidth = 3.4; g.lineJoin = g.lineCap = 'round'; g.stroke()
    g.strokeStyle = '#c9c3b8'; g.lineWidth = 2; g.beginPath(); for (let i = 0; i < W / 46; i++) { const x = 20 + i * 46, y = ground(x) + 16 + (i % 3) * 11; g.moveTo(x, y); g.lineTo(x + 15, y + slope(x) * 15) } g.stroke()
    const A = axle(0), B = axle(1), ang = Math.atan2(B.y - A.y, B.x - A.x), cx = (A.x + B.x) / 2, cy = (A.y + B.y) / 2
    g.save(); g.translate(cx, cy); g.rotate(ang); const u = r / 30, rnd = seeded(4), jig = () => rnd() * 1.6
    crayon(g, (p) => p.rect(-L * .7, -13 * u, L * 1.4, 13 * u), '#a87650', [-L * .7, -13 * u, L * .7, 0], { jig, line: 3 })
    g.strokeStyle = INK; g.lineWidth = 3; g.beginPath(); g.moveTo(L * .7, -8 * u); g.quadraticCurveTo(L * .88, -8 * u, L * .95, -30 * u); g.stroke(); g.fillStyle = '#d95b43'; g.beginPath(); g.arc(L * .95, -33 * u, 6 * u, 0, 7); g.fill(); g.stroke()
    const h = 54 * u, w = L * .52, d = 20 * u
    crayon(g, (p) => { p.moveTo(-w + 10 * u, -13 * u - h); p.lineTo(-w + 10 * u + d, -13 * u - h - d); p.lineTo(w - 6 * u + d * .7, -13 * u - h - d); p.lineTo(w - 12 * u, -13 * u - h); p.closePath() }, '#c9d0d6', [-w, -100 * u, w + d, 0], { jig, line: 3 })
    crayon(g, (p) => { p.moveTo(w - 12 * u, -13 * u - h); p.lineTo(w - 6 * u + d * .7, -13 * u - h - d); p.lineTo(w + d * .7, -16 * u); p.lineTo(w, -13 * u); p.closePath() }, '#7d8893', [w - 20 * u, -100 * u, w + d, 0], { jig, line: 3 })
    crayon(g, (p) => { p.moveTo(-w + 10 * u, -13 * u - h); p.lineTo(w - 12 * u, -13 * u - h); p.lineTo(w, -13 * u); p.lineTo(-w, -13 * u); p.closePath() }, '#a9b3bc', [-w, -13 * u - h, w, -13 * u], { jig, line: 3 })
    g.fillStyle = INK; g.font = `600 ${32 * u}px Literata, Georgia, serif`; g.textAlign = 'center'; g.textBaseline = 'middle'; g.fillText('Fe', -2 * u, -38 * u); g.restore()
    for (const [i, a] of [[0, A], [1, B]]) if (!wheels.some((o) => o.on === i)) { g.fillStyle = '#fffdf8'; g.strokeStyle = INK; g.lineWidth = 3; g.setLineDash([5, 6]); g.beginPath(); g.arc(a.x, a.y, held?.w ? r * 1.02 : r * .3, 0, 7); held?.w ? g.stroke() : (g.setLineDash([]), g.fill(), g.stroke()); g.setLineDash([]) }
    for (const o of wheels) { const at = o.on < 0 ? o : axle(o.on), z = orange.width / k; if (o.on < 0 && held?.w !== o) { g.fillStyle = 'rgba(38,36,33,.12)'; g.beginPath(); g.ellipse(o.x, ground(o.x) + 3, r * .8, 5, 0, 0, 7); g.fill() } g.save(); g.translate(at.x, at.y); g.rotate(o.a); g.drawImage(orange, -z / 2, -z / 2, z, z); g.restore(); if (o.on >= 0) { g.fillStyle = INK; g.beginPath(); g.arc(at.x, at.y, r * .1, 0, 7); g.fill() } }
  }
  const lines = ['Iron from plants is harder to take up. Drag the vitamin C onto the cart.', 'One more.', 'Same meal, and off it goes: lentils with tomato, or beans with a squeeze of lime.']
  function step(dt) {
    const n = count(); let busy = !!held
    if (n !== told) { told = n; say.textContent = lines[n] }
    for (const i of [0, 1]) { const to = wheels.some((o) => o.on === i) ? 1 : 0; tilt[i] = calm.matches ? to : mix(tilt[i], to, 1 - Math.exp(-dt * 11)); if (Math.abs(tilt[i] - to) > .004) busy = true }
    if (held?.cart && n === 2) { vs += ((held.x - held.dx - s) * 60 - vs * 14) * dt }
    else { const m = slope(s); if (n === 2) { vs += (m / Math.hypot(1, m)) * 1500 * dt; vs *= Math.exp(-dt * .38) } else vs = 0 }
    if (Math.abs(vs) < 5 && Math.abs(slope(s)) < .02 && !held) vs = 0
    s += vs * dt; const lo = L * .85, hi = W - L * .95; if (s < lo) { s = lo; vs = Math.abs(vs) * .4 } if (s > hi) { s = hi; vs = -Math.abs(vs) * .4 }
    if (vs) busy = true
    for (const o of wheels) {
      if (o.on >= 0) { o.a += vs * dt / r; continue }
      if (held?.w === o) { o.x = mix(o.x, held.x, 1 - Math.exp(-dt * 26)); o.y = mix(o.y, held.y, 1 - Math.exp(-dt * 26)); o.vx = o.vy = 0; continue }
      o.vy += 1900 * dt; const m = slope(o.x), low = ground(o.x) - r * Math.hypot(1, m) * .98; o.x += o.vx * dt; o.y += o.vy * dt
      if (o.y >= low) { if (o.vy > 160) o.vy *= -.34; else { o.vy = 0; o.vx += m / Math.hypot(1, m) * 900 * dt } o.y = low; o.vx *= Math.exp(-dt * 1.5); if (Math.abs(o.vx) < 5 && Math.abs(m) < .06) o.vx = 0 }
      if (o.x < r) { o.x = r; o.vx = Math.abs(o.vx) * .5 } if (o.x > W - r) { o.x = W - r; o.vx = -Math.abs(o.vx) * .5 }
      o.a += o.vx * dt / r; if (o.vx || o.vy) busy = true
    }
    const [a, c] = wheels; if (a && a.on < 0 && c.on < 0) { const d = c.x - a.x, y = c.y - a.y, q = Math.hypot(d, y) || 1; if (q < r * 2) { const e = (r * 2 - q) / 2, f = d / q || 1; if (held?.w !== a) { a.x -= f * e; a.vx -= f * 40 } if (held?.w !== c) { c.x += f * e; c.vx += f * 40 } busy = true } }
    return busy
  }
  const b = board(stage, { size, step, draw })
  const fit = (o) => { const free = [0, 1].filter((i) => !wheels.some((w) => w.on === i)); const i = free.map((n) => [n, Math.hypot(axle(n).x - o.x, axle(n).y - o.y)]).sort((x, y) => x[1] - y[1])[0]; if (i) { o.on = i[0]; vs += 0 } return i }
  stage.addEventListener('pointerdown', (e) => {
    const q = b.at(e), w = wheels.find((o) => o.on < 0 && Math.hypot(o.x - q.x, o.y - q.y) < r * 1.5), c = Math.abs(q.x - s) < L && Math.abs(q.y - axle(0).y + r) < r * 4
    if (!w && !c) return
    held = w ? { w, x: q.x, y: q.y } : { cart: 1, x: q.x, y: q.y, dx: q.x - s }; stage.setPointerCapture(e.pointerId); if (w) stage.style.touchAction = 'none'; b.wake()
  })
  stage.addEventListener('touchstart', (e) => { if (held) e.preventDefault() }, { passive: false })
  stage.addEventListener('pointermove', (e) => { if (!held) return; const q = b.at(e); held.x = q.x; held.y = q.y; b.wake() })
  const drop = () => { if (!held) return; const o = held.w; if (o) { o.x = held.x; o.y = held.y; const near = [0, 1].some((i) => !wheels.some((w) => w.on === i) && Math.hypot(axle(i).x - o.x, axle(i).y - o.y) < r * 2.3); if (near) fit(o) } held = null; stage.style.touchAction = ''; b.wake() }
  stage.addEventListener('pointerup', drop); stage.addEventListener('pointercancel', drop)
  stage.addEventListener('keydown', (e) => { if (e.key === 'Enter' || e.key === ' ') { const o = wheels.find((w) => w.on < 0); if (o) fit(o) } else if (e.key === 'ArrowRight') vs += 260; else if (e.key === 'ArrowLeft') vs -= 260; else return; e.preventDefault(); b.wake() })
  return { fit: () => { const o = wheels.find((w) => w.on < 0); if (o) fit(o); b.wake() }, wheels: () => wheels.map((o) => [o.x, o.y, o.on]), axle, s: () => s }
}
