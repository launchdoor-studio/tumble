"use client";

import { useState, type FormEvent } from "react";

type Status = "idle" | "submitting" | "success" | "error";

const EMAIL_RE = /^[^\s@]+@[^\s@]+\.[^\s@]+$/;

export default function WaitlistForm() {
  const [email, setEmail] = useState("");
  const [company, setCompany] = useState(""); // honeypot
  const [status, setStatus] = useState<Status>("idle");
  const [message, setMessage] = useState("");

  async function handleSubmit(e: FormEvent<HTMLFormElement>) {
    e.preventDefault();
    if (status === "submitting") return;

    const trimmed = email.trim();
    if (!EMAIL_RE.test(trimmed)) {
      setStatus("error");
      setMessage("Please enter a valid email address.");
      return;
    }

    setStatus("submitting");
    setMessage("");

    try {
      const res = await fetch("/api/waitlist", {
        method: "POST",
        headers: { "Content-Type": "application/json" },
        body: JSON.stringify({ email: trimmed, company }),
      });
      const data = (await res.json().catch(() => ({}))) as {
        ok?: boolean;
        error?: string;
      };

      if (res.ok && data.ok) {
        setStatus("success");
        setMessage(
          "You're on the update list. We'll email you occasional Postie notes.",
        );
        setEmail("");
      } else {
        setStatus("error");
        setMessage(data.error ?? "Something went wrong. Please try again.");
      }
    } catch {
      setStatus("error");
      setMessage("Network error. Please try again.");
    }
  }

  if (status === "success") {
    return (
      <div
        className="animate-fade-up w-full rounded-2xl border border-ink/25 bg-ink/10 px-6 py-5 text-center backdrop-blur-sm"
        role="status"
        aria-live="polite"
      >
        <p className="font-display text-xl text-ink">You&rsquo;re on the list.</p>
        <p className="mt-1 text-sm text-ink/70">
          We&rsquo;ll email you occasional Postie notes and app updates.
        </p>
      </div>
    );
  }

  return (
    <form id="waitlist" onSubmit={handleSubmit} noValidate className="w-full">
      <label htmlFor="email" className="mb-3 block text-sm font-medium text-ink/85">
        Get occasional Postie notes and app updates.
      </label>

      {/* Honeypot: visually hidden, off the tab order. Bots fill it, humans don't. */}
      <div aria-hidden="true" className="absolute left-[-9999px] h-0 w-0 overflow-hidden">
        <label htmlFor="company">Company</label>
        <input
          id="company"
          name="company"
          type="text"
          tabIndex={-1}
          autoComplete="off"
          value={company}
          onChange={(e) => setCompany(e.target.value)}
        />
      </div>

      <div className="flex flex-col gap-2 rounded-[1.65rem] border border-ink/15 bg-ink/[0.08] p-1.5 shadow-[0_22px_60px_-32px_rgba(0,0,0,0.95)] backdrop-blur-md sm:flex-row sm:rounded-full">
        <input
          id="email"
          name="email"
          type="email"
          inputMode="email"
          autoComplete="email"
          placeholder="you@email.com"
          value={email}
          onChange={(e) => {
            setEmail(e.target.value);
            if (status === "error") setStatus("idle");
          }}
          aria-invalid={status === "error"}
          aria-describedby="waitlist-status"
          className="w-full flex-1 rounded-full border border-ink/20 bg-ink/95 px-5 py-3.5 text-base text-ink shadow-inner outline-none transition placeholder:text-ink/40 focus:border-post focus:ring-2 focus:ring-post/55"
        />
        <button
          type="submit"
          disabled={status === "submitting"}
          className="min-w-[10.5rem] shrink-0 rounded-full bg-post px-6 py-3.5 text-center text-base font-semibold text-on-post shadow-[0_14px_32px_-18px_rgba(244,85,11,0.9)] transition-colors hover:bg-card focus:outline-none focus:ring-2 focus:ring-ink/80 focus:ring-offset-2 focus:ring-offset-paper disabled:cursor-wait disabled:opacity-80"
        >
          {status === "submitting" ? "Joining…" : "Get updates"}
        </button>
      </div>

      <p
        id="waitlist-status"
        aria-live="polite"
        className={`mt-3 min-h-[1.25rem] text-sm ${
          status === "error" ? "text-post" : "text-ink/60"
        }`}
      >
        {status === "error"
          ? message
          : "No spam. Just occasional release notes from Postie."}
      </p>
    </form>
  );
}
