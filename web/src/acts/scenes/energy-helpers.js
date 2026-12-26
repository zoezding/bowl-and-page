// Energy helpers. The words are in `content/sections/`, under `animation`.

export const foods = { bread: "bread" };

/** @type {import("../stage").MakeScene} */
export const scene = (stage, spoken) => {
  stage.say(spoken[0]);
  const box = stage.part([10, 67, 56, 61.6, 58.6, 68, 61.6, 95, 16, 102]),
    flame = stage.part([56, 6, 94, 53.5]),
    lit = stage.spring(0, 90, 10),
    glow = stage.spring(0, 30, 9),
    rub = stage.spring(0, 160, 9);
  let on = false,
    fed = false,
    was = null,
    st = 0;
  const strike = () => {
    if (on) return;
    on = true;
    lit.to = 1;
    rub.v = 5;
    stage.sparks(t.x, t.y - 34, 24);
    stage.say(spoken[1]);
  };
  const t = stage.toy({
    x: 196,
    y: 92,
    r: 48,
    drop: (q) => {
      if (on && !fed && Math.hypot(q.x - 316, q.y - 40 - 150) < 92) {
        fed = true;
        q.fix(262, 126);
        glow.to = 1;
        stage.later(() => stage.done(spoken[2]), stage.isStill() ? 0 : 1000);
        return true;
      }
      if (!on && Math.hypot(q.x - 92, q.y - 170) < 70) strike();
      return false;
    },
  });
  return {
    over(q) {
      if (!on && q.y + 40 > 146 && q.y < 226 && q.x < 158 && q.x > 40) {
        if (was !== null && Math.abs(q.x - was) > 1.5) st += Math.abs(q.x - was);
        if (st > 26) strike();
      }
      was = q.x;
    },
    tick: () => on && !stage.isStill(),
    next() {
      if (!on) {
        stage.fly(t, 96, 160);
        return 1500;
      }
      if (!fed) {
        stage.fly(t, 296, 168);
        return 1500;
      }
      return 1500;
    },
    draw() {
      const g = stage.pen,
        fl = stage.isStill()
          ? 0
          : Math.sin(stage.time * 11) * 0.04 + Math.sin(stage.time * 7.3) * 0.03;
      if (glow.x > 0.02) {
        const r = g.createRadialGradient(312, 176, 10, 312, 176, 150);
        r.addColorStop(0, "rgba(240,198,74," + 0.75 * stage.clamp(glow.x, 0, 1) + ")");
        r.addColorStop(1, "rgba(240,198,74,0)");
        g.fillStyle = r;
        g.fillRect(140, 20, 260, 260);
      }
      stage.shadow(92, 246, 58);
      stage.put(box, 92, 194, { s: 2.3, r: Math.sin(rub.x) * 0.04 });
      stage.shadow(316, 246, 60);
      if (glow.x > 0.05)
        for (let i = 0; i < 9; i++) {
          const q = -2.7 + i * 0.29,
            a = 74 + (stage.isStill() ? 0 : Math.sin(stage.time * 3 + i) * 4);
          stage.line(
            [
              316 + Math.cos(q) * a,
              190 + Math.sin(q) * a * 0.9,
              316 + Math.cos(q) * (a + 15 * glow.x),
              190 + Math.sin(q) * (a + 15 * glow.x) * 0.9,
            ],
            3.4,
            "#ee9544",
          );
        }
      stage.food("bread", 316, 198, 92);
      g.save();
      g.translate(t.x, t.y);
      g.rotate(0.35 - t.grow * 0.1);
      stage.box(-6, -26, 12, 84, "#dbb077", { line: 2.8, gap: 5 });
      stage.crayon(
        (p) => p.ellipse(0, -30, 9.5, 12, 0, 0, 7),
        on ? "#4a3c31" : "#d95b43",
        [-10, -42, 10, -18],
        { line: 2.8 },
      );
      if (lit.x > 0.02)
        stage.put(flame, 0, -26, {
          s: 1.75 * lit.x,
          ay: 1,
          sx: 1 + fl,
          sy: 1 - fl * 1.6,
          r: -0.35 + fl,
        });
      g.restore();
    },
  };
};
