// Supplements. The words are in `content/sections/`, under `animation`.

export const foods = {};

/** @type {import("../stage").MakeScene} */
export const scene = (stage, spoken, written) => {
  stage.say(spoken[0]);
  const bottle = stage.part([
      28, 18, 78.6, 18, 79.6, 37, 76, 39, 76.6, 101, 60, 103, 30, 101, 31, 38, 27, 36,
    ]),
    pill = [stage.part([76, 58, 105, 86]), stage.part([79, 85, 110, 105])],
    spin = stage.spring(0, 40, 10),
    jig = stage.spring(0, 160, 8);
  let hand = null,
    met = 0;
  const flip = () => {
    if (spin.to > 0.5 && !met) {
      met = 1;
      stage.say(spoken[1]);
      stage.later(() => stage.done(spoken[2]), stage.isStill() ? 0 : 2300);
    }
  };
  return {
    side: true,
    hot: () => true,
    down(x) {
      hand = { x, v: spin.to };
      return true;
    },
    move(x) {
      spin.to = stage.clamp(hand.v + ((x - hand.x) / 130) * (hand.v > 0.5 ? -1 : 1), 0, 1);
    },
    up(q, m) {
      spin.to = m < 6 ? 1 - Math.round(hand.v) : Math.round(spin.to);
      jig.v = 4;
      flip();
    },
    next() {
      spin.to = 1;
      flip();
      return 2600;
    },
    draw() {
      const g = stage.pen,
        c = Math.cos(spin.x * Math.PI),
        X = 158;
      stage.shadow(X, 254, 62);
      g.save();
      g.translate(X, 140);
      g.beginPath();
      g.rect(-70, -120, 140, 240);
      g.save();
      stage.put(bottle, 0, 0, { s: 2.65 });
      g.restore();
      const lx = -50.5,
        lw = 107,
        y0 = -26,
        y1 = 80;
      g.save();
      g.beginPath();
      g.rect(lx, y0, lw, y1 - y0);
      g.clip();
      g.fillStyle = "#fffdf8";
      g.fillRect(lx, y0, lw, y1 - y0);
      const sh = stage.ease(spin.x) * lw;
      g.translate(3 - sh, 27);
      stage.text(written[0], 0, 0, 92, { weight: 700 });
      g.translate(lw, 0);
      ["NPN", "8000 0000"].forEach((t, i) => stage.text(t, 0, -22 + i * 26, i ? 18 : 24));
      stage.line([-34, 24, 34, 24], 1.8);
      stage.text(written[2], 0, 38, 13, { weight: 500 });
      g.restore();
      g.strokeStyle = stage.INK;
      g.lineWidth = 4.6;
      g.beginPath();
      g.moveTo(lx - 1, y0 + 1);
      g.quadraticCurveTo(2, y0 + 5, lx + lw + 1, y0);
      g.moveTo(lx - 1, y1);
      g.quadraticCurveTo(2, y1 + 5, lx + lw + 1, y1);
      g.moveTo(lx - 0.6, y0);
      g.lineTo(lx - 0.6, y1);
      g.moveTo(lx + lw + 0.6, y0);
      g.lineTo(lx + lw + 0.6, y1);
      g.stroke();
      g.restore();
      stage.put(pill[0], 306, 130, { s: 2.2, r: Math.sin(jig.x) * 0.1 });
      stage.put(pill[1], 308, 206, { s: 2.2, r: -Math.sin(jig.x) * 0.1 });
    },
  };
};
