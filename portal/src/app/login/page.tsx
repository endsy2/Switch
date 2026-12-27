import type { Metadata } from "next";
import { Welcome } from "@/components/welcome";
import { LoginForm } from "./login-form";

export const metadata: Metadata = { title: "Log in | Switch portal" };

export default function LoginPage() {
  return (
    <Welcome>
      <h1 className="mb-6 text-3xl font-bold tracking-tight">Log in</h1>
      <LoginForm />
    </Welcome>
  );
}
