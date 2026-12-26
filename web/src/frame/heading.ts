import { useEffect, useRef } from "react";
import { useNavigationType } from "react-router";

/** Names the browser tab. After turning a page, the keyboard starts at the heading it returns. */
export function useHeading(title: string) {
  const heading = useRef<HTMLHeadingElement>(null);
  const howWeCame = useNavigationType();

  useEffect(() => {
    document.title = `${title} – Bowl & Page`;
    return () => {
      document.title = "Bowl & Page";
    };
  }, [title]);

  useEffect(() => {
    if (howWeCame === "PUSH") heading.current?.focus({ preventScroll: true });
  }, [howWeCame]);

  return heading;
}
