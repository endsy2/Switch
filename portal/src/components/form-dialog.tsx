"use client";

import {
  createContext,
  type ReactNode,
  useActionState,
  useContext,
  useId,
  useRef,
} from "react";
import { Icon } from "./icon";
import { primaryButtonStyle, secondaryButtonStyle } from "./styles";

const CloseDialog = createContext<() => void>(() => {});

/** useActionState for a form in a FormDialog. After saving, it closes the pop-up. */
export function useSaveInDialog<State extends { saved?: boolean }>(
  save: (previous: Awaited<State>, form: FormData) => Promise<State>,
) {
  const close = useContext(CloseDialog);

  return useActionState<State, FormData>(async (previous, form) => {
    const state = await save(previous, form);
    if (state.saved) close();
    return state;
  }, {} as Awaited<State>);
}

/** A button that opens a form in a pop-up. */
export function FormDialog({
  label,
  title = label,
  isMain = false,
  children,
}: {
  label: string;
  /** Above the form. The same as the button if it's left out. */
  title?: string;
  /** The page's main button is big and black. */
  isMain?: boolean;
  children: ReactNode;
}) {
  const dialog = useRef<HTMLDialogElement>(null);
  const titleId = useId();
  const close = () => dialog.current?.close();

  return (
    <>
      <button
        type="button"
        onClick={() => dialog.current?.showModal()}
        className={isMain ? primaryButtonStyle : secondaryButtonStyle}
      >
        {isMain && <Icon name="add" />}
        {label}
      </button>
      {/* A click outside doesn't close it, so nothing typed is lost by accident. */}
      <dialog
        ref={dialog}
        aria-labelledby={titleId}
        className="m-auto w-[calc(100%-2rem)] max-w-2xl rounded-3xl p-6 text-left text-base text-ink backdrop:bg-ink/50"
      >
        <h2 id={titleId} className="pr-10 text-xl font-bold break-words">
          {title}
        </h2>
        <CloseDialog value={close}>{children}</CloseDialog>
        <button
          type="button"
          onClick={close}
          aria-label="Close"
          className="absolute top-5 right-5 rounded-full p-1.5 hover:bg-box"
        >
          <Icon name="close" size={24} />
        </button>
      </dialog>
    </>
  );
}
