// Role area: admin. Role check is added in the auth phase.
export default function Layout({ children }: LayoutProps<"/admin">) {
  return (
    <div className="min-h-full">
      <header className="border-b px-8 py-4 font-semibold">Switch · Admin</header>
      {children}
    </div>
  );
}
