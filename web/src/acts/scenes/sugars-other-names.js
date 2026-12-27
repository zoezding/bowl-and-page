// Sugar’s other names. The words are in `content/sections/`, under `animation`.

export const foods = {};

/** @type {import("../stage").MakeScene} */
export const scene = (stage, spoken, written) => {
  const shift = stage.spring(0, 70, 13);
  stage.say(spoken[0]);
  const s = 2.25,
    X = 196,
    Y = 144,
    at = (x, y) => [X + (x - 61) * s, Y + (y - 62) * s],
    specs = stage.part(
      [43.5, 62.4, 11],
      [64.4, 59.4, 11.6],
      [50, 56, 58, 56, 58, 63, 50, 63],
      [73, 53, 78.6, 53, 78.6, 60, 73, 61],
      [30, 58, 35, 58, 35, 64, 30, 64],
    ),
    nose = stage.part([54, 69, 6.6]),
    tash = stage.part([
      36, 80, 43, 74, 54, 74, 65, 70.6, 74.6, 76, 70, 84.4, 60, 84.4, 55, 82, 46, 86.4, 37, 85,
    ]),
    smile = stage.spring(0),
    hop = stage.spring(0, 160, 8);
  let n = 0;
  const poly = (l) => {
    const p = new Path2D();
    for (let i = 0; i < l.length; i += 2) {
      const [x, y] = at(l[i], l[i + 1]);
      i ? p.lineTo(x, y) : p.moveTo(x, y);
    }
    p.closePath();
    return p;
  };
  const add = (p, x, y, r, dx, dy, words, name) => {
    const [a, b] = at(x, y);
    return stage.toy({
      x: a,
      y: b,
      r,
      p,
      name,
      gx: dx,
      gy: dy,
      drop: (t) => {
        if (Math.hypot(t.x - a, t.y - b) < 54) return false;
        t.fix(dx, dy);
        n++;
        hop.v += 4;
        if (n === 3) {
          smile.to = 1;
          stage.done(spoken[4]);
        } else stage.say(words);
        return true;
      },
    });
  };
  const toys = [
    add(tash, 55, 78.5, 34, 336, 226, spoken[3], written[2]),
    add(nose, 54, 69, 18, 346, 146, spoken[2], written[1]),
    add(specs, 55, 60, 46, 326, 60, spoken[1], written[0]),
  ];
  return {
    next() {
      const t = toys
        .slice()
        .reverse()
        .find((q) => !q.on && !q.auto);
      return t ? stage.fly(t, t.gx, t.gy) : 1400;
    },
    draw() {
      const g = stage.pen,
        dx = n ? -56 * stage.clamp(n / 1, 0, 1) : 0;
      shift.to = n ? -64 : 0;
      g.save();
      g.translate(shift.x, -Math.abs(Math.sin(hop.x)) * 6);
      stage.shadow(X, 246, 76);
      stage.crayon(poly([45, 32, 90, 27, 73, 40, 28.5, 46]), "#eef3f6", [100, 60, 270, 120], {
        line: 4,
      });
      stage.crayon(poly([73, 40, 90, 27, 95, 76, 80, 90]), "#7fb3dc", [220, 60, 280, 210], {
        line: 4,
      });
      stage.crayon(poly([28.5, 46, 73, 40, 80, 90, 34.5, 98]), "#f7f5ef", [118, 90, 244, 228], {
        line: 4,
        gap: 9,
        wash: "30",
      });
      [
        [57, 37],
        [72, 34],
        [41, 91],
        [59, 91],
        [71, 85],
        [87, 51],
        [89, 69],
      ].forEach(([x, y]) => {
        const [a, b] = at(x, y);
        stage.box(a - 3, b - 3, 6, 6, "#ffffff", { line: 1.8 });
      });
      const [ex, ey] = at(46, 63),
        [fx, fy] = at(64, 60);
      stage.disc(ex, ey, 4.6, stage.INK, { line: 1.5 });
      stage.disc(fx, fy, 4.6, stage.INK, { line: 1.5 });
      const [mx, my] = at(56, 76);
      g.strokeStyle = stage.INK;
      g.lineWidth = 3.4;
      g.lineCap = "round";
      g.beginPath();
      g.moveTo(mx - 16, my - smile.x * 4);
      g.quadraticCurveTo(mx, my + 4 + smile.x * 14, mx + 16, my - 3 - smile.x * 4);
      g.stroke();
      g.restore();
      toys.forEach((t) => {
        stage.put(t.p, t.x + (t.on ? 0 : shift.x), t.y, {
          s: s * (1 + t.grow * 0.08),
          r: t.grow * -0.08,
        });
        if (t.on && Math.abs(t.tx - t.x) < 8)
          stage.label(t.name, t.gx, t.gy + (t.name === written[0] ? 38 : 30), { size: 14 });
      });
    },
  };
};
