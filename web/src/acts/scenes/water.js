// Water. The words are in `content/sections/`, under `animation`.
import { inTurn } from "../tools";

export const foods = { rice: "rice", noodles: "noodles", citrus: "citrus", tea: "tea" };

/** @type {import("../stage").MakeScene} */
export const scene = (stage, spoken) => {
  stage.say(spoken[0]);
  const boat = stage.part([
      37.5, 64.5, 43, 62, 43, 55, 48, 52, 49, 48, 55, 45.5, 59, 47.5, 59, 38, 62.5, 37.6, 70, 43,
      78, 60.8, 61.5, 62, 61.5, 64, 84, 64.5, 81, 71, 76, 80, 50, 81.8, 44, 75,
    ]),
    lvl = stage.spring(0, 30, 8),
    rock = stage.spring(0, 60, 5),
    drop = new Path2D(
      "M134 14C152 60 206 112 210 172C212 226 178 262 134 262C90 262 56 226 58 172C62 112 116 60 134 14Z",
    ),
    say = { tea: spoken[1], noodles: spoken[2], citrus: spoken[3], rice: spoken[4] };
  let n = 0;
  const add = (f, x, y, h) =>
    stage.toy({
      x,
      y,
      r: h * 0.5,
      f,
      h,
      z: stage.spring(1, 90, 14),
      drop: (t) => {
        if (Math.hypot(t.x - 134, t.y - 160) > 108) return false;
        t.fix(134, 190);
        t.z.to = 0;
        lvl.to = ++n / 4;
        rock.v += 3;
        stage.sparks(134, 150, 40);
        stage.say(say[f]);
        if (n === 4) stage.done(spoken[5]);
        return true;
      },
    });
  const toys = [
    add("tea", 316, 44, 56),
    add("noodles", 362, 116, 72),
    add("citrus", 290, 144, 60),
    add("rice", 344, 218, 56),
  ];
  return {
    tick: () => n > 0 && !stage.isStill(),
    next: inTurn(stage, toys, () => [134, 170]),
    draw() {
      const g = stage.pen,
        y = stage.mix(232, 116, lvl.x),
        amp = stage.isStill() ? 0 : 4 + Math.abs(rock.v) * 0.5,
        wave = (x) => y + Math.sin(x * 0.05 + stage.time * 2) * amp;
      stage.shadow(134, 268, 66);
      stage.crayon(drop, "#bcd8ee", [54, 14, 212, 262], { gap: 7, line: 0 });
      g.save();
      g.clip(drop);
      stage.put(boat, 132, wave(132) - 34, {
        s: 1.7,
        r: Math.cos(132 * 0.05 + stage.time * 2) * 0.02 * amp + Math.sin(rock.x) * 0.06,
      });
      const w = new Path2D();
      w.moveTo(40, 290);
      for (let x = 40; x <= 230; x += 10) w.lineTo(x, wave(x));
      w.lineTo(230, 290);
      w.closePath();
      g.globalAlpha = 0.9;
      stage.crayon(w, "#5a8fc8", [40, y - 8, 230, 290], { line: 3 });
      g.restore();
      g.strokeStyle = stage.INK;
      g.lineWidth = 4;
      g.lineJoin = "round";
      g.stroke(drop);
      toys.forEach((t) => {
        if (t.z.x > 0.03) stage.food(t.f, t.x, t.y, t.h * t.z.x * (1 + t.grow * 0.12));
      });
    },
  };
};
