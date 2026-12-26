// Food safety. The words are in `content/sections/`, under `animation`.

export const foods = {};

/** @type {import("../stage").MakeScene} */
export const scene = (stage, spoken, written) => {
  stage.say(spoken[0]);
  const box = stage.part([10, 51, 84.4, 51, 84, 64, 79.4, 66, 74, 101, 22, 101, 16, 66, 10, 64]),
    flake = stage.part([26, 11, 59, 48]),
    z = stage.spring(1, 90, 14);
  let time = 0,
    temp = 1,
    inn = false,
    late = false,
    off = false;
  const t = stage.toy({
    x: 88,
    y: 186,
    r: 62,
    drop: (q) => {
      if (q.x < 262) return false;
      q.fix(322, 176);
      inn = true;
      z.to = 0.74;
      stage.sparks(322, 176, 56);
      stage.later(() => stage.done(spoken[1]), stage.isStill() ? 0 : 1400);
      return true;
    },
  });
  return {
    next: () => (inn ? 1600 : stage.fly(t, 322, 176)),
    tick(dt) {
      if (stage.held === t || t.auto) off = true;
      if (!off) return false;
      if (!inn && !stage.isStill()) {
        time = Math.min(2, time + dt / 5);
        temp = stage.mix(1, 0.45, time / 2);
        if (time >= 2 && !late) {
          late = true;
          t.on = true;
          stage.done(spoken[2]);
        }
        return time < 2;
      }
      if (inn && temp > 0.1) {
        temp = Math.max(0.1, temp - dt * 0.35);
        return true;
      }
    },
    draw() {
      const g = stage.pen;
      stage.line([6, 236, 214, 236], 4);
      stage.box(18, 238, 176, 14, "#a87650", { line: 3 });
      stage.box(238, 20, 154, 236, "#dfeaf2", { line: 4.2, round: 8 });
      stage.line([238, 82, 392, 82], 3.2);
      stage.put(flake, 358, 52, { s: 1.35, r: inn && !stage.isStill() ? stage.time * 0.4 : 0 });
      stage.line([252, 234, 378, 234], 3);
      stage.line([252, 60, 252, 40], 5);
      stage.line([252, 98, 252, 128], 5);
      g.save();
      g.translate(292, 51);
      stage.disc(0, 0, 25, "#fffdf8", { line: 3.2, wash: "00", gap: 99 });
      for (let i = 0; i < 12; i++) {
        const q = (i * Math.PI) / 6;
        stage.line([Math.cos(q) * 19, Math.sin(q) * 19, Math.cos(q) * 22, Math.sin(q) * 22], 1.6);
      }
      const h = time * Math.PI * 2 - 1.57,
        hr = (time / 12) * 6.283 - 1.57 + 0;
      stage.line([0, 0, Math.cos(h) * 17, Math.sin(h) * 17], 2.4);
      stage.line(
        [0, 0, Math.cos(hr) * 11, Math.sin(hr) * 11],
        3.6,
        time >= 2 ? "#d95b43" : stage.INK,
      );
      g.restore();
      const tx = 214,
        ty = 40,
        th = 128,
        m = stage.mix(ty + th, ty + 8, temp);
      stage.box(tx - 9, ty - 6, 18, th + 14, "#fffdf8", { line: 3, round: 9, wash: "00", gap: 99 });
      stage.line([tx, ty + th + 12, tx, m], 7, temp > 0.22 ? "#d95b43" : "#5a7fc0");
      stage.disc(tx, ty + th + 16, 13, temp > 0.22 ? "#d95b43" : "#5a7fc0", { line: 3 });
      [
        [written[0], 0.78],
        [written[1], 0.16],
      ].forEach(([w, q]) => {
        const y = stage.mix(ty + th, ty + 8, q);
        stage.line([tx - 9, y, tx - 17, y], 2.4);
        stage.text(w, tx - 21, y, 14, { align: "right" });
      });
      stage.put(box, t.x, t.y, { s: 1.86 * z.x * (1 + t.grow * 0.05) });
      if (!inn && temp > 0.3 && !stage.isStill())
        for (let i = 0; i < 3; i++) {
          const x = t.x - 34 + i * 34,
            y = t.y - 66 - ((stage.time * 14 + i * 9) % 16);
          stage.line([x, y, x + 4, y - 8, x - 2, y - 16], 2.6, "#8f959c");
        }
    },
  };
};
