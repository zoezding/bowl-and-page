// Grain foods. The words are in `content/sections/`, under `animation`.

export const foods = { noodles: "noodles", bread: "bread", oats: "oats", tortillas: "tortillas" };

/** @type {import("../stage").MakeScene} */
export const scene = (stage, spoken) => {
  stage.say(spoken[0]);
  const ear = stage.part([3, 18, 30, 18, 31, 40, 33.5, 68, 34.5, 90, 33, 112, 3, 112]),
    sway = stage.spring(0, 90, 6),
    made = [
      ["noodles", 192, 78, 92],
      ["bread", 316, 84, 74],
      ["tortillas", 196, 202, 74],
      ["oats", 316, 204, 82],
    ],
    fall = [];
  let n = 0;
  const shake = () => {
    if (n >= 4) return 0;
    sway.v += 1.6;
    const m = made[n++],
      z = stage.spring(0, 130, 11);
    fall.push({ m, z, t: 0 });
    stage.say([spoken[1], spoken[2], spoken[3]][n - 1] || "");
    if (n === 4) stage.later(() => stage.done(spoken[4]), stage.isStill() ? 0 : 900);
    return 1000;
  };
  return {
    tap: shake,
    next: shake,
    tick(dt) {
      let b = false;
      fall.forEach((f) => {
        if (f.t < 1) {
          f.t = Math.min(1, f.t + dt / 0.6);
          b = true;
          if (f.t === 1) {
            f.z.to = 1;
            stage.sparks(f.m[1], f.m[2], 40);
          }
        }
      });
      return b;
    },
    draw() {
      stage.shadow(62, 266, 30);
      stage.put(ear, 62, 268, { s: 2.5, ay: 1, r: sway.x * 0.3 });
      fall.forEach((f) => {
        const [name, x, y, h] = f.m;
        if (f.t < 1)
          for (let i = 0; i < 5; i++) {
            const q = stage.clamp(f.t * 1.4 - i * 0.09, 0, 1),
              px = stage.mix(66, x, q),
              py = stage.mix(90, y, q) - Math.sin(q * Math.PI) * 60;
            if (q > 0 && q < 1) {
              stage.pen.save();
              stage.pen.translate(px, py);
              stage.pen.rotate(q * 7 + i);
              stage.crayon((p) => p.ellipse(0, 0, 9, 5, 0, 0, 7), "#f0c64a", [-9, -5, 9, 5], {
                gap: 4,
                line: 2,
              });
              stage.pen.restore();
            }
          }
        else {
          stage.shadow(x, y + h * 0.5, h * 0.5 * f.z.x);
          stage.food(name, x, y + h * 0.5 * (1 - f.z.x), h * Math.max(0.02, f.z.x));
        }
      });
      for (let i = n; i < 4; i++) {
        const [, x, y] = made[i];
        stage.pen.save();
        stage.pen.globalAlpha = 0.5;
        stage.pen.setLineDash([6, 7]);
        stage.pen.lineWidth = 2;
        stage.pen.strokeStyle = stage.INK;
        stage.pen.beginPath();
        stage.pen.arc(x, y, 38, 0, 7);
        stage.pen.stroke();
        stage.pen.restore();
      }
    },
  };
};
