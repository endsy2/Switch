export function FormError({ message }: { message?: string }) {
  return (
    <p
      role="alert"
      className="text-sm text-red-700 empty:hidden dark:text-red-400"
    >
      {message}
    </p>
  );
}
