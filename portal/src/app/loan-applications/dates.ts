// The server and the bank's computer may be set to another country, so the time zone
// is always Cambodia's.
const timeZone = "Asia/Phnom_Penh";

const dayFormat = new Intl.DateTimeFormat("en-GB", {
  dateStyle: "medium",
  timeZone,
});

/** "5 Jan 2027" */
export function day(date: string): string {
  return dayFormat.format(new Date(date));
}

const meetingFormat = new Intl.DateTimeFormat("en-GB", {
  weekday: "short",
  day: "numeric",
  month: "short",
  year: "numeric",
  hour: "2-digit",
  minute: "2-digit",
  timeZone,
});

/** "Tue, 5 Jan 2027, 09:00" */
export function meetingTime(date: string): string {
  return meetingFormat.format(new Date(date));
}

// Sweden writes "2027-01-05 09:00", which is what date and time boxes need.
const boxFormat = new Intl.DateTimeFormat("sv-SE", {
  dateStyle: "short",
  timeStyle: "short",
  timeZone,
});

export function cambodiaDateAndTime(date: Date): {
  date: string;
  time: string;
} {
  const [day, time] = boxFormat.format(date).split(" ");
  return { date: day, time };
}

/** The other way around. Cambodia is always 7 hours ahead of UTC. */
export function fromCambodia(date: string, time: string): string {
  return `${date}T${time}:00+07:00`;
}
