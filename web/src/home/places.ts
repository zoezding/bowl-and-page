import type { FoodId } from "./foods";

/**
 * Where everything is, for one size of screen. You see the table from above at first, and
 * from a chair once you sit down. Points on the table count from its middle, and down is
 * towards you.
 */
export interface Places {
  /**
   * The screen that these numbers were drawn for. In a window lower than `leastHeight`
   * everything gets smaller together, so nobody has to scroll.
   */
  screen: { width: number; height: number; leastHeight: number };
  /** How far down the screen the middle of the table is, in percent. */
  middle: { fromAbove: number; fromChair: number };
  bowl: {
    /** Of its opening. */
    radius: number;
    /** Of the ring it stands on. */
    foot: number;
    height: number;
    /** From the chair it stands this much closer to you, so its opening is in the middle. */
    closer: number;
  };
  chair: {
    /** How far the table tips, in degrees. */
    tip: number;
    zoom: number;
    /** The words need a bowl of this size, so the zoom shrinks no further on a small screen. */
    leastZoom: number;
    /** From your eye to the table. */
    distance: number;
    /** How long sitting down takes, in milliseconds. */
    time: number;
  };
  /** Where a food stands in the bowl, counted from the middle of its opening. */
  served: { width: number; fromAbove: number; fromChair: number };
  /** The small card under a food. `keepOut` is the room the words need: to each side, up, and down. */
  card: { width: number; largest: number; keepOut: [number, number, number] };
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

export const web: Places = {
  screen: { width: 1280, height: 800, leastHeight: 780 },
  middle: { fromAbove: 53, fromChair: 60 },
  bowl: { radius: 224, foot: 82, height: 205, closer: 196 },
  chair: { tip: 55, zoom: 1.3, leastZoom: 0.88, distance: 1500, time: 1250 },
  served: { width: 112, fromAbove: -88, fromChair: -12 },
  card: { width: 182, largest: 1.25, keepOut: [262, 170, 190] },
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
  middle: { fromAbove: 45.5, fromChair: 49 },
  bowl: { radius: 141, foot: 50, height: 156, closer: 154 },
  chair: { tip: 50, zoom: 1.12, leastZoom: 0.96, distance: 1100, time: 1100 },
  served: { width: 74, fromAbove: -56, fromChair: -14 },
  card: { width: 142, largest: 0.95, keepOut: [152, 112, 150] },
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
