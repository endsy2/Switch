// PRETEND: this folder is only for the demo. Delete it when a real station comes.
import type { Metadata } from "next";

export const metadata: Metadata = {
  title: "Pretend station",
  robots: { index: false },
};

export default function DemoStationLayout({
  children,
}: LayoutProps<"/demo-station">) {
  return (
    <>
      <p className="bg-amber-100 px-4 py-2 text-center text-sm font-semibold text-amber-950">
        Pretend station, only for the demo
      </p>
      {children}
    </>
  );
}
