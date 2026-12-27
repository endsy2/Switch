"use server";

import { refresh } from "next/cache";
import { callBackendAsUser } from "@/lib/auth";

export type TaskFormState = {
  error?: string;
  saved?: boolean;
  /** What was typed, so it isn't lost after an error. */
  values?: {
    type: string;
    goal: string;
    reward_type: string;
    reward_amount: string;
    reward_max: string;
    starts_on: string;
    ends_on: string;
  };
};

export type DayFormState = {
  error?: string;
  saved?: boolean;
  /** After saving, the driver and day stay, to type the next one faster. */
  values?: { driver_id: string; day: string; trips: string; km: string };
};

/** Adds a task, or changes the task with this id. */
export async function saveTask(
  taskId: string | null,
  _previous: TaskFormState,
  form: FormData,
): Promise<TaskFormState> {
  const read = (name: string) => String(form.get(name) ?? "").trim();
  const values = {
    type: read("type"),
    goal: read("goal"),
    reward_type: read("reward_type"),
    reward_amount: read("reward_amount"),
    reward_max: read("reward_max"),
    starts_on: read("starts_on"),
    ends_on: read("ends_on"),
  };
  const isPercent = values.reward_type === "percent";
  if (isPercent && !values.reward_max) {
    return { values, error: "Type the most dollars one reward can take off." };
  }
  if (isPercent && !Number.isInteger(Number(values.reward_amount))) {
    return { values, error: "The percent must be a whole number, like 20." };
  }
  if (values.ends_on < values.starts_on) {
    return { values, error: "The last day is before the first day." };
  }

  const response = await callBackendAsUser(
    taskId ? `/tasks/${encodeURIComponent(taskId)}` : "/tasks",
    {
      method: taskId ? "PUT" : "POST",
      // The maximum is only for percents. It may be typed and then hidden.
      body: { ...values, reward_max: isPercent ? values.reward_max : null },
    },
  );
  if (response.status === 400) {
    return { values, error: "The first day must be today or later." };
  }
  if (response.status === 409) {
    return {
      values,
      error: "This task has started, so it can't change. You can hide it.",
    };
  }
  if (response.status === 422) {
    return { values, error: "Check the details and try again." };
  }
  if (!response.ok) {
    return { values, error: "The service is unavailable. Try again soon." };
  }

  refresh();
  return { saved: true };
}

export async function setTaskVisible(
  taskId: string,
  visible: boolean,
): Promise<void> {
  const response = await callBackendAsUser(
    `/tasks/${encodeURIComponent(taskId)}/visibility`,
    { method: "PUT", body: { is_visible: visible } },
  );
  if (!response.ok) throw new Error(`Backend returned ${response.status}`);
  refresh();
}

/** Adds what a driver drove on one day, or replaces it. */
export async function saveDay(
  _previous: DayFormState,
  form: FormData,
): Promise<DayFormState> {
  const read = (name: string) => String(form.get(name) ?? "").trim();
  const values = {
    driver_id: read("driver_id"),
    day: read("day"),
    trips: read("trips"),
    km: read("km"),
  };

  const response = await callBackendAsUser(
    `/driver-days/${encodeURIComponent(values.driver_id)}/${encodeURIComponent(values.day)}`,
    { method: "PUT", body: { trips: values.trips, km: values.km } },
  );
  if (response.status === 400) {
    return { values, error: "That day hasn't happened yet." };
  }
  if (response.status === 404) {
    return { values, error: "Choose a driver from the list." };
  }
  if (response.status === 422) {
    return { values, error: "Check the numbers and try again." };
  }
  if (!response.ok) {
    return { values, error: "The service is unavailable. Try again soon." };
  }

  refresh();
  return { saved: true, values: { ...values, trips: "", km: "" } };
}
