import SwiftUI
import TumbleAnalytics
import TumbleKit
import UIKit

/// The editing flow for one print: Finish, with Adjust (films, strength,
/// crop) shown over it. A shot opens on Finish once its print has developed;
/// a library photo opens straight on Adjust. Sharing or saving ends the
/// flow; leaving any other way asks before throwing the print away.
struct PrintFlowView: View {
    @Environment(AppModel.self) private var app
    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    let draft: EditDraft
    /// Whether this print was reopened from the Collection, where it is already kept.
    let reopened: Bool

    @State private var recipe: EditRecipe
    @State private var adjusting: Bool
    /// The recipe when Adjust opened, restored if it is cancelled.
    @State private var recipeBeforeAdjusting: EditRecipe
    /// Bumped each time Adjust opens, so it starts from the current recipe.
    @State private var adjustSession = 0
    @State private var hasShownFinish: Bool
    @State private var confirmClose = false

    init(draft: EditDraft, startsAdjusting: Bool = false, reopened: Bool = false) {
        self.draft = draft
        self.reopened = reopened
        _recipe = State(initialValue: draft.recipe)
        _recipeBeforeAdjusting = State(initialValue: draft.recipe)
        _adjusting = State(initialValue: startsAdjusting)
        _hasShownFinish = State(initialValue: !startsAdjusting)
    }

    var body: some View {
        ZStack {
            FinishView(
                draft: draft,
                recipe: $recipe,
                onSaved: { dismiss() },
                onAdjust: openAdjust,
                onClose: { confirmClose = true }
            )
            .accessibilityHidden(adjusting)

            if adjusting {
                StudioView(
                    draft: EditDraft(copying: draft, recipe: recipe),
                    onSaved: {},
                    onDone: { adjusted in
                        recipe = adjusted
                        showFinish()
                    },
                    onCancel: cancelAdjust
                )
                .id(adjustSession)
                .transition(reduceMotion ? .opacity : .move(edge: .bottom))
                .zIndex(1)
            }
        }
        // Share or Save is the last step. Leaving any other way throws the
        // print away, so nothing comes back out of the camera later.
        .alert(reopened ? "Discard your changes?" : "Throw this print away?", isPresented: $confirmClose) {
            Button("Keep editing", role: .cancel) {}
            Button(reopened ? "Discard" : "Throw away", role: .destructive) {
                Task {
                    await app.drafts.discard()
                    dismiss()
                }
            }
        } message: {
            Text(reopened ? "The print stays in your Collection as it was." : "It hasn't been shared or saved.")
        }
        .task {
            if hasShownFinish { captureFinishOpened() }
        }
    }

    private var motion: Animation {
        reduceMotion ? .easeOut(duration: 0.2) : .spring(response: 0.38, dampingFraction: 0.9)
    }

    private func openAdjust() {
        TumbleAnalytics.shared.capture(.adjustOpened)
        recipeBeforeAdjusting = recipe
        adjustSession += 1
        withAnimation(motion) { adjusting = true }
    }

    private func showFinish() {
        withAnimation(motion) { adjusting = false }
        if !hasShownFinish {
            hasShownFinish = true
            captureFinishOpened()
        }
    }

    /// ✕ in Adjust. Opened from Finish, it drops the changes and goes back.
    /// As the first screen (a library photo), there is nothing to go back
    /// to, so it asks before throwing the print away.
    private func cancelAdjust() {
        guard hasShownFinish else {
            confirmClose = true
            return
        }
        recipe = recipeBeforeAdjusting
        app.drafts.update(recipeBeforeAdjusting)
        withAnimation(motion) { adjusting = false }
    }

    private func captureFinishOpened() {
        TumbleAnalytics.shared.capture(.finishOpened(
            filmStockID: recipe.stockID,
            premium: !app.purchases.isUnlocked(recipe)
        ))
    }
}

private extension EditDraft {
    init(copying draft: EditDraft, recipe: EditRecipe) {
        self = draft
        self.recipe = recipe
    }
}

/// A print on its way out of the slot: washed out at first, then settling
/// into the film over a couple of seconds.
struct EjectingPrintView: View {
    let image: UIImage?
    let caption: String
    let developed: Bool

    static let size = CGSize(width: 268, height: 330)

    var body: some View {
        VStack(spacing: 0) {
            Color.clear
                .frame(width: 240, height: 240)
                .overlay {
                    if let image {
                        Image(uiImage: image).resizable().scaledToFill()
                    } else {
                        Color(hex: 0x2E4052)
                    }
                }
                .clipped()
                .saturation(developed ? 1 : 0)
                .contrast(developed ? 1 : 0.3)
                .overlay(Color(hex: 0xE6E0D3).opacity(developed ? 0 : 0.82))
                .blur(radius: developed ? 0 : 2)
            Text(caption)
                .font(Typography.scriptFixed(23))
                .foregroundStyle(CameraBody.ink)
                .lineLimit(1)
                .padding(.top, 12)
            Text("Developing · tap to finish")
                .font(Typography.sansFixed(11, weight: .medium))
                .tracking(0.4)
                .foregroundStyle(CameraBody.inkSoft)
            Spacer(minLength: 0)
        }
        .padding(.top, 14)
        .frame(width: Self.size.width, height: Self.size.height)
        .background(CameraBody.paper)
        .clipShape(UnevenRoundedRectangle(bottomLeadingRadius: 4, bottomTrailingRadius: 4))
        .shadow(color: .black.opacity(0.35), radius: 15, y: 16)
    }
}
