// Glycemic index. The words are in `content/sections/`, under `animation`.

export const foods = {};

/** @type {import("../stage").MakeScene} */
export const scene = (stage, spoken, written) => {
  stage.say(spoken[0]);
  const c = stage.spring(0, 70, 13);
  let end = false,
    met = 0;
  const curve = (q) => {
    const p = new Path2D(),
      m = stage.mix(196, 128, q),
      w = stage.mix(112, 46, q),
      h = stage.mix(66, 144, q);
    p.moveTo(56, 186);
    for (let x = 56; x <= 352; x += 6) {
      const z = x < m ? (x - m) / (w * 0.72) : (x - m) / (w * 1.35);
      p.lineTo(x, 186 - h * Math.exp(-z * z));
    }
    p.lineTo(352, 186);
    p.closePath();
    return p;
  };
  const rnd = stage.seeded(5),
    cutAt = Array.from({ length: 34 }, () => [rnd(), rnd(), rnd()]);
  const word = () => {
    met = Math.max(met, c.to);
    if (c.to > 0.9 && !end) {
      end = true;
      stage.later(() => stage.done(spoken[2]), stage.isStill() ? 0 : 600);
    } else if (c.to > 0.2 && !end) stage.say(spoken[1]);
  };
  return {
    side: true,
    hot: () => true,
    down: () => true,
    move(x, y, dx) {
      c.to = stage.clamp(c.to + dx / 230, 0, 1);
      word();
    },
    next() {
      c.to = c.to < 0.5 ? 0.5 : 1;
      word();
      return 1300;
    },
    draw() {
      const g = stage.pen;
      g.save();
      g.globalAlpha = 0.35;
      g.setLineDash([6, 7]);
      g.lineWidth = 2.4;
      g.strokeStyle = stage.INK;
      if (c.x > 0.05) g.stroke(curve(0));
      g.restore();
      const h = Math.round(stage.mix(0, 1, c.x) * 255),
        mixc = (a, b) =>
          a
            .map((v, i) =>
              Math.round(stage.mix(v, b[i], c.x))
                .toString(16)
                .padStart(2, "0"),
            )
            .join("");
      stage.crayon(curve(c.x), "#" + mixc([111, 170, 218], [217, 91, 67]), [50, 30, 356, 188], {
        gap: 8,
        line: 3.6,
      });
      stage.line([52, 34, 52, 188, 360, 188], 4);
      stage.line([45, 45, 52, 33, 59, 45], 4);
      stage.line([349, 181, 361, 188, 349, 195], 4);
      stage.text(written[0], 62, 24, 15, { align: "left" });
      stage.text(written[1], 360, 205, 15, { align: "right" });
      const n = Math.round(stage.mix(5, 34, stage.ease(c.x))),
        z = stage.mix(15, 5, stage.ease(c.x));
      for (let i = 0; i < n; i++) {
        const [a, b, d] = cutAt[i];
        g.save();
        g.translate(
          stage.mix(120 + i * 40, 90 + a * 220, stage.ease(c.x)),
          232 + (b - 0.5) * stage.mix(8, 34, c.x),
        );
        g.rotate(d * 3 - 1.5);
        stage.crayon((p) => p.ellipse(0, 0, z, z * 0.56, 0, 0, 7), "#dbb077", [-z, -z, z, z], {
          gap: Math.max(2.6, z * 0.4),
          line: stage.mix(2.6, 1.5, c.x),
        });
        g.restore();
      }
      stage.text(c.x < 0.5 ? written[2] : written[3], 206, 266, 17);
    },
  };
};
