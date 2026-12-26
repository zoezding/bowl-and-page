// Iron. The words are in `content/sections/`, under `animation`.

export const foods = {};

/** @type {import("../stage").MakeScene} */
export const scene = (stage, spoken, written) => {
  stage.say(spoken[0]);
  const cell = stage.part([
      66.4, 40, 67, 31, 73, 25, 84, 22, 94, 25, 97, 33, 94, 42, 85, 48.6, 73, 48.6,
    ]),
    air = Array.from({ length: 8 }, (_, i) => ({
      x: 40 + (i % 3) * 32 + (i % 2) * 8,
      y: 54 + Math.floor(i / 3) * 62 + (i % 3) * 12,
      r: 11 - (i % 3),
      s: 0,
      sx: stage.spring(0, 130, 13),
      sy: stage.spring(0, 130, 13),
    }));
  let have = 0,
    trips = 0;
  air.forEach((a) => {
    a.sx.set(a.x);
    a.sy.set(a.y);
  });
  const face = stage.spring(0, 90, 9);
  const t = stage.toy({
    x: 196,
    y: 214,
    r: 42,
    drop: (q) => {
      if (have && q.x > 268) {
        const mine = air.filter((a) => a.s === 1);
        mine.forEach((a, i) => {
          a.s = 2;
          a.sx.to = 312 + ((trips * 4 + i) % 3) * 20;
          a.sy.to = 156 + Math.floor((trips * 4 + i) / 3) * 30 + ((trips * 4 + i) % 3) * 6;
        });
        have = 0;
        trips++;
        face.to = Math.min(1, trips / 2);
        stage.sparks(330, 130, 44);
        if (trips >= 2) {
          stage.done(spoken[3]);
        } else stage.say(spoken[2]);
      }
      return false;
    },
  });
  const take = (q) =>
    air.forEach((a) => {
      if (a.s === 0 && have < 4 && Math.hypot(a.sx.x - q.x, a.sy.x - q.y) < 58) {
        a.s = 1;
        a.stage = have++;
        stage.say(spoken[1]);
      }
    });
  let leg = 0;
  return {
    over: take,
    tick() {
      if (t.auto) take(t);
      air.forEach((a) => {
        if (a.s === 1) {
          const q = a.stage * 1.57 + 0.78 + stage.time * 0.6;
          a.sx.to = t.x + Math.cos(q) * 40;
          a.sy.to = t.y + Math.sin(q) * 33;
        }
      });
      return have > 0 && !stage.isStill();
    },
    next() {
      leg++;
      if (leg % 2) {
        stage.fly(t, 78, 112 + (leg > 2 ? 60 : 0));
        t.hx = 78;
        t.hy = 150;
        if (stage.isStill()) take({ x: 78, y: 112 + (leg > 2 ? 60 : 0) });
      } else {
        stage.fly(t, 312, 140);
        t.hx = 196;
        t.hy = 214;
      }
      return stage.isOver ? 0 : 1250;
    },
    draw() {
      const g = stage.pen;
      stage.text(written[0], 72, 22, 17);
      stage.text(written[1], 326, 22, 17);
      g.save();
      g.setLineDash([7, 8]);
      g.lineWidth = 2.2;
      g.strokeStyle = "#8f959c";
      g.beginPath();
      g.moveTo(136, 118);
      g.quadraticCurveTo(200, 74, 264, 118);
      g.stroke();
      g.restore();
      stage.shadow(332, 262, 50);
      stage.crayon(
        (p) => {
          p.moveTo(290, 260);
          p.bezierCurveTo(272, 160, 300, 118, 332, 118);
          p.bezierCurveTo(364, 118, 392, 160, 374, 260);
          p.closePath();
        },
        face.x > 0.4 ? "#f4a9b2" : "#d8d3c8",
        [274, 116, 390, 260],
        { line: 3.8 },
      );
      stage.disc(332, 80, 30, face.x > 0.4 ? "#f7c4c9" : "#e6e1d6", { line: 3.6 });
      stage.disc(322, 78, 2, stage.INK, { line: 1.4 });
      stage.disc(342, 78, 2, stage.INK, { line: 1.4 });
      g.strokeStyle = stage.INK;
      g.lineWidth = 2.6;
      g.beginPath();
      g.moveTo(322, 90);
      g.quadraticCurveTo(332, 90 + face.x * 11, 342, 90);
      g.stroke();
      stage.put(cell, t.x, t.y, { s: 2.35 + t.grow * 0.15, r: Math.sin(stage.time) * 0.04 });
      stage.text(written[2], t.x, t.y, 17);
      air.forEach((a) =>
        stage.disc(
          a.sx.x,
          a.sy.x + (a.s === 0 && !stage.isStill() ? Math.sin(stage.time * 1.5 + a.x) * 3 : 0),
          a.r,
          "#7fb3dc",
          { line: 2.4 },
        ),
      );
    },
  };
};
