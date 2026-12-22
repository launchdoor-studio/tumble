import type { Metadata } from "next";
import Link from "next/link";
import styles from "../legal.module.css";

export const metadata: Metadata = {
  title: "Terms",
  description: "Terms for using the Postie website, launch list, and apps.",
  alternates: { canonical: "/terms" },
};

export default function TermsPage() {
  return (
    <main className={styles.wrap}>
      <Link href="/" className="text-sm text-post-deep hover:underline">
        &larr; Back to Postie
      </Link>
      <h1 className="mt-6 font-display text-4xl text-ink">Terms</h1>
      <p className="mt-2 text-sm text-ink/50">Last updated December 22, 2026.</p>
      <p className="mt-4 text-[15px] text-ink/70">
        Postie was called Tumble before version 3.2. Only the name changed:
        the app, your purchases and how your data is handled are the same.
      </p>

      <div className="mt-8 space-y-8 leading-relaxed text-ink/80">
        <section>
          <h2 className="font-display text-2xl text-ink">
            Website and launch list
          </h2>
          <p className="mt-3">
            This site introduces Postie and links to the App Store listing.
            If you joined the launch list before release, that signup was free,
            was not a purchase, and did not promise early access or a specific
            release date.
          </p>
        </section>

        <section>
          <h2 className="font-display text-2xl text-ink">
            App availability
          </h2>
          <p className="mt-3">
            Postie is available for iPhone and may be offered through Android
            testing tracks. Features, pricing, screenshots, and device support
            may change over time.
          </p>
        </section>

        <section>
          <h2 className="font-display text-2xl text-ink">
            Purchases
          </h2>
          <p className="mt-3">
            The app is free to start and offers Postie Complete as an optional
            one-time film-catalog purchase. Purchases are processed by Apple or
            Google and are subject to the applicable store&rsquo;s terms. Signing in
            is required to make a new purchase or link ownership across platforms;
            camera, import, editing, and saving remain account-free.
          </p>
          <p className="mt-3">
            Linking an existing store purchase may transfer the corresponding
            cross-platform entitlement to the Postie account currently signed in.
            It does not duplicate ownership across multiple Postie accounts.
          </p>
        </section>

        <section>
          <h2 className="font-display text-2xl text-ink">
            Support
          </h2>
          <p className="mt-3">
            Questions?{" "}
            <a href="mailto:aftaab@aftaab.dev" className="text-post hover:underline">
              aftaab@aftaab.dev
            </a>
            .
          </p>
        </section>
      </div>
    </main>
  );
}
