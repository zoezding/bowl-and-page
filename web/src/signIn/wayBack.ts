// Someone who came from the Food Almanac goes back to the page they were on, also when they sign in. Google's
// pages come in between, so the router can't remember it.

const place = "bowl-and-page.back";

/** Only a page of the book. Everyone else goes on in Today. */
export function rememberPage(page?: string) {
  try {
    if (page?.startsWith("/almanac")) sessionStorage.setItem(place, page);
    else sessionStorage.removeItem(place);
  } catch {
    // Then they land in Today.
  }
}

export const forgetPage = () => rememberPage();

export function rememberedPage() {
  try {
    return sessionStorage.getItem(place) ?? undefined;
  } catch {
    return undefined;
  }
}
