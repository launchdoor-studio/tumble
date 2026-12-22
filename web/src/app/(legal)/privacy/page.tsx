import type { Metadata } from "next";
import Link from "next/link";
import styles from "../legal.module.css";

export const metadata: Metadata = {
  title: "Privacy",
  description: "How Postie handles Android and iOS app photos, analytics, purchases, and support requests.",
  alternates: { canonical: "/privacy" },
};

export default function PrivacyPage() {
  return (
    <main className={styles.wrap}>
      <Link href="/" className="text-sm text-post-deep hover:underline">
        &larr; Back to Postie
      </Link>
      <h1 className="mt-6 font-display text-4xl text-ink">Privacy</h1>
      <p className="mt-2 text-sm text-ink/50">Last updated December 22, 2026.</p>
      <p className="mt-4 text-[15px] text-ink/70">
        Postie was called Tumble before version 3.2. Only the name changed:
        the app, your purchases and how your data is handled are the same.
      </p>

      <div className="mt-8 space-y-8 leading-relaxed text-ink/80">
        <section>
          <h2 className="font-display text-2xl text-ink">
            Photos and local storage
          </h2>
          <p className="mt-3">
            Postie processes photos on your device. An account is optional and
            is used only for purchases and cross-platform purchase linking.
            An unfinished edit is kept as one recoverable private
            draft. The draft source and recipe are removed after a successful
            save or when you choose Discard.
          </p>
          <p className="mt-3">
            Android draft files are excluded from cloud backup and device
            transfer. On iOS, photos created by older versions of the app remain in the
            private section of your Collection for earlier prints until you
            export or delete them. Postie does not upload drafts or those
            earlier photos.
          </p>
          <p className="mt-3">
            Tapping Save or Share creates an image without source or location
            metadata. Images saved to the system photo library may sync through
            your own iCloud Photos, Google Photos, or other device settings;
            those services are controlled by you and are not Postie cloud sync.
          </p>
          <p className="mt-3">
            The message, drawing, stamp, and postmark on the back of a postcard
            stay on your device until you save or share them. If you tap
            &ldquo;Photo location&rdquo;, Postie reads the coordinates saved in
            that photo and sends only those coordinates to Apple&rsquo;s
            geocoding service to find the town name for the postmark. The photo
            is never sent, Postie does not ask for your device&rsquo;s location,
            and nothing is looked up unless you tap. You can type a place
            instead.
          </p>
        </section>

        <section>
          <h2 className="font-display text-2xl text-ink">
            Optional Postie account
          </h2>
          <p className="mt-3">
            If you choose Continue with Apple or Continue with Google, Firebase
            Authentication processes the account identifier and provider details
            needed to sign you in. Postie does not use Firebase Analytics,
            Firestore, Storage, or any photo-upload service.
          </p>
          <p className="mt-3">
            Provider accounts are never merged merely because email addresses
            match. You can link providers, sign out, or request account deletion
            from Settings. You can also follow the steps on our{" "}
            <Link href="/account-deletion" className="text-post hover:underline">
              account-deletion page
            </Link>
            . Signing out removes account-linked access on that device but does
            not remove purchases owned by its current store account.
          </p>
        </section>

        <section>
          <h2 className="font-display text-2xl text-ink">
            Camera and photo-library access
          </h2>
          <p className="mt-3">
            Postie asks for camera permission only when you choose to use the
            camera. Import uses the iOS or Android system photo picker, so the
            app does not request broad access to your photo library. Camera and
            import remain separate choices if camera access is denied.
          </p>
          <p className="mt-3">
            Saving explicitly writes the finished JPEG to your photo library.
            A failed save leaves the private draft available so you can retry.
          </p>
        </section>

        <section>
          <h2 className="font-display text-2xl text-ink">
            Optional analytics and diagnostics
          </h2>
          <p className="mt-3">
            On iPhone, from version 3.1.2, Postie shares anonymous product
            events (which screens and buttons are used) and crash diagnostics
            through PostHog by default, so we can see where the app needs
            work. The app tells you this when you first open it, and you can
            turn it off at any time in Settings. Events are not linked to your
            name, email, or Postie account, and PostHog is set to discard IP
            addresses.
          </p>
          <p className="mt-3">
            If your App Store country is in the European Union, the European
            Economic Area, the United Kingdom, or Switzerland, or Postie cannot
            tell where you are, analytics stays off until you choose to share
            it, and nothing is sent to PostHog before you consent. On Android,
            analytics is off until you choose to share it.
          </p>
          <p className="mt-3">
            Masked session replay is never on by default. It is recorded only
            if you turn on &ldquo;Share masked screen recordings&rdquo; in
            Settings, or if you allowed it when an earlier version asked.
          </p>
          <p className="mt-3">
            Postie never includes photo pixels, filenames, private draft IDs,
            crop contents, handwritten notes, drawings, place names, or photo-library metadata in
            analytics events. Replay masks images and text; camera and Studio
            content is excluded or paused wherever masking cannot be verified.
          </p>
          <p className="mt-3">
            You can change these choices in Settings. Turning analytics off stops
            capture, clears queued events, and resets the anonymous analytics
            identity. Postie does not use analytics for advertising or tracking
            across other companies&rsquo; apps and websites.
          </p>
        </section>

        <section>
          <h2 className="font-display text-2xl text-ink">
            Purchases
          </h2>
          <p className="mt-3">
            Postie Complete is a one-time purchase handled by Apple StoreKit or
            Google Play Billing. The app uses store transaction information to
            unlock premium films and restore purchases. When you choose to link
            purchases, RevenueCat processes an opaque Firebase user ID and store
            purchase history to synchronize eligible film ownership across iOS
            and Android. Postie does not send your email address or any photo,
            filename, note, crop, or draft identifier to RevenueCat. Retired iOS
            products remain restorable for legacy ownership.
          </p>
        </section>

        <section>
          <h2 className="font-display text-2xl text-ink">
            Website and waitlist
          </h2>
          <p className="mt-3">
            If you joined the launch list, we stored your email address, signup
            source, timestamp, and browser user agent in Firebase so we could
            send the App Store launch email and reduce spam submissions.
          </p>
          <p className="mt-3">
            If you email support, we receive the contact information and message
            you choose to send.
          </p>
        </section>

        <section>
          <h2 className="font-display text-2xl text-ink">
            Your choices
          </h2>
          <p className="mt-3">
            Want off the launch list or need a privacy request handled? Email{" "}
            <a href="mailto:aftaab@aftaab.dev" className="text-post hover:underline">
              aftaab@aftaab.dev
            </a>{" "}
            and we will delete your waitlist address or respond to your request.
          </p>
        </section>
      </div>
    </main>
  );
}
