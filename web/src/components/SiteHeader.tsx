import { APP_STORE_URL } from "@/lib/app-store";
import BrandMark from "./BrandMark";

export default function SiteHeader() {
  return (
    <header className="sticky top-0 z-50 border-b border-ink/8 bg-paper/80 backdrop-blur-xl">
      <div className="airmail h-1" aria-hidden />
      <div className="mx-auto flex h-16 max-w-7xl items-center justify-between gap-6 px-5 sm:px-8">
        <a href="/#top" className="group inline-flex items-center gap-2.5" aria-label="Tumble home">
          <BrandMark size={34} className="transition duration-300 group-hover:-rotate-6" />
          <span className="font-display text-[28px] leading-none tracking-[-0.01em] text-ink">Tumble</span>
        </a>
        <nav className="hidden items-center gap-9 text-[15px] font-medium text-ink/70 md:flex" aria-label="Primary navigation">
          <a href="/#looks" className="transition hover:text-ink">Film looks</a>
          <a href="/#postcards" className="transition hover:text-ink">Postcards</a>
          <a href="/#features" className="transition hover:text-ink">Features</a>
          <a href="/#pricing" className="transition hover:text-ink">Pricing</a>
        </nav>
        <a
          href={APP_STORE_URL}
          target="_blank"
          rel="noreferrer"
          className="inline-flex h-10 items-center justify-center rounded-full bg-ink px-5 text-sm font-semibold text-paper transition hover:-translate-y-0.5 hover:bg-post focus-visible:outline-2 focus-visible:outline-offset-4 focus-visible:outline-post"
        >
          Download
        </a>
      </div>
    </header>
  );
}
