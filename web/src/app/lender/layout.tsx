// Role area: lender. Role check is added in the auth phase.
export default function Layout({ children }: LayoutProps<"/lender">) {
  return (
    <div className="min-h-full">
      <header className="border-b px-8 py-4 font-semibold">Switch · Bank partner</header>
      {children}
    </div>
  );
}
