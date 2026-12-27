import type { Metadata } from "next";
import { FormDialog } from "@/components/form-dialog";
import { PageTitle } from "@/components/page-title";
import { Pill } from "@/components/pill";
import { Shell } from "@/components/shell";
import { mutedStyle, secondaryButtonStyle } from "@/components/styles";
import { loadAsUser, requireAdmin } from "@/lib/auth";
import { cambodiaDateAndTime, day } from "../loan-applications/dates";
import { setTaskVisible } from "./actions";
import { DayForm } from "./day-form";
import { TaskForm } from "./task-form";
import {
  type DriverDay,
  type EvDriver,
  rewardParts,
  type Task,
  taskName,
  taskStatus,
} from "./types";

export const metadata: Metadata = { title: "Tasks | Switch portal" };

export default function TasksPage() {
  return (
    <Shell>
      <Tasks />
    </Shell>
  );
}

async function Tasks() {
  await requireAdmin();
  const [tasks, drivers, days] = await Promise.all([
    loadAsUser<Task[]>("/tasks"),
    loadAsUser<EvDriver[]>("/driver-days/drivers"),
    loadAsUser<DriverDay[]>("/driver-days"),
  ]);
  const today = cambodiaDateAndTime(new Date()).date;

  return (
    <>
      <PageTitle
        title="Tasks"
        note="Drivers with an EV see the visible ones from their first day. After that, a task can't change."
      >
        <FormDialog label="Add a task" isMain>
          <TaskForm today={today} />
        </FormDialog>
      </PageTitle>
      {tasks.length === 0 && <p className={mutedStyle}>No tasks yet.</p>}
      <ul className="grid gap-4 md:grid-cols-2">
        {tasks.map((task) => (
          <TaskCard key={task.id} task={task} today={today} />
        ))}
      </ul>

      <h2 className="mt-10 text-xl font-bold">Trips and km</h2>
      <p className={`mt-1 ${mutedStyle}`}>
        Every task adds up these days. To fix a mistake, save the same driver
        and day again.
      </p>
      {drivers.length === 0 ? (
        <p className="mt-3">No drivers with an EV yet.</p>
      ) : (
        <DayForm drivers={drivers} today={today} />
      )}
      {days.length > 0 && <DaysTable days={days} />}
    </>
  );
}

/** Looks like the coupon that drivers see. */
function TaskCard({ task, today }: { task: Task; today: string }) {
  const status = taskStatus(task, today);
  const reward = rewardParts(task);

  return (
    <li className="flex rounded-2xl bg-box">
      <div className="flex w-32 shrink-0 flex-col justify-center border-r-2 border-dashed border-white p-3 text-center">
        <p className="text-3xl font-bold tracking-tight">{reward.amount}</p>
        <p className={mutedStyle}>{reward.rest}</p>
      </div>
      <div className="min-w-0 flex-1 p-4">
        <h3 className="text-lg font-semibold">{taskName(task)}</h3>
        <p className={mutedStyle}>
          {day(task.starts_on)} to {day(task.ends_on)}
        </p>
        <div className="mt-3 flex flex-wrap items-center gap-2">
          <Pill color={status === "Running" ? "green" : "grey"}>{status}</Pill>
          {!task.is_visible && <Pill color="grey">Hidden</Pill>}
          <div className="ml-auto flex gap-2">
            {status === "Not started" && (
              <FormDialog label="Edit" title={`Edit "${taskName(task)}"`}>
                <TaskForm task={task} today={today} />
              </FormDialog>
            )}
            <form action={setTaskVisible.bind(null, task.id, !task.is_visible)}>
              <button className={secondaryButtonStyle}>
                {task.is_visible ? "Hide" : "Show"}
              </button>
            </form>
          </div>
        </div>
      </div>
    </li>
  );
}

/** The latest days, newest first. */
function DaysTable({ days }: { days: DriverDay[] }) {
  return (
    <div className="mt-6 overflow-x-auto">
      <table className="w-full text-left">
        <thead className={mutedStyle}>
          <tr>
            <th className="py-2 pr-4 font-medium">Day</th>
            <th className="py-2 pr-4 font-medium">Driver</th>
            <th className="py-2 pr-4 text-right font-medium">Trips</th>
            <th className="py-2 pr-8 text-right font-medium">Km</th>
            <th className="py-2 font-medium">Saved by</th>
          </tr>
        </thead>
        <tbody>
          {days.map((item) => (
            <tr
              key={`${item.driver.id} ${item.day}`}
              className="border-t border-line"
            >
              <td className="py-3 pr-4 whitespace-nowrap">{day(item.day)}</td>
              <td className="py-3 pr-4 font-semibold">
                {item.driver.full_name}
              </td>
              <td className="py-3 pr-4 text-right">{item.trips}</td>
              <td className="py-3 pr-8 text-right">{item.km}</td>
              <td className="py-3">{item.saved_by?.full_name ?? "Grab"}</td>
            </tr>
          ))}
        </tbody>
      </table>
    </div>
  );
}
