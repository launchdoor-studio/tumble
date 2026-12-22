import Hero from "@/components/Hero";
import SiteHeader from "@/components/SiteHeader";
import FilmLooks from "@/components/FilmLooks";
import PostcardFrames from "@/components/PostcardFrames";
import Features from "@/components/Features";
import Pricing from "@/components/Pricing";
import DownloadCta from "@/components/DownloadCta";
import Footer from "@/components/Footer";

export default function Home() {
  return (
    <main className="relative overflow-x-clip">
      <SiteHeader />
      <Hero />
      <Features />
      <FilmLooks />
      <PostcardFrames />
      <Pricing />
      <DownloadCta />
      <Footer />
    </main>
  );
}
