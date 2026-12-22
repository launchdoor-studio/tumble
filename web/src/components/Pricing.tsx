import Image from "next/image";
import { Eyebrow } from "./Bits";

/** The four collections as film cartons. Names match TumbleKit/Filter/FilmStock.swift. */
const PACKS = [
  { name: "Core", count: 6, blurb: "Everyday colour", box: "bg-sun", ink: "text-ink", free: true, filter: "sepia(0.3) saturate(1.1)" },
  { name: "Ninety-Six", count: 5, blurb: "Flash & date stamps", box: "bg-post", ink: "text-on-post", free: false, filter: "saturate(1.25) contrast(1.12) sepia(0.15)" },
  { name: "Darkroom", count: 5, blurb: "Black & white", box: "bg-ink", ink: "text-paper", free: false, filter: "grayscale(1) contrast(1.15)" },
  { name: "Long Summer", count: 5, blurb: "Leaks & golden hours", box: "bg-air", ink: "text-white", free: false, filter: "sepia(0.25) saturate(1.2) brightness(1.05)" },
];

const FREE = ["6 films (Core)", "The camera and your photo library", "Film on top, strength, crop", "All 4 postcard frames", "Notes, messages, postmarks and stamps", "Your Collection"];
const COMPLETE = ["Everything in Free", "All 21 films", "Ninety-Six, Darkroom and Long Summer", "Restore any time"];

function Check({ light = false }: { light?: boolean }) {
  return (
    <svg viewBox="0 0 20 20" className={`mt-0.5 h-5 w-5 shrink-0 ${light ? "text-post" : "text-post-deep"}`} aria-hidden="true">
      <path d="m5 10.5 3 3 7-7" fill="none" stroke="currentColor" strokeWidth="2.2" strokeLinecap="round" strokeLinejoin="round" />
    </svg>
  );
}

export default function Pricing() {
  return (
    <section id="pricing" className="relative z-10 scroll-mt-24 px-5 py-14 sm:px-8 md:py-20">
      <div className="mx-auto max-w-7xl">
        <div className="mx-auto max-w-3xl text-center">
          <Eyebrow>Pricing</Eyebrow>
          <h2 className="mt-5 font-display text-[clamp(2.8rem,6vw,5rem)] leading-[0.96] tracking-[-0.02em] text-ink">
            Free to start.
            <span className="block italic text-post">Yours to keep.</span>
          </h2>
          <p className="mx-auto mt-6 max-w-xl text-lg leading-relaxed text-muted">
            Make as many photos and postcards as you like. Unlock the whole film shelf
            with one payment, never a renewal.
          </p>
        </div>

        {/* Film shelf */}
        <ul className="mx-auto mt-16 grid max-w-5xl grid-cols-2 gap-x-6 gap-y-10 sm:grid-cols-4">
          {PACKS.map((pack, i) => (
            <li key={pack.name} className="group flex flex-col items-center text-center">
              <div className={`relative w-full max-w-[200px] transition duration-500 group-hover:-translate-y-2 ${["-rotate-3", "rotate-2", "-rotate-1", "rotate-3"][i]}`}>
                {/* print peeking out of the carton */}
                <div className="absolute inset-x-[14%] -top-[18%] aspect-square rounded-[3px] bg-stock p-[6%] shadow-md">
                  <div className="relative h-full w-full overflow-hidden">
                    <Image src="/editorial/flower-walk-everyday.jpg" alt="" fill sizes="140px" className="object-cover" style={{ filter: pack.filter }} />
                  </div>
                </div>
                <div className={`relative flex aspect-[4/5] flex-col justify-between rounded-[10px] p-4 shadow-[0_24px_40px_-24px_rgba(40,25,10,0.7)] ${pack.box} ${pack.ink}`}>
                  <div className="flex items-start justify-between">
                    <span className="font-display text-6xl leading-none">{pack.count}</span>
                    <span className="rounded-full border border-current/40 px-2 py-0.5 font-mono text-[10px] uppercase tracking-[0.12em] opacity-80">
                      {pack.free ? "Free" : "Complete"}
                    </span>
                  </div>
                  <div className="text-left">
                    <div className="font-mono text-[10px] uppercase tracking-[0.16em] opacity-70">Looks</div>
                    <div className="mt-1 font-display text-[1.65rem] leading-none italic">{pack.name}</div>
                  </div>
                  <div className="pointer-events-none absolute inset-y-0 right-[10%] w-px bg-current opacity-15" aria-hidden />
                </div>
              </div>
              <p className="mt-5 text-[15px] text-muted">{pack.blurb}</p>
            </li>
          ))}
        </ul>

        {/* Tiers */}
        <div className="mx-auto mt-20 grid max-w-5xl gap-5 md:grid-cols-2">
          <article className="flex flex-col rounded-[2rem] border border-ink/10 bg-card p-8 sm:p-10">
            <h3 className="font-mono text-[12px] uppercase tracking-[0.18em] text-muted">Free</h3>
            <div className="mt-4 font-display text-7xl leading-none text-ink">$0</div>
            <p className="mt-2 text-[15px] text-muted">For as long as you like</p>
            <ul className="mt-8 space-y-3 border-t border-ink/10 pt-8">
              {FREE.map((t) => (
                <li key={t} className="flex gap-3 text-[15.5px] text-ink/85"><Check />{t}</li>
              ))}
            </ul>
          </article>

          <article className="relative flex flex-col overflow-hidden rounded-[2rem] bg-ink p-8 text-paper sm:p-10">
            <div className="airmail absolute inset-x-0 top-0 h-2" aria-hidden />
            <h3 className="font-mono text-[12px] uppercase tracking-[0.18em] text-post">Postie Complete</h3>
            <div className="mt-4 flex items-end gap-3">
              <span className="font-display text-7xl leading-none">$4.99</span>
              <span className="pb-1.5 text-[15px] text-paper/60">one time</span>
            </div>
            <p className="mt-2 text-[15px] text-paper/60">Pay once. No subscription.</p>
            <ul className="mt-8 space-y-3 border-t border-paper/15 pt-8">
              {COMPLETE.map((t) => (
                <li key={t} className="flex gap-3 text-[15.5px] text-paper/90"><Check light />{t}</li>
              ))}
            </ul>
            <p className="mt-auto pt-8 text-[13px] leading-relaxed text-paper/50">
              Bought in the app. Prices shown in US dollars; the App Store shows your
              local price.
            </p>
          </article>
        </div>
      </div>
    </section>
  );
}
