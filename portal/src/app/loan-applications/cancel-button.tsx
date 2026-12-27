import { secondaryButtonStyle } from "@/components/styles";

export function CancelButton({
  cancel,
  pending,
}: {
  cancel: () => void;
  pending: boolean;
}) {
  return (
    <button
      type="button"
      onClick={cancel}
      disabled={pending}
      className={secondaryButtonStyle}
    >
      Cancel
    </button>
  );
}
