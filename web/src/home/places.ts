import type { FoodId } from "./foods";

/**
 * Where everything is, for one size of screen. You see the table from above at first, and
 * from a chair once you sit down. Points on the table count from the middle of the plate,
 * and down is towards you.
 */
export interface Places {
  /**
   * The screen that these numbers were drawn for. In a window lower than `leastHeight`
   * everything gets smaller together, so nobody has to scroll.
   */
  screen: { width: number; height: number; leastHeight: number };
  plate: {
    radius: number;
    /** How far down the screen its middle is, in percent. */
    fromAbove: number;
    fromChair: number;
  };
  chair: {
    /** How far the table tips, in degrees. */
    tip: number;
    zoom: number;
    /** The words need a plate of this size, so the zoom shrinks no further on a small screen. */
    leastZoom: number;
    /** From your eye to the table. */
    distance: number;
    /** How long sitting down takes, in milliseconds. */
    time: number;
  };
  /** Where foods stand on the plate. For whoever can't write there is one, in the middle, with its fact below. */
  served: OnPlate;
  /** A guest writes in the middle, so the foods of the sentence stand along the edge. */
  edge: OnPlate;
  /** The same without an invite. No name tag stands behind the plate then, but there are more words on it. */
  edgeWithoutTag: OnPlate;
  /**
   * The small card under a food. `keepOut` is the room the words need: to each side, up, and down. Its name tag
   * stands `tagAt` above the middle of the plate.
   */
  card: { width: number; largest: number; keepOut: [number, number, number]; tagAt: number };
  /** The places closest to the plate. Zoe picks up to four foods for a friend, and they go here. */
  close: FoodId[];
  foods: {
    food: FoodId;
    /** From above: a share of the screen, across and down. */
    above: [number, number];
    tilt: number;
    width: number;
    seated: [number, number];
    seatedWidth: number;
  }[];
}

interface OnPlate {
  width: number;
  /** When all are taken, a food stays where it is. */
  spots: { above: [number, number]; chair: [number, number] }[];
}

export const web: Places = {
  screen: { width: 1280, height: 800, leastHeight: 780 },
  plate: { radius: 302, fromAbove: 53, fromChair: 60 },
  chair: { tip: 55, zoom: 1.3, leastZoom: 0.88, distance: 1500, time: 1250 },
  served: { width: 150, spots: [{ above: [0, -170], chair: [0, -60] }] },
  edge: {
    width: 84,
    spots: [
      { above: [-168, -178], chair: [-182, -190] },
      { above: [168, -178], chair: [182, -190] },
      { above: [-150, 190], chair: [-246, -92] },
      { above: [150, 190], chair: [246, -92] },
      { above: [0, 236], chair: [246, 10] },
    ],
  },
  edgeWithoutTag: {
    width: 84,
    spots: [
      { above: [-128, -207], chair: [-128, -207] },
      { above: [0, -236], chair: [0, -236] },
      { above: [128, -207], chair: [128, -207] },
      { above: [-150, 190], chair: [-246, -92] },
      { above: [150, 190], chair: [246, -92] },
    ],
  },
  card: { width: 182, largest: 1.25, keepOut: [262, 170, 190], tagAt: 206 },
  close: ["noodles", "meat", "rice", "greens"],
  // prettier-ignore
  foods: [
    { food: "coffee", above: [0.345, 0.12], tilt: 8, width: 134, seated: [-98, -560], seatedWidth: 132 },
    { food: "peppers", above: [0.645, 0.105], tilt: -10, width: 128, seated: [98, -560], seatedWidth: 124 },
    { food: "citrus", above: [0.045, 0.24], tilt: -8, width: 190, seated: [-412, -432], seatedWidth: 152 },
    { food: "greens", above: [0.195, 0.25], tilt: -14, width: 232, seated: [-256, -486], seatedWidth: 188 },
    { food: "eggs", above: [0.045, 0.535], tilt: 6, width: 180, seated: [-556, -350], seatedWidth: 150 },
    { food: "noodles", above: [0.195, 0.635], tilt: -5, width: 292, seated: [-410, 44], seatedWidth: 198 },
    { food: "berries", above: [0.055, 0.855], tilt: 8, width: 190, seated: [-396, 176], seatedWidth: 138 },
    { food: "tomatoes", above: [0.265, 0.905], tilt: -6, width: 178, seated: [-268, 272], seatedWidth: 122 },
    { food: "bread", above: [0.795, 0.215], tilt: 7, width: 216, seated: [262, -486], seatedWidth: 194 },
    { food: "fish", above: [0.945, 0.345], tilt: -14, width: 226, seated: [424, -432], seatedWidth: 184 },
    { food: "meat", above: [0.825, 0.485], tilt: 8, width: 208, seated: [412, -18], seatedWidth: 176 },
    { food: "mushrooms", above: [0.955, 0.61], tilt: -6, width: 190, seated: [562, -346], seatedWidth: 150 },
    { food: "rice", above: [0.8, 0.77], tilt: 5, width: 232, seated: [398, 160], seatedWidth: 168 },
    { food: "chocolate", above: [0.94, 0.88], tilt: 12, width: 162, seated: [446, 272], seatedWidth: 104 },
    { food: "beans", above: [0.665, 0.925], tilt: -8, width: 158, seated: [268, 272], seatedWidth: 118 },
    { food: "nuts", above: [0.395, 0.94], tilt: 10, width: 128, seated: [-446, 272], seatedWidth: 100 },
  ],
};

