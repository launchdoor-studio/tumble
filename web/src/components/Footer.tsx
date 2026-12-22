import BrandMark from "./BrandMark";

export default function Footer() {
  return (
    <footer className="relative z-10 border-t border-ink/10 px-5 pt-12 pb-10 sm:px-8">
      <div className="mx-auto max-w-7xl">
        <div className="flex flex-col items-center justify-between gap-6 sm:flex-row">
          <div className="flex items-center gap-3">
            <BrandMark size={30} />
            <span className="font-display text-[26px] leading-none text-ink">Postie</span>
            <span className="font-script text-xl text-muted">an instant camera for postcards</span>
          </div>

          <nav className="flex flex-wrap items-center justify-center gap-x-7 gap-y-2 text-[15px] text-muted">
            <a href="/updates" className="transition hover:text-ink">Updates</a>
            <a href="/support" className="transition hover:text-ink">Support</a>
            <a href="/privacy" className="transition hover:text-ink">Privacy</a>
            <a href="/terms" className="transition hover:text-ink">Terms</a>
          </nav>
        </div>

        <div className="mt-10 flex flex-col items-center justify-between gap-3 border-t border-ink/8 pt-6 font-mono text-[11px] uppercase tracking-[0.14em] text-ink/40 sm:flex-row">
          <span>&copy; {new Date().getFullYear()} Postie · formerly Tumble</span>
          <span>Made on paper, sent by phone</span>
        </div>
      </div>
    </footer>
  );
}
