import type { ReactNode } from "react";
import { Eyebrow, Phone } from "./Bits";

const icon = "h-5 w-5 shrink-0";
const stroke = { fill: "none", stroke: "currentColor", strokeWidth: 1.8, strokeLinecap: "round", strokeLinejoin: "round" } as const;

const LIST: { label: string; icon: ReactNode }[] = [
  {
    label: "Import any photo, or shoot new",
    icon: (
      <svg viewBox="0 0 24 24" className={icon} {...stroke}>
        <rect x="3" y="5" width="18" height="14" rx="3" />
        <circle cx="9" cy="10" r="1.6" />
        <path d="m21 16-5-5-8 8" />
      </svg>
    ),
  },
  {
    label: "21 film looks in four collections",
    icon: (
      <svg viewBox="0 0 24 24" className={icon} {...stroke}>
        <circle cx="9" cy="12" r="5" />
        <circle cx="15" cy="12" r="5" />
      </svg>
    ),
  },
  {
    label: "Original and Film side by side",
    icon: (
      <svg viewBox="0 0 24 24" className={icon} {...stroke}>
        <circle cx="12" cy="12" r="8" />
        <path d="M12 4v16" />
        <path d="M12 4a8 8 0 0 1 0 16" fill="currentColor" />
      </svg>
    ),
  },
  {
    label: "Set how strong each look is",
    icon: (
      <svg viewBox="0 0 24 24" className={icon} {...stroke}>
        <path d="M4 7h10M18 7h2M4 17h4M12 17h8" />
        <circle cx="16" cy="7" r="2" />
        <circle cx="10" cy="17" r="2" />
      </svg>
    ),
  },
  {
    label: "Crop, rotate and straighten",
    icon: (
      <svg viewBox="0 0 24 24" className={icon} {...stroke}>
        <path d="M6 2v14a2 2 0 0 0 2 2h14" />
        <path d="M18 22V8a2 2 0 0 0-2-2H2" />
      </svg>
    ),
  },
  {
    label: "Handwritten notes on postcards",
    icon: (
      <svg viewBox="0 0 24 24" className={icon} {...stroke}>
        <path d="M4 20h4L19 9l-4-4L4 16v4Z" />
        <path d="m13.5 6.5 4 4" />
      </svg>
    ),
  },
];

function Card({ children, className = "" }: { children: ReactNode; className?: string }) {
  return (
    <article className={`relative overflow-hidden rounded-[2rem] border border-ink/8 shadow-[0_30px_60px_-50px_rgba(40,25,10,0.5)] ${className.includes("bg-") ? "" : "bg-card"} ${className}`}>
      {children}
    </article>
  );
}

export default function Features() {
  return (
    <section id="features" className="relative z-10 scroll-mt-24 px-5 py-14 sm:px-8 md:py-20">
      <div className="mx-auto max-w-7xl">
        <div className="mx-auto max-w-3xl text-center">
          <Eyebrow>How it works</Eyebrow>
          <h2 className="mt-5 font-display text-[clamp(2.8rem,6vw,5rem)] leading-[0.96] tracking-[-0.02em] text-ink">
            Pick a photo. Pick a film.
            <span className="block italic text-post">Keep it.</span>
          </h2>
        </div>

        <div className="mt-16 grid gap-5 lg:grid-cols-3">
          {/* Studio: large card */}
          <Card className="lg:col-span-2">
            <div className="grid h-full items-center gap-10 p-8 sm:p-12 md:grid-cols-[0.8fr_1fr]">
              <div className="mx-auto w-[min(62vw,270px)] md:order-2">
                <Phone
                  src="/app/studio-hero.jpg"
                  alt="Tumble's Studio with the Golden Hour look applied to a beach photo and the film picker below."
                  sizes="(min-width: 768px) 270px, 62vw"
                />
              </div>
              <div className="md:order-1">
                <h3 className="font-display text-4xl leading-[1.02] tracking-[-0.01em] text-ink sm:text-[2.75rem]">
                  A small studio,
                  <span className="italic text-post"> no clutter.</span>
                </h3>
                <p className="mt-4 max-w-sm text-[16px] leading-relaxed text-muted">
                  Swipe through films on your own photo and compare it with the original
                  before anything is saved.
                </p>
                <ul className="mt-8 space-y-4">
                  {LIST.map((item) => (
                    <li key={item.label} className="flex items-center gap-3.5 text-[15.5px] font-medium text-ink/85">
                      <span className="grid h-9 w-9 shrink-0 place-items-center rounded-xl bg-paper text-post ring-1 ring-ink/6">{item.icon}</span>
                      {item.label}
                    </li>
                  ))}
                </ul>
              </div>
            </div>
          </Card>

          {/* Crop */}
          <Card className="flex flex-col bg-air text-paper">
            <div className="p-8 pb-0 sm:p-10 sm:pb-0">
              <h3 className="font-display text-[2.5rem] leading-[1.02] tracking-[-0.01em]">
                Cropped for <span className="italic">anywhere.</span>
              </h3>
              <p className="mt-3 text-[16px] leading-relaxed text-paper/70">
                Freeform, or 1:1, 4:5 and 9:16 for posts and stories.
              </p>
            </div>
            <div className="relative mt-10 flex flex-1 items-end justify-center overflow-hidden">
              <Phone
                src="/app/studio-crop.jpg"
                alt="Tumble's crop tool with aspect-ratio presets."
                sizes="240px"
                className="-mb-[38%] w-[64%] max-w-[240px]"
              />
            </div>
          </Card>

          {/* Drawer */}
          <Card className="flex flex-col lg:col-span-1">
            <div className="p-8 pb-0 sm:p-10 sm:pb-0">
              <h3 className="font-display text-[2.5rem] leading-[1.02] tracking-[-0.01em] text-ink">
                A drawer of <span className="italic text-post">prints.</span>
              </h3>
              <p className="mt-3 text-[16px] leading-relaxed text-muted">
                Everything you save is kept by month, like an album. Share it again or
                reopen it with every setting intact.
              </p>
            </div>
            <div className="relative mt-10 flex flex-1 items-end justify-center overflow-hidden">
              <Phone
                src="/app/drawer.jpg"
                alt="Tumble's Drawer showing October's prints and postcards."
                sizes="240px"
                className="-mb-[38%] w-[64%] max-w-[240px]"
              />
            </div>
          </Card>

          {/* Privacy */}
          <Card className="lg:col-span-2 bg-paper-deep">
            <div className="grid h-full gap-10 p-8 sm:p-12 md:grid-cols-[1fr_1fr] md:items-center">
              <div>
                <Eyebrow tone="air">Private by design</Eyebrow>
                <h3 className="mt-4 font-display text-4xl leading-[1.02] tracking-[-0.01em] text-ink sm:text-[2.75rem]">
                  Your photos never
                  <span className="italic text-air"> leave your phone.</span>
                </h3>
                <p className="mt-4 max-w-md text-[16px] leading-relaxed text-muted">
                  Every look is applied on your iPhone. No account needed to edit or
                  save, and no Tumble photo cloud.
                </p>
              </div>
              <ul className="grid grid-cols-2 gap-3 [--hole:var(--color-paper-deep)]">
                {["Processed on device", "No photo cloud", "No feed, no ads", "No subscription"].map((t) => (
                  <li
                    key={t}
                    className="stamp-edge grid aspect-[5/4] place-items-center bg-card p-4 -rotate-1 even:rotate-1 text-center font-display text-[1.35rem] leading-tight text-ink"
                  >
                    {t}
                  </li>
                ))}
              </ul>
            </div>
          </Card>
        </div>
      </div>
    </section>
  );
}
