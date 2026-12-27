import type { Food } from "./book";
import type { Stickers } from "./together";

interface Choice {
  /** The food they tapped. */
  id?: string;
  /** They asked for the ones they haven't written too. */
  wantsAll: boolean;
  /** Badges are stopped. */
  isStopped: boolean;
}

/** What stands on the shelf at the back of the book, and which food the words below are about. */
export function shelfFor(foods: Food[], stickers: Stickers, { id, wantsAll, isStopped }: Choice) {
  const mine = foods.filter((food) => stickers[food.id]);
  // In a hard time this is only a part of the book, and nobody hears what they haven't written yet.
  const hasTwoLists = mine.length > 0 && mine.length < foods.length && !isStopped;
  const food = id ? foods.find((food) => food.id === id) : (hasTwoLists ? mine : foods)[0];
  const isMine = food !== undefined && mine.includes(food);
  // One that isn't theirs only stands among all of them.
  const showsMine = hasTwoLists && isMine && !wantsAll;
  return { food, isMine, hasTwoLists, showsMine, shown: showsMine ? mine : foods };
}
