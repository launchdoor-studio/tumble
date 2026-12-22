import type { ReactNode } from "react";
import { Eyebrow, Phone } from "./Bits";

const icon = "h-5 w-5 shrink-0";
const stroke = { fill: "none", stroke: "currentColor", strokeWidth: 1.8, strokeLinecap: "round", strokeLinejoin: "round" } as const;

const LIST: { label: string; icon: ReactNode }[] = [
  {
    label: "Or start from a photo in your library",
    icon: (
      <svg viewBox="0 0 24 24" className={icon} {...stroke}>
        <rect x="3" y="5" width="18" height="14" rx="3" />
        <circle cx="9" cy="10" r="1.6" />
        <path d="m21 16-5-5-8 8" />
      </svg>
    ),
  },
  {
    label: "Change the film, or layer a second on top",
    icon: (
      <svg viewBox="0 0 24 24" className={icon} {...stroke}>
        <circle cx="9" cy="12" r="5" />
        <circle cx="15" cy="12" r="5" />
      </svg>
    ),
  },
  {
    label: "Set its strength and watch it change",
    icon: (
      <svg viewBox="0 0 24 24" className={icon} {...stroke}>
        <path d="M4 7h10M18 7h2M4 17h4M12 17h8" />
        <circle cx="16" cy="7" r="2" />
        <circle cx="10" cy="17" r="2" />
      </svg>
    ),
  },
  {
    label: "Compare with the original",
    icon: (
      <svg viewBox="0 0 24 24" className={icon} {...stroke}>
        <circle cx="12" cy="12" r="8" />
        <path d="M12 4v16" />
        <path d="M12 4a8 8 0 0 1 0 16" fill="currentColor" />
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
];

/** The three steps of the camera, each shown on its real 3.2 screen. */
const STEPS = [
  {
    n: "01",
    title: "Load a film",
    body: "Pick a box from the film shelf. The camera shoots with that film until you change it. Six films are free.",
    src: "/app/camera-loaded.jpg",
    alt: "Postie's camera with Warm Archive film loaded, shown on the Film button and above the viewfinder.",
  },
  {
    n: "02",
    title: "Watch it print",
    body: "Take the shot and the print slides out of the camera, then develops in front of you.",
    src: "/app/camera-print.jpg",
    alt: "Postie's camera with a print coming out of the slot, still developing.",
  },
  {
    n: "03",
    title: "Write on the back",
    body: "Turn the print over: a message in your hand, a place on the postmark, a stamp. Save both sides.",
    src: "/app/postcard-back.jpg",
    alt: "The back of a Postie postcard with a handwritten message, a Lisbon postmark and an Air Mail stamp.",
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
            Load a film. Take the shot.
            <span className="block italic text-post">Send it.</span>
          </h2>
        </div>

        <ol className="mt-16 grid gap-5 md:grid-cols-3">
          {STEPS.map((step) => (
            <li key={step.n} className="flex">
              <Card className="flex w-full flex-col">
                <div className="p-8 pb-0 sm:p-10 sm:pb-0">
                  <span className="font-mono text-[12px] font-medium tracking-[0.2em] text-post-deep">{step.n}</span>
                  <h3 className="mt-3 font-display text-[2.3rem] leading-[1.02] tracking-[-0.01em] text-ink">{step.title}</h3>
                  <p className="mt-3 text-[16px] leading-relaxed text-muted">{step.body}</p>
                </div>
                <div className="relative mt-10 flex flex-1 items-end justify-center overflow-hidden">
                  <Phone src={step.src} alt={step.alt} sizes="(min-width: 768px) 240px, 64vw" className="-mb-[30%] w-[64%] max-w-[250px]" />
                </div>
              </Card>
            </li>
          ))}
        </ol>

        <div className="mt-5 grid gap-5 lg:grid-cols-3">
          {/* Adjust: large card */}
          <Card className="lg:col-span-2">
            <div className="grid h-full items-center gap-10 p-8 sm:p-12 md:grid-cols-[0.8fr_1fr]">
              <div className="mx-auto w-[min(62vw,270px)] md:order-2">
                <Phone
                  src="/app/adjust-layers.jpg"
                  alt="Postie's Adjust screen with Warm Archive layered on top of Everyday on a flower-market photo."
                  sizes="(min-width: 768px) 270px, 62vw"
                />
              </div>
              <div className="md:order-1">
                <h3 className="font-display text-4xl leading-[1.02] tracking-[-0.01em] text-ink sm:text-[2.75rem]">
                  Change your mind
                  <span className="italic text-post"> later.</span>
                </h3>
                <p className="mt-4 max-w-sm text-[16px] leading-relaxed text-muted">
                  Every print can be adjusted before it&rsquo;s saved, on the photo itself.
                </p>
                <ul className="mt-8 space-y-4">
                  {LIST.map((item) => (
                    <li key={item.label} className="flex items-center gap-3.5 text-[15.5px] font-medium text-ink/85">
                      <span className="grid h-9 w-9 shrink-0 place-items-center rounded-xl bg-paper text-post-deep ring-1 ring-ink/6">{item.icon}</span>
                      {item.label}
                    </li>
                  ))}
                </ul>
              </div>
            </div>
          </Card>

          {/* Collection */}
          <Card className="flex flex-col lg:col-span-1">
            <div className="p-8 pb-0 sm:p-10 sm:pb-0">
              <h3 className="font-display text-[2.5rem] leading-[1.02] tracking-[-0.01em] text-ink">
                Every print, <span className="italic text-post">kept.</span>
              </h3>
              <p className="mt-3 text-[16px] leading-relaxed text-muted">
                Everything you save goes into your Collection, kept by month like an
                album. Share a print again, or reopen it to edit.
              </p>
            </div>
            <div className="relative mt-10 flex flex-1 items-end justify-center overflow-hidden">
              <Phone
                src="/app/collection.jpg"
                alt="Postie's Collection showing October's prints and postcards."
                sizes="240px"
                className="-mb-[38%] w-[64%] max-w-[240px]"
              />
            </div>
          </Card>

          {/* Privacy */}
          <Card className="lg:col-span-3 bg-paper-deep">
            <div className="grid h-full gap-10 p-8 sm:p-12 lg:grid-cols-[0.9fr_1.1fr] lg:items-center">
              <div>
                <Eyebrow tone="air">Private by design</Eyebrow>
                <h3 className="mt-4 font-display text-4xl leading-[1.02] tracking-[-0.01em] text-ink sm:text-[2.75rem]">
                  Your photos never
                  <span className="italic text-air"> leave your phone.</span>
                </h3>
                <p className="mt-4 max-w-md text-[16px] leading-relaxed text-muted">
                  Every look is applied on your iPhone. No account needed to edit or
                  save, and no Postie photo cloud.
                </p>
              </div>
              <ul className="grid grid-cols-2 gap-3 lg:grid-cols-4 [--hole:var(--color-paper-deep)]">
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
