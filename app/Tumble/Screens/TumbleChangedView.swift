import SwiftUI
import TumbleKit

/// Shown once to people updating from an older Tumble.
struct TumbleChangedView: View {
    let onDone: () -> Void

    var body: some View {
        ZStack {
            GraincoreBackground()
            VStack(spacing: 0) {
                ScrollView {
                    VStack(alignment: .leading, spacing: 24) {
                        VStack(alignment: .leading, spacing: 10) {
                            Text("What's new")
                                .trackedLabel()
                                .foregroundStyle(Palette.amber)
                            Text("Tumble is a camera")
                                .font(Typography.heroTitle)
                                .foregroundStyle(Palette.textPrimary)
                                .accessibilityAddTraits(.isHeader)
                            Text("Load a film, take a photo or pick one from your library, and watch the print develop. Then finish it as a photo or a postcard.")
                                .font(Typography.body)
                                .foregroundStyle(Palette.textSecondary)
                                .fixedSize(horizontal: false, vertical: true)
                        }

                        VStack(alignment: .leading, spacing: 18) {
                            row("camera", "The camera opens first, with your film loaded")
                            row("shippingbox", "Load any film from the shelf")
                            row("photo.on.rectangle.angled", "Pick a photo from your library any time")
                            row("rectangle.portrait.on.rectangle.portrait", "Finish as a photo or postcard")
                            row("slider.horizontal.3", "Adjust the crop and strength when you want")
                        }
                        .padding(20)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(Palette.blueDeep.opacity(0.72), in: RoundedRectangle(cornerRadius: 20, style: .continuous))
                        .overlay(RoundedRectangle(cornerRadius: 20, style: .continuous).stroke(Palette.hairline))
                    }
                    .padding(.horizontal, 24)
                    .padding(.top, 56)
                    .padding(.bottom, 24)
                }
                .scrollIndicators(.hidden)

                Button("Open the camera", action: onDone)
                    .buttonStyle(PrimaryButtonStyle(height: 54))
                    .padding(.horizontal, 24)
                    .padding(.bottom, 16)
            }
        }
    }

    private func row(_ icon: String, _ text: String) -> some View {
        HStack(spacing: 14) {
            Image(systemName: icon)
                .font(.system(size: 17, weight: .semibold))
                .foregroundStyle(Palette.amber)
                .frame(width: 26)
            Text(text)
                .font(Typography.headline)
                .foregroundStyle(Palette.textPrimary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .accessibilityElement(children: .combine)
    }
}
