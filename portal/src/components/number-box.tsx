import Link from "next/link";

/** A big number that opens the page it is about. */
export function NumberBox({
  number,
  name,
  href,
  isGreen = false,
}: {
  number: number;
  name: string;
  href: string;
  /** For something to do now. */
  isGreen?: boolean;
}) {
  return (
    <Link
      href={href}
      className={`rounded-2xl p-4 sm:p-5 hover:outline-2 hover:outline-ink ${isGreen ? "bg-brand" : "bg-box"}`}
    >
      <p className="text-5xl leading-none font-bold tracking-tight">{number}</p>
      <p className="mt-2">{name}</p>
    </Link>
  );
}
