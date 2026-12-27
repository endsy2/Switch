export const inputStyle =
  "mt-1 h-11 w-full rounded-xl bg-box px-3.5 py-2.5 text-base font-normal placeholder:text-muted";

const buttonStyle =
  "inline-flex items-center justify-center gap-2 font-semibold whitespace-nowrap disabled:opacity-60";

const bigButtonStyle = `${buttonStyle} rounded-xl px-4.5 py-2.5 text-white`;

export const primaryButtonStyle = `${bigButtonStyle} bg-ink hover:bg-ink/85`;

/** For answers that say no to a driver. */
export const dangerButtonStyle = `${bigButtonStyle} bg-bad hover:bg-bad/85`;

export const secondaryButtonStyle = `${buttonStyle} rounded-lg border-[1.5px] border-zinc-300 bg-white px-3 py-1.5 text-sm hover:bg-box`;

export const mutedStyle = "text-sm text-muted";

export const cardStyle = "rounded-2xl border-[1.5px] border-line p-5";
