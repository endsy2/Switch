"use client";

import { useRouter } from "next/navigation";
import { useEffect } from "react";

/**
 * Loads the page's data again every few seconds, to see whether something changed. Not
 * while the page is in the background, but right away when someone comes back to it.
 */
export function KeepChecking({ seconds = 3 }: { seconds?: number }) {
  const router = useRouter();

  useEffect(() => {
    function check() {
      if (document.visibilityState === "visible") router.refresh();
    }
    const timer = setInterval(check, seconds * 1000);
    document.addEventListener("visibilitychange", check);
    return () => {
      clearInterval(timer);
      document.removeEventListener("visibilitychange", check);
    };
  }, [router, seconds]);

  return null;
}
