import type { Schemas } from "../api/server";

// The light takes hours from 6 to 30, so 26 is two at night. After midnight it goes on counting, so that night
// stays night.

const afterMidnight = (hour: number) => (hour < 6 ? hour + 24 : hour);

/** On the visitor's own clock. */
export function hourNow() {
  const now = new Date();
  return afterMidnight(now.getHours() + now.getMinutes() / 60);
}

/** A time such as "9:05". */
export function hourOf(time: string) {
  const [hours = 12, minutes = 0] = time.split(":").map(Number);
  return afterMidnight(hours + minutes / 60);
}

/** When they last ate that day. Without a meal, it's the last thing they wrote. */
export function hourOfLastMeal(day?: Pick<Schemas["Day"], "entries">) {
  const last = day?.entries.findLast(({ foods }) => foods?.length) ?? day?.entries.at(-1);
  return last && hourOf(last.time);
}
