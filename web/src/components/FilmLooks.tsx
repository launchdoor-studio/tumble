"use client";

import Image from "next/image";
import { useEffect, useRef, useState } from "react";
import { Eyebrow } from "./Bits";

const LOOKS = [
  { name: "Original", file: "after-dinner-original.jpg", strength: 0 },
  { name: "Faded Instant", file: "after-dinner-faded-instant.jpg", strength: 0.58 },
  { name: "Warm Archive", file: "after-dinner-warm-archive.jpg", strength: 0.64 },
  { name: "Silver", file: "after-dinner-silver.jpg", strength: 0.62 },
  { name: "Cross Process", file: "after-dinner-cross-process.jpg", strength: 0.56 },
  { name: "Light Leak", file: "after-dinner-light-leak.jpg", strength: 0.54 },
];

export default function FilmLooks() {
  const [active, setActive] = useState(2);
  const [visible, setVisible] = useState(false);
  const [paused, setPaused] = useState(false);
  const [manual, setManual] = useState(false);
  const sectionRef = useRef<HTMLElement>(null);

  useEffect(() => {
    const node = sectionRef.current;
    if (!node) return;
    const observer = new IntersectionObserver(([entry]) => setVisible(entry.isIntersecting), { threshold: 0.35 });
    observer.observe(node);
    return () => observer.disconnect();
  }, []);

  useEffect(() => {
    if (!visible || paused || manual || window.matchMedia("(prefers-reduced-motion: reduce)").matches) return;
    const timer = window.setInterval(() => setActive((index) => (index + 1) % LOOKS.length), 3200);
    return () => window.clearInterval(timer);
  }, [visible, paused, manual]);

  const choose = (index: number) => {
    setActive(index);
    setManual(true);
  };

  const look = LOOKS[active];

  return (
    <section
      id="looks"
      ref={sectionRef}
      className="relative z-10 scroll-mt-24 px-5 py-14 sm:px-8 md:py-20"
      onPointerEnter={() => setPaused(true)}
      onPointerLeave={() => setPaused(false)}
      onFocusCapture={() => setPaused(true)}
      onBlurCapture={(event) => {
        if (!event.currentTarget.contains(event.relatedTarget)) setPaused(false);
      }}
    >
      <div className="mx-auto max-w-7xl overflow-hidden rounded-[2.25rem] bg-ink text-paper">
        <div className="grid items-center gap-12 p-6 sm:p-10 lg:grid-cols-[1.25fr_0.75fr] lg:gap-16 lg:p-14">
          <figure className="relative">
            <div className="relative aspect-[4/3] overflow-hidden rounded-[1.25rem] bg-black">
              <Image
                src="/editorial/after-dinner-original.jpg"
                alt="Three friends finishing dinner together."
                fill
                sizes="(min-width: 1024px) 60vw, 100vw"
                className="object-cover"
              />
              {look.strength > 0 && (
                <div className="absolute inset-0" style={{ opacity: look.strength }}>
                  <Image
                    key={look.file}
                    src={`/editorial/${look.file}`}
                    alt=""
                    aria-hidden="true"
                    fill
                    sizes="(min-width: 1024px) 60vw, 100vw"
                    className="animate-stock-in object-cover"
                  />
                </div>
              )}
              <span className="absolute top-4 left-4 rounded-full bg-black/45 px-3 py-1.5 font-mono text-[11px] uppercase tracking-[0.14em] text-white/90 backdrop-blur-md">
                {look.name}
              </span>
            </div>
            <figcaption className="sr-only">The same photo previewed in the {look.name} film look.</figcaption>
          </figure>

          <div>
            <Eyebrow tone="sun">21 film looks</Eyebrow>
            <h2 className="mt-5 font-display text-[clamp(2.6rem,5vw,4.2rem)] leading-[0.98] tracking-[-0.02em]">
              One photo.
              <br />
              <span className="italic text-post">Every kind of film.</span>
            </h2>
            <p className="mt-6 max-w-md text-[17px] leading-relaxed text-paper/65">
              Faded instant colour, direct-flash nights, darkroom black and white,
              sun-washed light leaks. Preview every look on your own photo, then set
              how strong it should be.
            </p>

            <div className="mt-8 flex flex-wrap gap-2" role="group" aria-label="Preview a film look">
              {LOOKS.map((item, index) => (
                <button
                  key={item.name}
                  type="button"
                  onClick={() => choose(index)}
                  aria-pressed={active === index}
                  className={`rounded-full px-4 py-2 text-[14px] font-medium transition focus-visible:outline-2 focus-visible:outline-offset-2 focus-visible:outline-post ${
                    active === index
                      ? "bg-paper text-ink"
                      : "bg-white/8 text-paper/70 hover:bg-white/15 hover:text-paper"
                  }`}
                >
                  {item.name}
                </button>
              ))}
            </div>
            <p className="mt-6 font-mono text-[11px] uppercase tracking-[0.16em] text-paper/40">
              Core · Ninety-Six · Darkroom · Long Summer
            </p>
          </div>
        </div>
      </div>
    </section>
  );
}
