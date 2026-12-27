import { type ReactNode, Suspense } from "react";
import { logout } from "@/app/actions";
import { countWaiting, loadApplications } from "@/app/loan-applications/data";
import { requireUser } from "@/lib/auth";
import { roleNames } from "@/lib/roles";
import { Icon } from "./icon";
import { type MenuLink, MenuLinks } from "./menu-links";
import { mutedStyle } from "./styles";

/** Every page after logging in: the menu, with the page next to it. */
export function Shell({ children }: { children: ReactNode }) {
  return (
    <div className="flex flex-1 flex-col lg:flex-row">
      {/* On the left on a computer, at the top on a phone. */}
      <header className="flex flex-col gap-3 border-b border-line px-4 py-4 lg:sticky lg:top-0 lg:h-dvh lg:w-60 lg:shrink-0 lg:gap-6 lg:border-r lg:border-b-0 lg:py-6">
        <Suspense fallback={<Logo />}>
          <Menu />
        </Suspense>
      </header>
      <main className="w-full max-w-6xl min-w-0 flex-1 px-4 py-6 lg:px-9 lg:py-8">
        <Suspense fallback={<p>Loading...</p>}>{children}</Suspense>
      </main>
    </div>
  );
}

function Logo() {
  return <p className="px-3 text-2xl font-bold tracking-tight">Switch</p>;
}

const adminLinks: MenuLink[] = [
  { name: "Banks", href: "/banks", icon: "bank" },
  { name: "Cars", href: "/cars", icon: "car" },
  { name: "Charging", href: "/charging-stations", icon: "charging" },
  { name: "Tasks", href: "/tasks", icon: "tasks" },
  { name: "Invites", href: "/referrals", icon: "invites" },
];

async function Menu() {
  const user = await requireUser();
  const links: MenuLink[] =
    user.role === "admin"
      ? adminLinks
      : [
          {
            name: "Applications",
            href: "/loan-applications",
            icon: "applications",
            waiting: countWaiting(await loadApplications()),
          },
        ];

  return (
    <>
      <Logo />
      <MenuLinks
        links={[
          { name: "Home", href: "/", icon: "home" },
          ...links,
          { name: "Loan products", href: "/loan-products", icon: "loans" },
        ]}
      />
      <div className="flex items-center justify-between gap-4 px-3 lg:mt-auto lg:flex-col lg:items-start lg:border-t lg:border-line lg:pt-4">
        <div className="min-w-0 break-words">
          <p className="font-semibold">{user.full_name}</p>
          <p className={mutedStyle}>
            {user.bank?.name ?? roleNames[user.role]}
          </p>
        </div>
        <form action={logout}>
          <button className="flex items-center gap-2 py-1 font-medium hover:underline">
            <Icon name="logout" />
            Log out
          </button>
        </form>
      </div>
    </>
  );
}
