import type { Metadata, Viewport } from "next";
import { Caveat, DM_Mono, Hanken_Grotesk, Instrument_Serif } from "next/font/google";
import { APP_STORE_URL } from "@/lib/app-store";
import "./globals.css";

// Display: Instrument Serif. A high-contrast editorial serif with a soft,
// slightly old-fashioned italic, like the lettering on a vintage postcard.
const display = Instrument_Serif({
  subsets: ["latin"],
  weight: "400",
  style: ["normal", "italic"],
  variable: "--font-display",
  display: "swap",
});

// Body and UI: Hanken Grotesk. Friendly and clear at small sizes.
const sans = Hanken_Grotesk({
  subsets: ["latin"],
  variable: "--font-sans",
  display: "swap",
});

// Postmarks, dates and labels.
const mono = DM_Mono({
  subsets: ["latin"],
  weight: ["400", "500"],
  variable: "--font-mono",
  display: "swap",
});

// The same handwriting the app writes postcard notes in. Used sparingly.
const caveat = Caveat({
  subsets: ["latin"],
  weight: ["400", "500", "600"],
  variable: "--font-script",
  display: "swap",
});

const SITE_URL = "https://gettumbleapp.com";
const DESCRIPTION =
  "Postie is an instant camera for iPhone that makes postcards. Load one of 21 vintage films, watch the print develop, then write on the back and add a postmark and a stamp. Processed on your device. Free to start, pay once, no subscription. Formerly Tumble.";

const TITLE = "Postie · Postcard & film camera for iPhone";

export const metadata: Metadata = {
  metadataBase: new URL(SITE_URL),
  title: {
    default: TITLE,
    template: "%s · Postie",
  },
  description: DESCRIPTION,
  applicationName: "Postie",
  keywords: [
    "film camera app",
    "film stocks",
    "film filters",
    "instant camera",
    "iPhone camera app",
    "analog camera app",
    "daily photo roll",
    "private camera",
    "film looks",
    "postcard frames",
    "photo postcards",
    "postcard maker",
    "vintage camera",
    "Postie",
    "Tumble",
  ],
  authors: [{ name: "Postie" }],
  creator: "Postie",
  publisher: "Postie",
  category: "photography",
  alternates: { canonical: "/" },
  formatDetection: { telephone: false, email: false, address: false },
  robots: {
    index: true,
    follow: true,
    googleBot: {
      index: true,
      follow: true,
      "max-image-preview": "large",
      "max-snippet": -1,
      "max-video-preview": -1,
    },
  },
  openGraph: {
    type: "website",
    url: SITE_URL,
    siteName: "Postie",
    locale: "en_US",
    title: TITLE,
    description: DESCRIPTION,
  },
  twitter: {
    card: "summary_large_image",
    title: TITLE,
    description: DESCRIPTION,
  },
  icons: {
    icon: [{ url: "/icon-64.png", type: "image/png", sizes: "64x64" }],
    apple: [{ url: "/apple-touch-icon.png", sizes: "180x180" }],
  },
};

const jsonLd = {
  "@context": "https://schema.org",
  "@type": "SoftwareApplication",
  name: "Postie",
  alternateName: "Tumble",
  applicationCategory: "PhotoApplication",
  operatingSystem: "iOS",
  softwareVersion: "3.2.0",
  description: DESCRIPTION,
  url: SITE_URL,
  downloadUrl: APP_STORE_URL,
  offers: {
    "@type": "Offer",
    price: "0",
    priceCurrency: "USD",
  },
  publisher: {
    "@type": "Organization",
    name: "Postie",
    url: SITE_URL,
  },
};

export const viewport: Viewport = {
  themeColor: "#f6f1e7",
  colorScheme: "light",
};

export default function RootLayout({
  children,
}: Readonly<{ children: React.ReactNode }>) {
  return (
    <html
      lang="en"
      className={`${display.variable} ${sans.variable} ${mono.variable} ${caveat.variable}`}
    >
      <body>
        <script
          type="application/ld+json"
          dangerouslySetInnerHTML={{ __html: JSON.stringify(jsonLd) }}
        />
        {children}
      </body>
    </html>
  );
}
