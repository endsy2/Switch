import Link from "next/link";
import { logout } from "@/app/actions";
import type { User } from "@/lib/auth";
import { secondaryButtonStyle } from "./styles";

export function Header({ user }: { user: User }) {
  return (
    <header className="mb-8 flex items-center gap-6 border-b border-zinc-300 pb-4 dark:border-zinc-700">
      <nav className="flex flex-1 gap-5 font-medium">
        <Link href="/" className="hover:underline">
          Home
        </Link>
        {user.role !== "admin" && (
          <Link href="/loan-applications" className="hover:underline">
            Applications
          </Link>
        )}
        {user.role === "admin" && (
          <>
            <Link href="/banks" className="hover:underline">
              Banks
            </Link>
            <Link href="/cars" className="hover:underline">
              Cars
            </Link>
            <Link href="/charging-stations" className="hover:underline">
              Charging
            </Link>
            <Link href="/tasks" className="hover:underline">
              Tasks
            </Link>
            <Link href="/referrals" className="hover:underline">
              Invites
            </Link>
          </>
        )}
        <Link href="/loan-products" className="hover:underline">
          Loan products
        </Link>
      </nav>
      <form action={logout}>
        <button className={secondaryButtonStyle}>Log out</button>
      </form>
    </header>
  );
}
