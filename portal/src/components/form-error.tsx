export function FormError({ message }: { message?: string }) {
  return (
    <p role="alert" className="text-sm font-medium text-bad empty:hidden">
      {message}
    </p>
  );
}
