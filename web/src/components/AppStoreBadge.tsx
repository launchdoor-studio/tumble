/**
 * QR code for https://postiecam.app/get, which redirects to the App Store
 * listing (APP_STORE_URL in lib/app-store.ts). Encoding our own short link
 * keeps the code valid through store renames. Regenerate with the `qrcode`
 * npm package: toString(url, { type: "svg", margin: 4, errorCorrectionLevel: "M" }).
 */
const QR_PATH = [
  "M4 4.5h7m5 0h2m4 0h7",
  "M4 5.5h1m5 0h1m4 0h6m1 0h1m5 0h1",
  "M4 6.5h1m1 0h3m1 0h1m1 0h1m1 0h1m1 0h1m2 0h2m1 0h1m1 0h3m1 0h1",
  "M4 7.5h1m1 0h3m1 0h1m1 0h2m1 0h4m3 0h1m1 0h3m1 0h1",
  "M4 8.5h1m1 0h3m1 0h1m1 0h1m1 0h2m4 0h1m1 0h1m1 0h3m1 0h1",
  "M4 9.5h1m5 0h1m1 0h2m1 0h2m2 0h2m1 0h1m5 0h1",
  "M4 10.5h7m1 0h1m1 0h1m1 0h1m1 0h1m1 0h1m1 0h7",
  "M12 11.5h1m1 0h3m1 0h2",
  "M4 12.5h1m1 0h5m3 0h6m2 0h5",
  "M5 13.5h2m1 0h1m2 0h1m3 0h1m2 0h1m1 0h1m2 0h1m3 0h1",
  "M5 14.5h2m2 0h6m1 0h1m2 0h3m3 0h1m1 0h2",
  "M5 15.5h1m2 0h1m2 0h1m2 0h2m5 0h1m6 0h1",
  "M4 16.5h1m2 0h1m2 0h3m1 0h1m1 0h4m1 0h4m1 0h3",
  "M4 17.5h3m1 0h2m2 0h1m5 0h1m1 0h2m1 0h1m1 0h1m1 0h1",
  "M4 18.5h1m1 0h1m1 0h5m2 0h2m2 0h2m1 0h4m1 0h2",
  "M4 19.5h1m1 0h2m1 0h1m2 0h4m3 0h3m1 0h2m3 0h1",
  "M4 20.5h1m2 0h2m1 0h3m1 0h4m1 0h6m1 0h1",
  "M12 21.5h1m3 0h2m1 0h2m3 0h2",
  "M4 22.5h7m2 0h1m2 0h3m1 0h1m1 0h1m1 0h1m1 0h3",
  "M4 23.5h1m5 0h1m1 0h1m5 0h1m1 0h1m3 0h2m1 0h2",
  "M4 24.5h1m1 0h3m1 0h1m1 0h1m4 0h8m1 0h1",
  "M4 25.5h1m1 0h3m1 0h1m1 0h1m2 0h1m5 0h2m1 0h5",
  "M4 26.5h1m1 0h3m1 0h1m1 0h1m4 0h5m3 0h2m1 0h1",
  "M4 27.5h1m5 0h1m3 0h1m3 0h8m2 0h1",
  "M4 28.5h7m1 0h1m1 0h1m1 0h3m3 0h7",
].join("");

export function AppStoreQr() {
  return (
    <svg viewBox="0 0 33 33" shapeRendering="crispEdges" className="block h-full w-full" aria-hidden="true">
      <path fill="none" stroke="#1d1b18" d={QR_PATH} />
    </svg>
  );
}
