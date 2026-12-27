"use client";

import Link from "next/link";
import { usePathname } from "next/navigation";
import { useEffect, useRef } from "react";
import { Icon, type IconName } from "./icon";

export type MenuLink = {
  name: string;
  href: string;
  icon: IconName;
  /** Shown in a small circle, when it isn't 0. */
  waiting?: number;
};

export function MenuLinks({ links }: { links: MenuLink[] }) {
  const pathname = usePathname();
  const nav = useRef<HTMLElement>(null);

  // A phone can't fit every link, so move the current one into view.
  useEffect(() => {
    nav.current
      ?.querySelector("[aria-current]")
      ?.scrollIntoView({ block: "nearest", inline: "center" });
  }, [pathname]);

  return (
    <nav ref={nav} className="flex gap-1 overflow-x-auto lg:flex-col">
      {links.map(({ name, href, icon, waiting = 0 }) => (
        <Link
          key={href}
          href={href}
          aria-current={pathname === href ? "page" : undefined}
          className="flex shrink-0 items-center gap-2.5 rounded-xl px-3 py-2.5 font-medium text-muted hover:bg-box hover:text-ink aria-[current]:bg-brand aria-[current]:font-semibold aria-[current]:text-ink"
        >
          <Icon name={icon} />
          {name}
          {waiting > 0 && (
            <span className="ml-auto rounded-full bg-ink px-2 text-xs leading-5 font-semibold text-white">
              {waiting}
              <span className="sr-only"> waiting</span>
            </span>
          )}
        </Link>
      ))}
    </nav>
  );
}
