import { APP_STORE_URL } from "@/lib/app-store";
import { AppStoreButton, Postmark, Print } from "./Bits";
import { AppStoreQr } from "./AppStoreBadge";

export default function DownloadCta() {
  return (
    <section className="relative z-10 px-5 pt-10 pb-24 sm:px-8 md:pb-32">
      <div className="relative mx-auto max-w-6xl">
        {/* the envelope */}
        <div className="relative overflow-hidden rounded-[2.25rem] bg-post p-2.5 shadow-[0_50px_90px_-50px_rgba(120,30,20,0.8)]">
          <div className="airmail absolute inset-0 opacity-90" aria-hidden />
          <div className="relative grid items-center gap-10 rounded-[1.8rem] bg-paper px-6 py-12 sm:px-12 md:grid-cols-[0.8fr_1.2fr_auto] md:py-14 lg:px-16">
            <div className="relative mx-auto hidden w-56 md:block">
              <Print
                src="/editorial/hero-diner-flash-night.jpg"
                alt="Friends at a diner, printed in the Flash Night look."
                note="same table next year?"
                sizes="224px"
                className="w-full -rotate-6"
              />
              <Postmark date="TODAY" waves={false} className="absolute -top-10 -right-14 w-40 rotate-12 text-post/75 mix-blend-multiply" />
            </div>

            <div className="text-center md:text-left">
              <h2 className="font-display text-[clamp(2.6rem,5vw,4.2rem)] leading-[0.98] tracking-[-0.02em] text-ink">
                Somebody should
                <span className="block italic text-post">get this one.</span>
              </h2>
              <p className="mx-auto mt-5 max-w-md text-[17px] leading-relaxed text-muted md:mx-0">
                Download Tumble free on the App Store and turn one of your favourite
                photos into a postcard today.
              </p>
              <div className="mt-8 flex justify-center md:justify-start">
                <AppStoreButton />
              </div>
            </div>

            <a
              href={APP_STORE_URL}
              target="_blank"
              rel="noreferrer"
              className="relative mx-auto hidden flex-col items-center md:flex"
              aria-label="Scan to download Tumble on the App Store"
            >
              <span className="mb-3 -rotate-6 font-script text-2xl text-air">scan me</span>
              <span className="stamp-edge block w-36 bg-card p-4">
                <AppStoreQr />
              </span>
              <span className="mt-3 font-mono text-[10px] uppercase tracking-[0.16em] text-muted">iPhone · App Store</span>
            </a>
          </div>
        </div>
      </div>
    </section>
  );
}
