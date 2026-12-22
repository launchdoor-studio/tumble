import SwiftUI
import TumbleKit

/// Shown once to people updating from Tumble, which became Postie in 3.2. Built from the same
/// pieces as the first-run welcome - the camera's cream body, the postcard
/// pair and the ink button - so the update reads as the same app.
struct TumbleChangedView: View {
    let onDone: () -> Void

    var body: some View {
        ZStack {
            CameraBody.shell.ignoresSafeArea()
            VStack(spacing: 0) {
                Text("Postie")
                    .font(Typography.display(30, weight: .regular))
                    .italic()
                    .padding(.top, 12)
                WelcomeCards()
                    .frame(maxHeight: 300)
                    .padding(.top, 14)
                    .accessibilityHidden(true)
                VStack(spacing: 10) {
                    Text("Tumble is now Postie")
                        .font(Typography.sans(13, weight: .bold))
                        .tracking(1.6)
                        .textCase(.uppercase)
                        .foregroundStyle(CameraBody.completeTag)
                    Text("An instant camera for postcards.")
                        .font(Typography.display(32, weight: .regular))
                        .multilineTextAlignment(.center)
                        .fixedSize(horizontal: false, vertical: true)
                        .accessibilityAddTraits(.isHeader)
                }
                .padding(.top, 10)
                VStack(alignment: .leading, spacing: 14) {
                    row("camera", "Load a film, shoot, and watch the print develop.")
                    row("photo.on.rectangle.angled", "Or pick a photo from your library.")
                    row("envelope", "Turn it into a postcard and write on the back.")
                }
                .padding(.vertical, 18)
                .padding(.horizontal, 18)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(CameraBody.paper, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                .shadow(color: CameraBody.shadow.opacity(0.1), radius: 10, y: 6)
                .padding(.top, 18)
                Spacer(minLength: 16)
                Button {
                    Haptics.selection()
                    onDone()
                } label: {
                    Text("Open the camera")
                        .font(Typography.sans(17, weight: .semibold))
                        .frame(maxWidth: .infinity, minHeight: 56)
                        .foregroundStyle(CameraBody.paper)
                        .background(CameraBody.ink, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                }
                .buttonStyle(PressableButtonStyle())
            }
            .padding(.horizontal, 28)
            .padding(.bottom, 16)
            .dynamicTypeSize(...DynamicTypeSize.accessibility2)
        }
        .foregroundStyle(CameraBody.ink)
    }

    private func row(_ icon: String, _ text: String) -> some View {
        HStack(spacing: 14) {
            Image(systemName: icon)
                .font(.system(size: 16, weight: .semibold))
                .foregroundStyle(CameraBody.inkSoft)
                .frame(width: 24)
            Text(text)
                .font(Typography.sans(15, weight: .medium))
                .fixedSize(horizontal: false, vertical: true)
        }
        .accessibilityElement(children: .combine)
    }
}
