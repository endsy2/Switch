import type { Metadata } from "next";
import { Suspense } from "react";
import { Header } from "@/components/header";
import { mutedStyle, secondaryButtonStyle } from "@/components/styles";
import { loadAsUser, requireAdmin } from "@/lib/auth";
import { cambodiaDateAndTime, day } from "../loan-applications/dates";
import { setTaskVisible } from "./actions";
import { DayForm } from "./day-form";
import { TaskForm } from "./task-form";
import {
  type DriverDay,
  type EvDriver,
  rewardName,
  type Task,
  taskName,
} from "./types";

export const metadata: Metadata = { title: "Tasks | Switch portal" };

export default function TasksPage() {
  return (
    <main className="mx-auto w-full max-w-3xl flex-1 p-8">
      <Suspense fallback={<p>Loading...</p>}>
        <Tasks />
      </Suspense>
    </main>
  );
}

async function Tasks() {
  const user = await requireAdmin();
  const [tasks, drivers, days] = await Promise.all([
    loadAsUser<Task[]>("/tasks"),
    loadAsUser<EvDriver[]>("/driver-days/drivers"),
    loadAsUser<DriverDay[]>("/driver-days"),
  ]);
  const today = cambodiaDateAndTime(new Date()).date;

  return (
    <>
      <Header user={user} />
      <h1 className="text-2xl font-semibold">Tasks</h1>
      <p className={`mt-1 mb-4 ${mutedStyle}`}>
        Drivers with an EV see the visible ones from their first day. After
        that, a task can&apos;t change.
      </p>
      <details>
        <summary className="cursor-pointer font-medium">Add a task</summary>
        <TaskForm today={today} />
      </details>
      {tasks.length === 0 && (
        <p className={`mt-6 ${mutedStyle}`}>No tasks yet.</p>
      )}
      <ul className="mt-6 flex flex-col gap-4">
        {tasks.map((task) => (
          <TaskCard key={task.id} task={task} today={today} />
        ))}
      </ul>

      <h2 className="mt-12 text-xl font-semibold">Trips and km</h2>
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

function TaskCard({ task, today }: { task: Task; today: string }) {
  const hasStarted = task.starts_on <= today;
  const status = !hasStarted
    ? "Not started"
    : task.ends_on < today
      ? "Ended"
      : "Running";

  return (
    <li className="rounded-lg border border-zinc-300 p-5 dark:border-zinc-700">
      <div className="flex items-start justify-between gap-4">
        <div className="min-w-0">
          <h3 className="text-lg font-semibold">{taskName(task)}</h3>
          <p>{rewardName(task)}</p>
          <p className={mutedStyle}>
            {day(task.starts_on)} to {day(task.ends_on)} · {status} ·{" "}
            {task.is_visible ? "Visible" : "Hidden"}
          </p>
        </div>
        <form action={setTaskVisible.bind(null, task.id, !task.is_visible)}>
          <button className={secondaryButtonStyle}>
            {task.is_visible ? "Hide" : "Show"}
          </button>
        </form>
      </div>
      {!hasStarted && (
        <details className="mt-3">
          <summary className="cursor-pointer text-sm font-medium">Edit</summary>
          <TaskForm task={task} today={today} />
        </details>
      )}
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
            <th className="py-2 pr-4 text-right font-medium">Km</th>
            <th className="py-2 font-medium">Saved by</th>
          </tr>
        </thead>
        <tbody>
          {days.map((item) => (
            <tr
              key={`${item.driver.id} ${item.day}`}
              className="border-t border-zinc-300 dark:border-zinc-700"
            >
              <td className="py-2 pr-4 whitespace-nowrap">{day(item.day)}</td>
              <td className="py-2 pr-4">{item.driver.full_name}</td>
              <td className="py-2 pr-4 text-right">{item.trips}</td>
              <td className="py-2 pr-4 text-right">{item.km}</td>
              <td className="py-2">{item.saved_by?.full_name ?? "Grab"}</td>
            </tr>
          ))}
        </tbody>
      </table>
    </div>
  );
}
