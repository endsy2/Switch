import type { Metadata } from "next";
import localFont from "next/font/local";
import "./globals.css";

// Has Khmer letters too.
const kantumruy = localFont({
  src: "./fonts/KantumruyPro.ttf",
  variable: "--font-kantumruy",
  weight: "100 700",
});

export const metadata: Metadata = {
  title: "Switch portal",
  description: "Portal for the admin team and partner banks",
};

export default function RootLayout({ children }: LayoutProps<"/">) {
  return (
    <html lang="en" className={`${kantumruy.variable} h-full antialiased`}>
      <body className="flex min-h-full flex-col font-sans">{children}</body>
    </html>
  );
}
