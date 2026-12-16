/** QR code for the App Store listing (APP_STORE_URL in lib/app-store.ts). */
const QR_PATH = [
  "M4 4.5h7m6 0h1m3 0h4m2 0h1m2 0h7",
  "M4 5.5h1m5 0h1m2 0h1m1 0h1m1 0h3m2 0h1m1 0h3m1 0h1m1 0h1m5 0h1",
  "M4 6.5h1m1 0h3m1 0h1m1 0h1m3 0h2m1 0h1m3 0h5m2 0h1m1 0h3m1 0h1",
  "M4 7.5h1m1 0h3m1 0h1m1 0h2m4 0h2m1 0h1m1 0h1m2 0h3m1 0h1m1 0h3m1 0h1",
  "M4 8.5h1m1 0h3m1 0h1m1 0h1m1 0h1m1 0h2m1 0h1m1 0h5m1 0h2m1 0h1m1 0h3m1 0h1",
  "M4 9.5h1m5 0h1m1 0h1m1 0h6m4 0h2m2 0h1m1 0h1m5 0h1",
  "M4 10.5h7m1 0h1m1 0h1m1 0h1m1 0h1m1 0h1m1 0h1m1 0h1m1 0h1m1 0h1m1 0h7",
  "M12 11.5h5m1 0h2m3 0h4",
  "M4 12.5h1m1 0h5m4 0h1m1 0h2m1 0h4m2 0h1m1 0h1m1 0h5",
  "M5 13.5h1m1 0h1m1 0h1m2 0h3m1 0h1m1 0h1m1 0h1m1 0h7m1 0h2m1 0h2m1 0h1",
  "M5 14.5h2m2 0h2m1 0h2m2 0h1m2 0h1m4 0h1m4 0h2m1 0h1m1 0h2",
  "M4 15.5h1m2 0h1m1 0h1m2 0h1m1 0h2m2 0h2m2 0h2m1 0h4m1 0h1m1 0h4",
  "M6 16.5h1m1 0h1m1 0h2m2 0h1m1 0h1m2 0h2m1 0h1m3 0h1m2 0h1m1 0h3m1 0h2",
  "M5 17.5h3m1 0h1m3 0h3m2 0h4m1 0h1m1 0h1m1 0h1m1 0h2m3 0h3",
  "M5 18.5h2m2 0h3m2 0h6m1 0h1m2 0h2m2 0h3m4 0h1",
  "M7 19.5h1m1 0h1m3 0h1m1 0h5m5 0h1m1 0h1m1 0h6",
  "M4 20.5h2m1 0h1m1 0h3m1 0h1m1 0h1m2 0h1m1 0h2m4 0h2m1 0h1m1 0h2m3 0h1",
  "M9 21.5h1m2 0h1m1 0h1m1 0h3m1 0h1m2 0h5m2 0h2m1 0h2m1 0h1",
  "M7 22.5h1m2 0h4m1 0h1m2 0h3m1 0h1m2 0h1m2 0h1m2 0h2m1 0h2",
  "M4 23.5h1m3 0h1m2 0h5m2 0h2m2 0h5m1 0h8",
  "M4 24.5h1m4 0h3m3 0h5m1 0h3m2 0h1m1 0h2m1 0h3m1 0h1",
  "M4 25.5h2m7 0h1m1 0h1m1 0h2m3 0h4m1 0h1m1 0h2m2 0h1m2 0h1",
  "M4 26.5h1m1 0h1m3 0h1m1 0h2m3 0h1m2 0h1m4 0h1m8 0h2",
  "M4 27.5h1m1 0h1m4 0h2m1 0h3m1 0h2m3 0h1m1 0h1m2 0h2m2 0h3m1 0h1",
  "M4 28.5h1m3 0h4m3 0h1m2 0h2m1 0h1m4 0h1m1 0h5m2 0h1",
  "M12 29.5h4m4 0h2m1 0h1m3 0h2m3 0h1m1 0h3",
  "M4 30.5h7m3 0h9m1 0h5m1 0h1m1 0h1m1 0h2",
  "M4 31.5h1m5 0h1m1 0h2m1 0h1m4 0h3m1 0h5m3 0h3",
  "M4 32.5h1m1 0h3m1 0h1m1 0h1m1 0h1m1 0h3m1 0h3m1 0h1m1 0h1m1 0h6m1 0h1",
  "M4 33.5h1m1 0h3m1 0h1m1 0h1m1 0h1m3 0h3m1 0h3m3 0h2m2 0h5",
  "M4 34.5h1m1 0h3m1 0h1m1 0h1m5 0h1m2 0h2m1 0h3m1 0h4m1 0h2",
  "M4 35.5h1m5 0h1m2 0h1m1 0h2m3 0h1m3 0h2m3 0h1m2 0h1m1 0h1",
  "M4 36.5h7m1 0h2m4 0h2m1 0h2m3 0h3m2 0h1m3 0h1",
].join("");

export function AppStoreQr() {
  return (
    <svg viewBox="0 0 41 41" shapeRendering="crispEdges" className="block h-full w-full" aria-hidden="true">
      <path fill="none" stroke="#1d1b18" d={QR_PATH} />
    </svg>
  );
}
