import { readFile } from "node:fs/promises";
import { ImageResponse } from "next/og";

// Branded link-sharing card (used by Open Graph + Twitter).
export const alt = "Postie · A postcard and film camera for iPhone";
export const size = { width: 1200, height: 630 };
export const contentType = "image/png";

export default async function OpengraphImage() {
  const logo = await readFile(`${process.cwd()}/public/logo.png`, "base64");
  return new ImageResponse(
    (
      <div
        style={{
          width: "100%",
          height: "100%",
          display: "flex",
          flexDirection: "column",
          justifyContent: "space-between",
          padding: "80px",
          color: "#f6efe2",
          backgroundColor: "#2e4052",
          backgroundImage:
            "linear-gradient(135deg, #2b3c4c 0%, #263646 46%, #21303f 100%)",
        }}
      >
        {/* warm amber glow, built from the brand gold */}
        <div
          style={{
            position: "absolute",
            top: "-160px",
            right: "-120px",
            width: "560px",
            height: "560px",
            borderRadius: "9999px",
            background:
              "radial-gradient(circle, rgba(244,85,11,0.30) 0%, rgba(244,85,11,0) 70%)",
          }}
        />

        {/* wordmark row */}
        <div style={{ display: "flex", alignItems: "center", gap: "24px" }}>
          <img src={`data:image/png;base64,${logo}`} width={76} height={76} alt="" />
          <div
            style={{
              fontSize: "40px",
              fontWeight: 600,
              letterSpacing: "0.24em",
              textTransform: "uppercase",
              color: "rgba(246,239,226,0.85)",
            }}
          >
            Postie
          </div>
        </div>

        {/* headline */}
        <div style={{ display: "flex", flexDirection: "column", gap: "20px" }}>
          <div
            style={{
              display: "flex",
              flexDirection: "column",
              fontSize: "86px",
              fontWeight: 700,
              lineHeight: 1.05,
              letterSpacing: "-0.02em",
              maxWidth: "900px",
            }}
          >
            <div style={{ display: "flex" }}>Your photos,</div>
            <div style={{ display: "flex", color: "#f4550b" }}>as postcards.</div>
          </div>
          <div
            style={{
              fontSize: "34px",
              lineHeight: 1.35,
              color: "rgba(246,239,226,0.8)",
              maxWidth: "860px",
            }}
          >
            An instant camera for iPhone. Load a film, watch the print develop,
            then write on the back. 21 films, all processed on your phone.
          </div>
        </div>

        {/* footer badge */}
        <div style={{ display: "flex", alignItems: "center", gap: "16px" }}>
          <div
            style={{
              width: "12px",
              height: "12px",
              borderRadius: "9999px",
              background: "#f4550b",
            }}
          />
          <div
            style={{
              fontSize: "28px",
              letterSpacing: "0.08em",
              color: "rgba(246,239,226,0.85)",
            }}
          >
            iPhone · Available on the App Store · gettumbleapp.com
          </div>
        </div>
      </div>
    ),
    { ...size },
  );
}
