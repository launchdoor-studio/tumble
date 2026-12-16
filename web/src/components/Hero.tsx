import { AppStoreButton, Phone, Postmark, Print } from "./Bits";

export default function Hero() {
  return (
    <section id="top" className="relative z-10 scroll-mt-20 overflow-hidden">
      <div className="mx-auto grid max-w-7xl items-center gap-14 px-5 pt-14 pb-20 sm:px-8 md:pt-20 lg:grid-cols-[0.95fr_1.05fr] lg:gap-10 lg:pt-20 lg:pb-24">
        <div className="animate-fade-up max-w-xl text-center lg:text-left">
          <span className="inline-flex items-center gap-2 rounded-full border border-ink/10 bg-card/70 py-1.5 pr-4 pl-1.5 text-[13px] font-medium text-ink/70">
            <span className="rounded-full bg-post px-2.5 py-0.5 font-mono text-[10px] font-medium uppercase tracking-[0.14em] text-white">New</span>
            21 film looks &amp; 4 postcard finishes
          </span>

          <h1 className="mt-7 font-display text-[clamp(3.4rem,8.5vw,6.4rem)] leading-[0.94] tracking-[-0.025em] text-ink">
            Your photos,
            <br />
            <span className="relative inline-block italic text-post">
              as postcards.
              <svg viewBox="0 0 300 16" preserveAspectRatio="none" className="absolute -bottom-2 left-0 h-3 w-full text-post/70" aria-hidden="true">
                <path d="M3 11 C 70 3, 150 3, 297 9" fill="none" stroke="currentColor" strokeWidth="3" strokeLinecap="round" />
              </svg>
            </span>
          </h1>

          <p className="mx-auto mt-8 max-w-md text-lg leading-[1.65] text-muted lg:mx-0">
            Give the pictures already on your iPhone the grain, fade and light leaks
            of real film, then finish them as a postcard with a note in your own
            hand.
          </p>

          <div className="mt-10 flex flex-col items-center gap-4 sm:flex-row lg:justify-start sm:justify-center">
            <AppStoreButton />
            <span className="text-sm text-muted">
              Free to start
              <span className="mx-2 text-ink/25">·</span>
              Pay once, no subscription
            </span>
          </div>
        </div>

        {/* Collage: real app screen + prints made with it */}
        <div className="relative mx-auto h-[min(122vw,640px)] w-full max-w-[600px]">
          <div className="absolute inset-[8%] rounded-full bg-[radial-gradient(circle,rgba(232,176,74,0.28),transparent_68%)]" aria-hidden />

          <Print
            src="/editorial/hero-rainy-cinema-night.jpg"
            alt="Friends under an umbrella after a late film, printed in Tumble's Flash Night look."
            note="one more night out"
            date="23 oct"
            priority
            sizes="(min-width: 1024px) 250px, 40vw"
            className="animate-drop-in absolute top-[8%] left-[0%] w-[38%]"
            style={{ "--r": "-8deg", "--r-from": "-16deg", animationDelay: "0.15s" } as React.CSSProperties}
          />
          <Print
            src="/editorial/morning-coffee-warm-archive.jpg"
            alt="Morning coffee printed in Tumble's Warm Archive look."
            note="slow sunday"
            date="2 nov"
            sizes="(min-width: 1024px) 220px, 36vw"
            className="animate-drop-in absolute right-[0%] bottom-[10%] w-[34%]"
            style={{ "--r": "7deg", "--r-from": "14deg", animationDelay: "0.3s" } as React.CSSProperties}
          />

          <Phone
            src="/app/finish-vintage.jpg"
            alt="Tumble's Finish screen with a photo mounted as a vintage postcard and the note 'Coast road, July'."
            priority
            sizes="(min-width: 1024px) 290px, 48vw"
            className="animate-fade-up absolute top-0 left-1/2 w-[48%] -translate-x-1/2 rotate-[2deg]"
          />

          <Postmark
            date="16 DEC 26"
            className="animate-fade-up absolute bottom-[3%] left-[4%] w-[34%] rotate-[-10deg] text-post/80 mix-blend-multiply"
          />
          <span
            className="absolute top-[2%] right-[2%] hidden rotate-[8deg] font-script sm:block text-[clamp(1.3rem,3.2vw,1.9rem)] text-air"
            aria-hidden
          >
            wish you were here
          </span>
        </div>
      </div>
    </section>
  );
}
