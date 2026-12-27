/** Where this browser is, such as "America/Vancouver". */
export const zoneHere = Intl.DateTimeFormat().resolvedOptions().timeZone;

/** Every time zone by its city, from A to Z, with the one they have even if this browser doesn't know it. */
export const zones = (theirs: string) =>
  [...new Set([...Intl.supportedValuesOf("timeZone"), theirs])]
    .map((id) => ({ id, name: [city(id), inWords(id)].filter(Boolean).join(", ") }))
    .sort((a, b) => a.name.localeCompare(b.name));

const city = (id: string) => id.split("/").at(-1)!.replaceAll("_", " ");

/** Such as "Pacific Time". Empty for one that has no name. */
const inWords = (id: string) =>
  new Intl.DateTimeFormat("en-US", { timeZone: id, timeZoneName: "longGeneric" })
    .formatToParts()
    .find(({ type }) => type === "timeZoneName")?.value ?? "";
