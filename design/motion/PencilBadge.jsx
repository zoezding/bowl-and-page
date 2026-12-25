// Takes a coloured pencil badge apart, stroke by stroke, and colours it back in the same order.
import { useEffect, useRef } from 'react'

const NS = 'http://www.w3.org/2000/svg'
const el = (name, attrs, parent) => {
  const n = document.createElementNS(NS, name)
  for (const k in attrs) n.setAttribute(k, attrs[k])
  parent?.append(n)
  return n
}
const paths = (svg) => [...new DOMParser().parseFromString(svg, 'image/svg+xml').querySelectorAll('path')]
const ease = (t) => t * t * (3 - 2 * t)

export default function PencilBadge({ outline, colour, on, ms = 2600, label, onDone }) {
  const host = useRef(null)
  const art = useRef(null)

  // Built once: the pencil outline, the washes, every stroke and the ink line
  useEffect(() => {
    const svg = host.current
    svg.replaceChildren()
    const src = paths(colour)
    const line = el('g', {}, svg)
    paths(outline).forEach((p) => line.append(document.importNode(p, true)))
    const paint = el('g', {}, svg)
    const washes = [], strokes = [], ink = []
    src.forEach((p, i) => {
      if (i === 0) return // the white base is already in the outline
      if (p.getAttribute('fill') === 'none') {
        const { stroke } = p.attributes
        for (const d of p.getAttribute('d').split(/(?=M)/)) {
          const n = el('path', { d, fill: 'none', stroke: stroke.value, 'stroke-width': p.getAttribute('stroke-width'), 'stroke-opacity': p.getAttribute('stroke-opacity'), 'stroke-linecap': 'round', visibility: 'hidden' }, paint)
          const len = n.getTotalLength(), a = n.getPointAtLength(0), b = n.getPointAtLength(len)
          strokes.push({ n, len, a, b, colour: stroke.value })
        }
      } else {
        const n = document.importNode(p, true)
        n.style.opacity = 0
        const op = p.getAttribute('fill-opacity')
        if (op) { paint.append(n); washes.push({ n, colour: p.getAttribute('fill') }) } else { svg.append(n); ink.push(n) }
      }
    })
    // A longer stroke takes longer, but not in proportion, so it looks like a hand
    let t = 0
    strokes.forEach((s) => { s.t0 = t; s.dur = 1 + s.len / 9; t += s.dur * 0.55 })
    const total = t + 6
    strokes.forEach((s) => { s.t0 /= total; s.dur /= total; s.n.style.strokeDasharray = `${s.len} ${s.len + 4}` })
    washes.forEach((w) => {
      const mine = strokes.filter((s) => s.colour === w.colour)
      w.t0 = mine.length ? mine[0].t0 : 0
      w.t1 = mine.length ? mine[mine.length - 1].t0 + 0.02 : 0.3
    })
    // The pencil that follows the stroke
    const pen = el('g', { visibility: 'hidden' }, svg)
    el('path', { d: 'M0 0l3.4-9.6 6.6 5z', fill: '#f3d9b1', stroke: '#1e2b3a', 'stroke-width': 1.3, 'stroke-linejoin': 'round' }, pen)
    const body = el('path', { d: 'M3.4-9.6l24-31.6 6.6 5L10-4.6z', stroke: '#1e2b3a', 'stroke-width': 1.3, 'stroke-linejoin': 'round' }, pen)
    const tip = el('path', { d: 'M0 0l1.3-3.7 2.5 1.9z' }, pen)
    art.current = { line, washes, strokes, ink, pen, body, tip }
  }, [outline, colour])

  useEffect(() => {
    const { line, washes, strokes, ink, pen, body, tip } = art.current
    const frame = (p) => {
      strokes.forEach((s) => {
        const k = Math.min(1, Math.max(0, (p - s.t0) / s.dur))
        if (k === s.k) return
        s.k = k
        s.n.setAttribute('visibility', k ? 'visible' : 'hidden')
        s.n.style.strokeDashoffset = s.len * (1 - k)
      })
      washes.forEach((w) => { w.n.style.opacity = Math.min(1, Math.max(0, (p - w.t0) / (w.t1 - w.t0 || 1))) })
      const done = ease(Math.min(1, Math.max(0, (p - 0.86) / 0.14)))
      ink.forEach((n) => { n.style.opacity = done })
      line.style.opacity = 1
    }
    if (!on) { frame(0); pen.setAttribute('visibility', 'hidden'); return }
    if (matchMedia('(prefers-reduced-motion:reduce)').matches) { frame(1); onDone?.(); return }
    let raf, t0, x = 60, y = 40, shown = ''
    const step = (now) => {
      t0 ??= now
      const p = Math.min(1, (now - t0) / ms)
      frame(p)
      const s = strokes.findLast((q) => q.t0 <= p) || strokes[0]
      const k = Math.min(1, (p - s.t0) / s.dur)
      const tx = s.a.x + (s.b.x - s.a.x) * k, ty = s.a.y + (s.b.y - s.a.y) * k
      x += (tx - x) * 0.42; y += (ty - y) * 0.42
      if (shown !== s.colour) { shown = s.colour; body.setAttribute('fill', shown); tip.setAttribute('fill', shown) }
      const leave = Math.max(0, (p - 0.9) / 0.1)
      pen.setAttribute('visibility', 'visible')
      pen.setAttribute('opacity', 1 - leave)
      pen.setAttribute('transform', `translate(${x + leave * 26} ${y - leave * 26}) rotate(${(x - 60) * 0.12})`)
      if (p < 1) raf = requestAnimationFrame(step)
      else { pen.setAttribute('visibility', 'hidden'); onDone?.() }
    }
    raf = requestAnimationFrame(step)
    return () => cancelAnimationFrame(raf)
  }, [on, outline, colour])

  return <svg ref={host} className="badge" viewBox="-10 -10 140 140" role="img" aria-label={label} />
}
