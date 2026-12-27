import { PageTitle } from "@/components/page-title";
import { Shell } from "@/components/shell";
import { requireUser } from "@/lib/auth";
import { AdminHome } from "./admin-home";
import { BankHome } from "./bank-home";

export default function HomePage() {
  return (
    <Shell>
      <Home />
    </Shell>
  );
}

async function Home() {
  const user = await requireUser();

  return (
    <>
      <PageTitle title={`Welcome, ${user.full_name}`} note={user.email} />
      {user.role === "admin" ? <AdminHome /> : <BankHome />}
    </>
  );
}
