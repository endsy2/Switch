import { NumberBox } from "@/components/number-box";
import { loadAsUser } from "@/lib/auth";
import type { Car } from "./cars/types";
import type { Station } from "./charging-stations/types";
import { cambodiaDateAndTime } from "./loan-applications/dates";
import type { Bank, LoanProduct } from "./loan-products/types";
import type { Referrals } from "./referrals/types";
import { type Task, taskStatus } from "./tasks/types";

export async function AdminHome() {
  const [banks, cars, stations, tasks, { referrals }, products] =
    await Promise.all([
      loadAsUser<Bank[]>("/banks"),
      loadAsUser<Car[]>("/cars"),
      loadAsUser<Station[]>("/charging-stations"),
      loadAsUser<Task[]>("/tasks"),
      loadAsUser<Referrals>("/referrals"),
      loadAsUser<LoanProduct[]>("/loan-products"),
    ]);
  const today = cambodiaDateAndTime(new Date()).date;
  const running = tasks.filter(
    (task) => task.is_visible && taskStatus(task, today) === "Running",
  );
  const countVisible = (items: { is_active: boolean }[]) =>
    items.filter((item) => item.is_active).length;

  return (
    <div className="grid grid-cols-2 gap-3 sm:gap-4 xl:grid-cols-3">
      <NumberBox number={banks.length} name="Banks" href="/banks" />
      <NumberBox number={countVisible(cars)} name="Visible cars" href="/cars" />
      <NumberBox
        number={countVisible(stations)}
        name="Visible charging stations"
        href="/charging-stations"
      />
      <NumberBox number={running.length} name="Tasks running" href="/tasks" />
      <NumberBox
        number={referrals.length}
        name="Invited friends with a loan"
        href="/referrals"
      />
      <NumberBox
        number={countVisible(products)}
        name="Visible loan products"
        href="/loan-products"
      />
    </div>
  );
}
