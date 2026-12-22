import type { NextConfig } from "next";

// postiecam.app is the site's address. The old Tumble domain and www
// redirect to it, path included, so links already shared (and the privacy
// link inside app versions up to 3.2) keep working.
const OLD_HOSTS = ["gettumbleapp.com", "www.gettumbleapp.com", "www.postiecam.app"];

const nextConfig: NextConfig = {
  async redirects() {
    return OLD_HOSTS.map((host) => ({
      source: "/:path*",
      has: [{ type: "host" as const, value: host }],
      destination: "https://postiecam.app/:path*",
      permanent: true,
    }));
  },
};

export default nextConfig;
