"use client";

import { useActionState } from "react";
import { FormError } from "@/components/form-error";
import { inputStyle, primaryButtonStyle } from "@/components/styles";
import { saveTask } from "./actions";
import { rewardTypeNames, type Task, taskTypeNames } from "./types";

/** Adds a new task, or edits the one it is given. */
export function TaskForm({ task, today }: { task?: Task; today: string }) {
  const [state, action, pending] = useActionState(
    saveTask.bind(null, task?.id ?? null),
    {},
  );
  const values = state.values ?? task;

  return (
    <form action={action} className="group mt-3 grid gap-3 sm:grid-cols-6">
      <Select
        label="What to do"
        name="type"
        names={taskTypeNames}
        defaultValue={values?.type}
      />
      <label className="text-sm font-medium sm:col-span-3">
        Goal (trips or km)
        <input
          name="goal"
          type="number"
          min={1}
          max={100000}
          defaultValue={values?.goal}
          placeholder="500"
          required
          className={inputStyle}
        />
      </label>
      <Select
        label="Reward"
        name="reward_type"
        names={rewardTypeNames}
        defaultValue={values?.reward_type}
      />
      <label className="text-sm font-medium sm:col-span-3">
        How much off (% or $)
        <input
          name="reward_amount"
          type="number"
          min={0.01}
          max={100}
          step={0.01}
          defaultValue={values && Number(values.reward_amount)}
          placeholder="20"
          required
          className={inputStyle}
        />
      </label>
      {/* Hidden when "$ off" is chosen: $1 off is always $1. */}
      <label className="text-sm font-medium group-has-[option[value=dollars]:checked]:hidden sm:col-span-6">
        Up to ($): the most one reward can take off
        <input
          name="reward_max"
          type="number"
          min={0.01}
          max={100}
          step={0.01}
          defaultValue={values?.reward_max ? Number(values.reward_max) : ""}
          placeholder="2"
          className={inputStyle}
        />
      </label>
      <label className="text-sm font-medium sm:col-span-3">
        First day
        <input
          name="starts_on"
          type="date"
          min={today}
          defaultValue={values?.starts_on}
          required
          className={inputStyle}
        />
      </label>
      <label className="text-sm font-medium sm:col-span-3">
        Last day
        <input
          name="ends_on"
          type="date"
          min={today}
          defaultValue={values?.ends_on}
          required
          className={inputStyle}
        />
      </label>
      <div className="flex flex-col items-start gap-2 sm:col-span-6">
        <FormError message={state.error} />
        <div className="flex items-center gap-3">
          <button disabled={pending} className={primaryButtonStyle}>
            {pending ? "Saving..." : task ? "Save changes" : "Add task"}
          </button>
          <span
            role="status"
            className="text-sm text-green-700 dark:text-green-400"
          >
            {state.saved && !pending && (task ? "Saved." : "Task added.")}
          </span>
        </div>
      </div>
    </form>
  );
}

function Select({
  label,
  name,
  names,
  defaultValue,
}: {
  label: string;
  name: string;
  names: Record<string, string>;
  defaultValue?: string;
}) {
  return (
    <label className="text-sm font-medium sm:col-span-3">
      {label}
      <select
        // Without a new key, React doesn't put the chosen one back.
        key={defaultValue}
        name={name}
        defaultValue={defaultValue}
        className={inputStyle}
      >
        {Object.entries(names).map(([value, text]) => (
          <option key={value} value={value}>
            {text}
          </option>
        ))}
      </select>
    </label>
  );
}
