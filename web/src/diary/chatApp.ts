/** How some chat apps name themselves when a link opens inside them. */
const names =
  /MicroMessenger|WeChat|FBAN|FBAV|FB_IAB|Instagram|Messenger|Line\/|KAKAOTALK|QQ\/|Weibo|xhsdiscover|Telegram|WhatsApp|Snapchat|LinkedInApp|BytedanceWebview|musical_ly/i;

/**
 * Is this page open inside another app? Google doesn't let anyone sign in there, and what they
 * write would stay behind in it. Some apps don't tell, so the list grows when we find one.
 */
export function isInsideAnApp(browser: string): boolean {
  if (names.test(browser)) return true;
  // Android says it of every page inside an app.
  if (/; wv\)/.test(browser)) return true;
  // On an iPhone, every real browser also says "Safari/".
  return /iPhone|iPad|iPod/.test(browser) && /AppleWebKit/.test(browser) && !/Safari\//.test(browser);
}
