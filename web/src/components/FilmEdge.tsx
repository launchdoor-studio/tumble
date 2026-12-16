import type { ReactNode } from "react";

/** Mono label used by the secondary pages (404, updates). */
export function Stamp({
  children,
  frame,
  className = "",
}: {
  children: ReactNode;
  frame?: string;
  className?: string;
}) {
  return (
    <span
      className={`inline-flex items-center gap-2 font-mono text-[11px] font-medium uppercase tracking-[0.2em] text-post ${className}`}
    >
      {frame && <span className="text-post/60">{frame}</span>}
      {children}
    </span>
  );
}

/** The airmail edge, used as a divider. */
export function Sprockets({ className = "" }: { className?: string }) {
  return <div className={`airmail h-1.5 w-full rounded-full ${className}`} aria-hidden />;
}