/** A phone has room for ten. */
export const phone: Places = {
  screen: { width: 390, height: 844, leastHeight: 700 },
  plate: { radius: 180, fromAbove: 45.5, fromChair: 49 },
  chair: { tip: 50, zoom: 1.12, leastZoom: 0.96, distance: 1100, time: 1100 },
  served: { width: 92, spots: [{ above: [0, -108], chair: [0, -32] }] },
  edge: {
    width: 50,
    spots: [
      { above: [-104, -112], chair: [-104, -126] },
      { above: [104, -112], chair: [104, -126] },
      { above: [-78, 132], chair: [-160, -104] },
      { above: [78, 132], chair: [160, -104] },
      { above: [0, 158], chair: [140, 74] },
    ],
  },
  edgeWithoutTag: {
    width: 50,
    spots: [
      { above: [-74, -141], chair: [-74, -141] },
      { above: [0, -159], chair: [0, -159] },
      { above: [74, -141], chair: [74, -141] },
      { above: [-78, 132], chair: [-160, -104] },
      { above: [78, 132], chair: [160, -104] },
    ],
  },
  card: { width: 142, largest: 0.95, keepOut: [152, 112, 150], tagAt: 138 },
  close: ["noodles", "rice", "tomatoes", "greens"],
  // prettier-ignore
  foods: [
    { food: "greens", above: [0.09, 0.15], tilt: -12, width: 138, seated: [-98, -392], seatedWidth: 106 },
    { food: "coffee", above: [0.385, 0.125], tilt: 8, width: 100, seated: [0, -500], seatedWidth: 86 },
    { food: "fish", above: [0.71, 0.15], tilt: -10, width: 152, seated: [100, -392], seatedWidth: 118 },
    { food: "citrus", above: [0.955, 0.245], tilt: 10, width: 124, seated: [160, -262], seatedWidth: 104 },
    { food: "eggs", above: [0.055, 0.7], tilt: -8, width: 112, seated: [-160, -262], seatedWidth: 98 },
    { food: "noodles", above: [0.235, 0.815], tilt: -6, width: 178, seated: [-90, 336], seatedWidth: 100 },
    { food: "tomatoes", above: [0.585, 0.79], tilt: 8, width: 120, seated: [34, 284], seatedWidth: 74 },
    { food: "rice", above: [0.86, 0.725], tilt: 6, width: 150, seated: [132, 246], seatedWidth: 92 },
    { food: "bread", above: [0.66, 0.915], tilt: -6, width: 146, seated: [118, 352], seatedWidth: 98 },
    { food: "berries", above: [0.95, 0.875], tilt: 10, width: 116, seated: [8, 410], seatedWidth: 78 },
  ],
};

/** The table of a friend. The foods they like swap places with those closest to the plate. */
export function forFriend(places: Places, favourites: FoodId[]): Places {
  const foods = places.foods.map((place) => ({ ...place }));
  favourites.forEach((food, i) => {
    const close = foods[places.foods.findIndex((place) => place.food === places.close[i])];
    if (!close) return;
    // A phone doesn't have every food, so there may be nothing to swap.
    const now = foods.find((place) => place.food === food);
    if (now) now.food = close.food;
    close.food = food;
  });
  return { ...places, foods, served: places.edge };
}

/** The table of someone who can write without an invite. */
export const forEveryone = (places: Places): Places => ({ ...places, served: places.edgeWithoutTag });
