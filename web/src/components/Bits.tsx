import Image from "next/image";
import type { ReactNode } from "react";
import { APP_STORE_URL } from "@/lib/app-store";

/** Small orange mono label above a heading, like the typed line on a postmark. */
export function Eyebrow({
  children,
  className = "",
  tone = "post",
}: {
  children: ReactNode;
  className?: string;
  tone?: "post" | "sun" | "air";
}) {
  const color = { post: "text-post-deep", sun: "text-post", air: "text-air" }[tone];
  return (
    <span className={`inline-flex items-center gap-2 font-mono text-[11px] font-medium uppercase tracking-[0.2em] ${color} ${className}`}>
      <span aria-hidden className="h-px w-6 bg-current opacity-60" />
      {children}
    </span>
  );
}

/** A round postmark: date in the middle, wavy cancellation lines beside it. */
export function Postmark({
  top = "POSTIE",
  date,
  bottom = "AIR MAIL",
  className = "",
  waves = true,
}: {
  top?: string;
  date: string;
  bottom?: string;
  className?: string;
  waves?: boolean;
}) {
  return (
    <svg viewBox="0 0 220 110" className={className} aria-hidden="true">
      <defs>
        <path id="pm-top" d="M 25 55 A 30 30 0 0 1 85 55" />
        <path id="pm-bottom" d="M 22 55 A 33 33 0 0 0 88 55" />
      </defs>
      <g fill="none" stroke="currentColor" strokeWidth="2">
        <circle cx="55" cy="55" r="44" />
        <circle cx="55" cy="55" r="30" strokeWidth="1.2" />
      </g>
      <g fill="currentColor" fontFamily="var(--font-mono)" fontWeight="500">
        <text fontSize="10" letterSpacing="2.5">
          <textPath href="#pm-top" startOffset="50%" textAnchor="middle">{top}</textPath>
        </text>
        <text fontSize="9" letterSpacing="2">
          <textPath href="#pm-bottom" startOffset="50%" textAnchor="middle" dominantBaseline="hanging">{bottom}</textPath>
        </text>
        <text x="55" y="59" fontSize="11" textAnchor="middle" letterSpacing="0.5">{date}</text>
      </g>
      {waves && (
        <g fill="none" stroke="currentColor" strokeWidth="2.2" strokeLinecap="round">
          {[33, 47, 61, 75].map((y) => (
            <path key={y} d={`M108 ${y} q 14 -8 28 0 t 28 0 t 28 0 t 28 0`} />
          ))}
        </g>
      )}
    </svg>
  );
}

/** An iPhone frame holding one of the real app screenshots. */
export function Phone({
  src,
  alt,
  className = "",
  priority = false,
  sizes = "(min-width: 1024px) 300px, 60vw",
}: {
  src: string;
  alt: string;
  className?: string;
  priority?: boolean;
  sizes?: string;
}) {
  return (
    <div
      className={`relative aspect-[1320/2868] rounded-[14%/6.5%] bg-[#141311] p-[3.2%] shadow-[0_50px_90px_-40px_rgba(40,25,10,0.55),0_0_0_1px_rgba(0,0,0,0.25)] ${className}`}
    >
      <div className="relative h-full w-full overflow-hidden rounded-[11.5%/5.3%] bg-black">
        <Image src={src} alt={alt} fill priority={priority} sizes={sizes} className="object-cover" />
        <div className="absolute top-[1.4%] left-1/2 h-[3.6%] w-[31%] -translate-x-1/2 rounded-full bg-black" aria-hidden />
      </div>
    </div>
  );
}

/** A cream instant print, as the app renders it in the Collection. */
export function Print({
  src,
  alt,
  note,
  date,
  className = "",
  style,
  sizes = "260px",
  priority = false,
}: {
  src: string;
  alt: string;
  note?: string;
  date?: string;
  className?: string;
  style?: React.CSSProperties;
  sizes?: string;
  priority?: boolean;
}) {
  return (
    <figure className={`[container-type:inline-size] ${className}`} style={style}>
      <div className="rounded-[2.5cqw] bg-stock p-[5cqw] pb-[4cqw] shadow-[0_30px_50px_-28px_rgba(40,25,10,0.55),0_1px_0_rgba(0,0,0,0.04)] ring-1 ring-black/5">
        <div className="relative aspect-[4/5] w-full overflow-hidden rounded-[0.8cqw] bg-ink/10">
          <Image src={src} alt={alt} fill sizes={sizes} priority={priority} className="object-cover" />
        </div>
        {(note || date) && (
          <figcaption className="mt-[4cqw] flex items-end justify-between gap-[3cqw] px-[1cqw]">
            <span className="truncate font-script text-[9cqw] leading-none text-ink/75">{note}</span>
            <span className="shrink-0 font-script text-[7.5cqw] leading-none text-ink/55">{date}</span>
          </figcaption>
        )}
      </div>
    </figure>
  );
}

export function AppleLogo({ className = "" }: { className?: string }) {
  return (
    <svg viewBox="0 0 24 24" fill="currentColor" className={className} aria-hidden="true">
      <path d="M16.365 1.43c0 1.14-.42 2.2-1.12 3-.77.88-2.03 1.56-3.06 1.48-.14-1.1.4-2.24 1.05-2.96.74-.82 2.05-1.44 3.13-1.52.02.13.02.26.02.4l-.02-.4zM20.5 17.02c-.55 1.27-.82 1.84-1.53 2.96-.99 1.57-2.39 3.52-4.12 3.53-1.54.02-1.94-1-4.03-.99-2.09.01-2.52 1.01-4.06.99-1.73-.02-3.05-1.78-4.04-3.35C1.13 15.9.87 11.2 2.6 8.72c1.02-1.47 2.63-2.34 4.14-2.34 1.54 0 2.5 1.01 3.77 1.01 1.23 0 1.98-1.01 3.77-1.01 1.34 0 2.76.73 3.77 1.99-3.31 1.81-2.77 6.54.68 7.66l-.02-.01z" />
    </svg>
  );
}

/** The App Store button, drawn in the badge's own black-pill form. */
export function AppStoreButton({ className = "", tone = "dark" }: { className?: string; tone?: "dark" | "light" }) {
  const colors =
    tone === "dark"
      ? "bg-ink text-paper hover:bg-black"
      : "bg-paper text-ink hover:bg-white";
  return (
    <a
      href={APP_STORE_URL}
      target="_blank"
      rel="noreferrer"
      aria-label="Download Postie on the App Store"
      className={`group inline-flex h-14 items-center gap-3 rounded-2xl pr-6 pl-4 shadow-[0_18px_30px_-18px_rgba(0,0,0,0.6)] transition duration-200 hover:-translate-y-0.5 focus-visible:outline-2 focus-visible:outline-offset-4 focus-visible:outline-post ${colors} ${className}`}
    >
      <AppleLogo className="h-7 w-7" />
      <span className="flex flex-col text-left leading-none">
        <span className="text-[11px] font-medium tracking-wide opacity-80">Download on the</span>
        <span className="mt-1 text-[21px] font-semibold tracking-[-0.01em]">App Store</span>
      </span>
    </a>
  );
}
