import { APP_STORE_URL } from "@/lib/app-store";
import { Stamp } from "./FilmEdge";

/**
 * The release log — a real, typed sequence, so a timeline device is honest here.
 * Newest (and what's next) at the top. Version tags are set in the film-mono
 * voice, like frame numbers on a roll.
 */
const ENTRIES = [
  {
    tag: "v3.2",
    upcoming: true,
    title: "Tumble is now Postie",
    body: "An instant camera: load a film, shoot, and watch the print develop. Turn it into a postcard and write on the back, with a postmark and a stamp. A new name, a new icon and a new orange.",
  },
  {
    tag: "v3.0",
    title: "Private film camera and Studio",
    body: "A camera-first workspace, imports, 21 film looks, crop and postcard tools, plus optional accounts that link purchases across iOS and Android.",
  },
  {
    tag: "v1.2",
    title: "Postcard frames",
    body: "Mount a developed print in one of four finishes with a handwritten note, previewed at full size before it saves.",
  },
  {
    tag: "v1.1",
    title: "Memory filters",
    body: "Faded Instant and Warm Archive, applied to the print and carried into every export — the start of the film-stock idea.",
  },
  {
    tag: "v1.0",
    title: "The daily roll",
    body: "Twelve shots a day, shake-to-develop, quick capture from the Lock Screen, and the private Drawer.",
  },
];

const PROMISES = ["On device", "Account optional", "No photo cloud", "No subscriptions"];

export default function Releases() {
  return (
    <section className="relative z-10 mx-auto max-w-6xl px-6 py-16 md:py-20">
      <div className="grid gap-12 md:grid-cols-[0.85fr_1.15fr] md:gap-16">
        <div>
          <Stamp>Shipping log</Stamp>
          <h2 className="mt-4 font-display text-3xl leading-tight text-ink sm:text-4xl">
            On the App Store since July, now developing across platforms.
          </h2>
          <p className="mt-4 leading-relaxed text-ink/75">
            Postie, called Tumble until version 3.2, is a native instant camera
            for iPhone, with Android in the works. Every photo is still
            processed on your device.
          </p>

          <a
            href={APP_STORE_URL}
            target="_blank"
            rel="noreferrer"
            className="mt-7 inline-flex items-center gap-2 font-mono text-xs font-bold uppercase tracking-[0.14em] text-post-deep transition hover:text-ink"
          >
            Download on the App Store
            <span aria-hidden>&rarr;</span>
          </a>

          <div className="mt-8 flex flex-wrap gap-2">
            {PROMISES.map((p) => (
              <span
                key={p}
                className="rounded-full border border-ink/15 px-3 py-1 font-mono text-[10px] uppercase tracking-[0.12em] text-ink/60"
              >
                {p}
              </span>
            ))}
          </div>
        </div>

        {/* Timeline */}
        <ol className="relative border-l border-ink/12 pl-7">
          {ENTRIES.map((e) => (
            <li key={e.tag} className="relative pb-8 last:pb-0">
              <span
                aria-hidden
                className={`absolute -left-[calc(1.75rem+1px)] top-1.5 h-2.5 w-2.5 -translate-x-1/2 rounded-full ring-4 ring-paper ${
                  e.upcoming ? "bg-post" : "bg-ink/35"
                }`}
              />
              <div className="flex items-center gap-3">
                <span
                  className={`font-mono text-[11px] font-bold uppercase tracking-[0.14em] ${
                    e.upcoming ? "text-post" : "text-ink/50"
                  }`}
                >
                  {e.tag}
                </span>
                <h3 className="font-display text-xl text-ink">{e.title}</h3>
              </div>
              <p className="mt-2 max-w-lg text-[15px] leading-relaxed text-ink/70">{e.body}</p>
            </li>
          ))}
        </ol>
      </div>
    </section>
  );
}
