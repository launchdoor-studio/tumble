import SwiftData
import SwiftUI
import TumbleAnalytics
import TumbleKit
import UIKit

struct FinishView: View {
    @Environment(AppModel.self) private var app
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var context
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    let draft: EditDraft
    @Binding var recipe: EditRecipe
    let onSaved: () -> Void
    /// Set when Finish opens straight from the camera: the top bar then
    /// closes back to the camera and offers Adjust.
    let onAdjust: (() -> Void)?
    /// Set when Finish opens straight from the camera: ✕ calls this instead
    /// of dismissing, so the camera can ask before throwing the print away.
    let onClose: (() -> Void)?

    @State private var format: FinishFormat
    @State private var filmPreview: UIImage?
    @State private var sourceData: Data?
    @State private var busy = false
    @State private var message: String?
    @State private var showComplete = false
    @State private var showShare = false
    @State private var shareImages: [UIImage] = []
    @State private var shareData: Data?
    @State private var shareBackData: Data?
    @State private var side: PostcardSide = .front
    @State private var flipAngle: Double = 0
    @State private var showDrawing = false
    @State private var sourceHasLocation = false
    @State private var lookingUpPlace = false
    @State private var pendingAction: FinishAction?
    @State private var resumeAfterUnlock = false
    @State private var showSaved = false
    @FocusState private var noteFocused: Bool
    @FocusState private var backFieldFocused: BackField?
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    init(
        draft: EditDraft,
        recipe: Binding<EditRecipe>,
        onSaved: @escaping () -> Void,
        onAdjust: (() -> Void)? = nil,
        onClose: (() -> Void)? = nil
    ) {
        self.draft = draft
        _recipe = recipe
        self.onSaved = onSaved
        self.onAdjust = onAdjust
        self.onClose = onClose
        _format = State(initialValue: recipe.wrappedValue.frameStyle == .none ? .photo : .postcard)
#if DEBUG
        _showComplete = State(initialValue: ProcessInfo.processInfo.arguments.contains("-completeDemo"))
        if ProcessInfo.processInfo.arguments.contains("-demoBack") {
            // Screenshot scaffolding: open on the back with sample content.
            _side = State(initialValue: .back)
            _flipAngle = State(initialValue: 180)
        }
#endif
    }

    private var premium: Bool { !app.purchases.isUnlocked(recipe) }
    private var activeFrame: PostcardFrameStyle {
        format == .photo ? .none : (recipe.frameStyle == .none ? .classicInstant : recipe.frameStyle)
    }
    private var formatName: String { format == .photo ? "photo" : "postcard" }
    /// Whether this export includes the back as a second image.
    private var exportsBack: Bool { format == .postcard && recipe.back.isIncluded }

    var body: some View {
        ZStack {
            EditorBackground()
            VStack(spacing: 0) {
                EditorTopBar(title: "Finish") {
                    if onAdjust != nil {
                        IconButton("xmark", accessibilityLabel: "Back to camera") {
                            if let onClose { onClose() } else { dismiss() }
                        }
                    } else {
                        IconButton("chevron.left", accessibilityLabel: "Back to Studio") { dismiss() }
                    }
                } trailing: {
                    if let onAdjust {
                        Button(action: onAdjust) {
                            Label("Adjust", systemImage: "slider.horizontal.3")
                        }
                        .buttonStyle(PrimaryButtonStyle(fill: false, height: EditorChromeMetrics.topBarPrimaryVisualHeight))
                        .accessibilityHint("Crop the photo and set the film's strength")
                    } else {
                        Color.clear.frame(width: EditorChromeMetrics.minimumHitTarget, height: 1)
                    }
                }
                preview
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .contentShape(Rectangle())
                    .onTapGesture { if typing { endTyping() } }
                    .layoutPriority(1)
                    .padding(.horizontal, EditorChromeMetrics.canvasHorizontalPadding)
                    .padding(.vertical, EditorChromeMetrics.canvasVerticalPadding)
                finishDock
                    .dynamicTypeSize(...DynamicTypeSize.accessibility1)
            }
            .repairingSafeArea()
        }
        .animation(Motion.spring(reduceMotion: reduceMotion), value: format)
        .interactiveDismissDisabled(busy)
        .task {
            TumbleAnalytics.shared.screen(.finish)
            sourceData = await app.drafts.sourceData(for: draft)
            if let sourceData {
                sourceHasLocation = await Task.detached(priority: .utility) {
                    PostmarkPlaceLookup.hasLocation(in: sourceData)
                }.value
            }
            await renderFilmPreview()
        }
        .onChange(of: recipe) { old, new in
            app.drafts.update(recipe)
            // Typing on the card or choosing a stamp must not re-grade the photo.
            if Self.filmChanged(from: old, to: new) {
                Task { await renderFilmPreview() }
            }
        }
        .onChange(of: format) { _, newFormat in
            if newFormat == .photo, side == .back { turn(to: .front) }
        }
        .fullScreenCover(isPresented: $showDrawing) {
            PostcardDrawingSheet(
                back: recipe.back,
                capturedAt: draft.capturedAt,
                aspect: activeFrame.renderAspect(hasNote: !recipe.note.isEmpty),
                onDone: { data, canvasWidth in
                    recipe.back.drawing = data
                    recipe.back.drawingCanvasWidth = data == nil ? 0 : canvasWidth
                    showDrawing = false
                },
                onCancel: { showDrawing = false }
            )
        }
        .onChange(of: showComplete) { _, shown in
            guard !shown, resumeAfterUnlock, app.purchases.isUnlocked(recipe), let pendingAction else { return }
            resumeAfterUnlock = false
            TumbleAnalytics.shared.capture(.exportStarted(format: formatName, action: pendingAction.rawValue, premium: true))
            Task { await perform(pendingAction) }
        }
        .overlay {
            if showSaved {
                savedConfirmation
                    .transition(.opacity.combined(with: .scale(scale: reduceMotion ? 1 : 0.94)))
            }
        }
        .overlay {
            if showComplete {
                CompletePaywallView(
                    source: "premium_export",
                    onUnlocked: { resumeAfterUnlock = true },
                    onClose: { showComplete = false }
                )
                .environment(app)
                .transition(.opacity.combined(with: .scale(scale: 0.98)))
                .zIndex(20)
            }
        }
        .animation(.easeOut(duration: 0.2), value: showComplete)
        .animation(Motion.fade, value: showSaved)
        .sheet(isPresented: $showShare) {
            if !shareImages.isEmpty {
                FinishActivityView(items: shareImages) { completed, error in
                    if completed {
                        TumbleAnalytics.shared.capture(.exportCompleted(
                            format: formatName,
                            action: FinishAction.share.rawValue,
                            frameStyle: activeFrame.rawValue,
                            sides: shareImages.count
                        ))
                        captureBackConfiguration()
                        ReviewPrompter.shared.recordSuccessfulExport()
                        let back = shareBackData
                        let shared = shareData
                        Task {
                            if let shared { await keepInDrawer(shared, back: back) }
                            // From the camera, sharing is the last step, like Save.
                            if onClose != nil {
                                await app.drafts.discard()
                                onSaved()
                            }
                        }
                    } else {
                        TumbleAnalytics.shared.capture(.exportFailed(
                            reason: error == nil ? "cancelled" : "share",
                            format: formatName,
                            action: FinishAction.share.rawValue
                        ))
                    }
                }
            }
        }
        .alert("Postie", isPresented: Binding(
            get: { message != nil },
            set: { if !$0 { message = nil } }
        )) { Button("OK") { message = nil } } message: { Text(message ?? "") }
    }

    private var preview: some View {
        GeometryReader { proxy in
            ZStack {
                if let filmPreview {
                    if format == .photo {
                        Image(uiImage: filmPreview)
                            .resizable()
                            .scaledToFit()
                            .transition(.opacity)
                    } else {
                        let hasNote = !recipe.note.isEmpty
                        let aspect = activeFrame.renderAspect(hasNote: hasNote)
                        // Frame styles draw soft shadows outside their measured
                        // bounds. Reserve that visual overflow as well as a true
                        // 16-point clearance so no paper edge can be clipped.
                        // The turn-over button below the card takes its share too.
                        let width = activeFrame.previewWidth(
                            inside: CGSize(width: proxy.size.width, height: max(1, proxy.size.height - 52)),
                            hasNote: hasNote
                        )
                        VStack(spacing: 12) {
                            flippingCard(width: width, aspect: aspect, hasNote: hasNote)
                            turnOverButton
                        }
                        .transition(.opacity)
                    }
                } else {
                    ProgressView().tint(Palette.amber)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }

    /// True while the keyboard is up for the note or the back.
    private var typing: Bool { noteFocused || backFieldFocused != nil }

    private func endTyping() {
        noteFocused = false
        backFieldFocused = nil
    }

    /// While typing, the dock shows only the field being edited under this
    /// bar, so the card stays visible above the keyboard. Done (or a tap on
    /// the card) puts every control back.
    private var typingBar: some View {
        HStack {
            Text(noteFocused ? "Note under the photo" : "Back of the postcard")
                .font(Typography.captionEmphasized)
                .foregroundStyle(Palette.textSecondary)
            Spacer()
            Button("Done", action: endTyping)
                .font(Typography.headline)
                .foregroundStyle(Palette.amber)
                .frame(minWidth: EditorChromeMetrics.minimumHitTarget, minHeight: 36)
                .accessibilityHint("Closes the keyboard")
        }
        .padding(.horizontal, 16)
    }

    private var finishDock: some View {
        VStack(spacing: 10) {
            if typing {
                typingBar
            } else {
            SegmentedPill(
                options: [FinishFormat.photo, .postcard],
                selection: format,
                title: { $0.title },
                icon: { $0.icon }
            ) { choice in
                format = choice
                if choice == .postcard, recipe.frameStyle == .none {
                    recipe.frameID = PostcardFrameStyle.classicInstant.rawValue
                }
                TumbleAnalytics.shared.capture(.finishFormatSelected(format: choice.rawValue))
            }
            .padding(.horizontal, 16)
            }

            if format == .postcard, side == .front {
                VStack(spacing: 10) {
                    if !typing { framePicker }
                    noteField
                        .padding(.horizontal, 16)
                }
                .transition(.move(edge: .bottom).combined(with: .opacity))
            } else if format == .postcard {
                backEditor
                    .transition(.move(edge: .bottom).combined(with: .opacity))
            }

            if !typing { actionBar }
        }
        .animation(Motion.fade, value: typing)
        .padding(.top, 10)
        .background(Palette.surface.ignoresSafeArea(edges: .bottom))
        .overlay(alignment: .top) { Rectangle().fill(Palette.hairline).frame(height: 1) }
    }

    /// The four postcard styles, drawn as small finished postcards using the
    /// photo being edited.
    private var framePicker: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(alignment: .top, spacing: 12) {
                ForEach(PostcardFrameStyle.allCases.filter { $0 != .none }) { style in
                    frameTile(style)
                }
            }
            .padding(.horizontal, 16)
        }
        .accessibilityElement(children: .contain)
        .accessibilityLabel("Postcard style")
    }

    private func frameTile(_ style: PostcardFrameStyle) -> some View {
        let selected = activeFrame == style
        // Every tile is the same size; each card is scaled to fit inside it,
        // so the tall Vintage card never pokes out over its label.
        let tileWidth = EditorChromeMetrics.frameTileWidth
        let tileHeight = tileWidth * 1.3
        let aspect = style.renderAspect(hasNote: false)
        let width = min(tileWidth, tileHeight / aspect)
        return Button {
            guard !selected else { return }
            Haptics.selection()
            selectFrame(style)
        } label: {
            VStack(spacing: 6) {
                ZStack {
                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                        .fill(selected ? Palette.cream.opacity(0.10) : Palette.surfaceRaised)
                    if let filmPreview {
                        PostcardFrameView(
                            style: style,
                            image: filmPreview,
                            note: nil,
                            capturedAt: draft.capturedAt,
                            seed: draft.id.stableSeed,
                            width: width
                        )
                        .frame(width: width, height: width * aspect)
                        .allowsHitTesting(false)
                    }
                }
                .frame(width: tileWidth + 16, height: tileHeight + 12)
                .overlay {
                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                        .stroke(selected ? Palette.amber : Palette.hairline, lineWidth: selected ? 2 : 1)
                }
                Text(style.shortName)
                    .font(selected ? Typography.captionEmphasized : Typography.caption)
                    .foregroundStyle(selected ? Palette.amber : Palette.textSecondary)
                    .lineLimit(1)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(PressableButtonStyle())
        .accessibilityLabel(style.displayName)
        .accessibilityAddTraits(selected ? .isSelected : [])
    }

    private var noteField: some View {
        HStack(spacing: 8) {
            TextField("Add a note", text: Binding(
                get: { recipe.note },
                set: { recipe.note = PostcardNote.clamp($0) }
            ), prompt: Text("Add a note under the photo").foregroundStyle(Palette.ink.opacity(0.45)))
            .font(Typography.script(20))
            .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
            .foregroundStyle(Palette.ink)
            .focused($noteFocused)
            .submitLabel(.done)
            .onSubmit { noteFocused = false }
            .accessibilityLabel("Postcard note")

            if noteFocused || !recipe.note.isEmpty {
                Text("\(recipe.note.count)/\(PostcardNote.maxLength)")
                    .font(Typography.caption.monospacedDigit())
                    .foregroundStyle(Palette.ink.opacity(0.55))
                    .accessibilityLabel("\(PostcardNote.maxLength - recipe.note.count) characters left")
            }
        }
        .padding(.horizontal, 12)
        .frame(height: EditorChromeMetrics.minimumHitTarget)
        .background(Palette.printStock, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
        .contentShape(Rectangle())
        .onTapGesture { noteFocused = true }
    }

    private func selectFrame(_ style: PostcardFrameStyle) {
        recipe.frameID = style.rawValue
        TumbleAnalytics.shared.capture(.postcardConfigured(
            frameStyle: style.rawValue,
            hasNote: !recipe.note.isEmpty
        ))
    }

    private var actionBar: some View {
        HStack(spacing: 10) {
            Button { request(.share) } label: {
                actionLabel(.share, title: "Share", icon: premium ? "lock.fill" : "square.and.arrow.up", primary: false)
            }
            .buttonStyle(SecondaryButtonStyle(height: EditorChromeMetrics.finishActionHeight))
            .frame(maxWidth: 140)
            .accessibilityLabel("Share")

            Button { request(.save) } label: {
                actionLabel(
                    .save,
                    title: premium ? "Unlock to Save" : "Save",
                    icon: premium ? "lock.fill" : "arrow.down.to.line",
                    primary: true
                )
            }
            .buttonStyle(PrimaryButtonStyle(height: EditorChromeMetrics.finishActionHeight))
            .accessibilityLabel(premium ? "Unlock to Save" : "Save")
        }
        .disabled(busy || filmPreview == nil || showSaved)
        .padding(.horizontal, 16)
        .padding(.bottom, 6)
    }

    private func actionLabel(_ action: FinishAction, title: String, icon: String, primary: Bool) -> some View {
        HStack(spacing: 7) {
            if busy && pendingAction == action {
                ProgressView().tint(primary ? Palette.onAmber : Palette.cream)
            } else {
                Image(systemName: icon).font(.system(size: 14, weight: .semibold))
            }
            Text(title)
        }
    }

    private var savedConfirmation: some View {
        VStack(spacing: 10) {
            Image(systemName: "checkmark.circle.fill")
                .font(.system(size: 44, weight: .regular))
                .foregroundStyle(Palette.amber)
            Text(exportsBack ? "Both sides saved to Photos" : "Saved to Photos")
                .font(Typography.headline)
                .foregroundStyle(Palette.textPrimary)
        }
        .padding(.horizontal, 28)
        .padding(.vertical, 22)
        .background(Palette.surfaceRaised.opacity(0.96), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        .accessibilityElement(children: .combine)
    }

    private func request(_ action: FinishAction) {
        pendingAction = action
        if premium {
            TumbleAnalytics.shared.capture(.premiumExportGated(filmStockID: recipe.stocks.first { !app.purchases.isUnlocked($0) }?.id ?? recipe.stockID, action: action.rawValue))
            showComplete = true
            return
        }
        TumbleAnalytics.shared.capture(.exportStarted(format: formatName, action: action.rawValue, premium: false))
        Task { await perform(action) }
    }

    private func perform(_ action: FinishAction) async {
        busy = true
        defer { busy = false }
        await app.drafts.flush()
        guard let data = await exportData() else {
            TumbleAnalytics.shared.capture(.exportFailed(reason: "render", format: formatName, action: action.rawValue))
            message = "The finished image could not be rendered. Your draft is still safe."
            return
        }

        var backData: Data?
        if exportsBack {
            backData = FinishedExport.renderBack(recipe: recipe, frame: activeFrame, capturedAt: draft.capturedAt)
            guard backData != nil else {
                TumbleAnalytics.shared.capture(.exportFailed(reason: "render_back", format: formatName, action: action.rawValue))
                message = "The back of the postcard could not be rendered. Your draft is still safe."
                return
            }
        }

        switch action {
        case .share:
            guard let image = UIImage(data: data) else {
                TumbleAnalytics.shared.capture(.exportFailed(reason: "decode", format: formatName, action: action.rawValue))
                message = "The finished image could not be prepared."
                return
            }
            shareImages = [image] + [backData.flatMap(UIImage.init(data:))].compactMap { $0 }
            shareData = data
            shareBackData = backData
            showShare = true
        case .save:
            let result = await PhotoLibrarySaver.saveImagesData([data] + [backData].compactMap { $0 })
            guard case .saved = result else {
                let reason = result == .denied ? "photos_permission" : "photos_write"
                TumbleAnalytics.shared.capture(.exportFailed(reason: reason, format: formatName, action: action.rawValue))
                message = result == .denied
                    ? "Allow Postie to add photos in Settings, then try again. Your draft is still safe."
                    : "The finished image could not be saved. Your draft is still safe."
                return
            }
            TumbleAnalytics.shared.capture(.exportCompleted(
                format: formatName,
                action: action.rawValue,
                frameStyle: activeFrame.rawValue,
                sides: backData == nil ? 1 : 2
            ))
            if format == .postcard {
                TumbleAnalytics.shared.capture(.postcardConfigured(frameStyle: activeFrame.rawValue, hasNote: !recipe.note.isEmpty))
                captureBackConfiguration()
            }
            ReviewPrompter.shared.recordSuccessfulExport()
            await keepInDrawer(data, back: backData)
            Haptics.success()
            showSaved = true
            try? await Task.sleep(for: .milliseconds(reduceMotion ? 600 : 900))
            await app.drafts.discard()
            onSaved()
        }
    }

    /// Files what was just exported in the Collection, as the format it went out in.
    private func keepInDrawer(_ finished: Data, back: Data? = nil) async {
        var source = sourceData
        if source == nil { source = await app.drafts.sourceData(for: draft) }
        guard let source else { return }
        var kept = recipe
        kept.frameID = activeFrame.rawValue
        if format == .photo { kept.note = "" }
        await DrawerArchive.keep(draft: draft, recipe: kept, source: source, finished: finished, back: back, in: context)
    }

    // MARK: Postcard back

    /// The card, front or back. It turns on its vertical axis; past 90° the
    /// back shows, counter-rotated so its writing reads the right way round.
    private func flippingCard(width: CGFloat, aspect: CGFloat, hasNote: Bool) -> some View {
        let showingBack = flipAngle.truncatingRemainder(dividingBy: 360) >= 90
        return ZStack {
            if showingBack {
                PostcardBackView(
                    back: recipe.back,
                    capturedAt: draft.capturedAt,
                    width: width,
                    aspect: aspect,
                    showsMessagePlaceholder: true
                )
                .shadow(color: .black.opacity(0.45), radius: width * 0.05, x: 0, y: width * 0.04)
                .rotation3DEffect(.degrees(180), axis: (x: 0, y: 1, z: 0))
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("Back of the postcard")
                .accessibilityValue(recipe.back.message)
            } else if let filmPreview {
                PostcardFrameView(
                    style: activeFrame,
                    image: filmPreview,
                    note: hasNote ? recipe.note : nil,
                    capturedAt: draft.capturedAt,
                    seed: draft.id.stableSeed,
                    width: width
                )
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("\(activeFrame.displayName) postcard preview")
                .accessibilityIdentifier("Postcard style preview")
            }
        }
        .frame(width: width, height: width * aspect)
        .rotation3DEffect(.degrees(reduceMotion ? 0 : flipAngle), axis: (x: 0, y: 1, z: 0), perspective: 0.45)
        .contentShape(Rectangle())
        .onTapGesture {
            if typing { endTyping() } else { turn(to: side == .front ? .back : .front) }
        }
        .accessibilityAddTraits(.isButton)
        .accessibilityHint("Turns the postcard over")
    }

    private var turnOverButton: some View {
        Button {
            turn(to: side == .front ? .back : .front)
        } label: {
            Label(side == .front ? "Write on the back" : "See the front", systemImage: "arrow.trianglehead.2.clockwise.rotate.90")
                .font(Typography.captionEmphasized)
                .foregroundStyle(Palette.textPrimary)
                .padding(.horizontal, 14)
                .frame(height: 36)
                .background(Palette.surfaceRaised, in: Capsule())
                .overlay(Capsule().stroke(Palette.hairline))
                .frame(minHeight: EditorChromeMetrics.minimumHitTarget)
                .contentShape(Rectangle())
        }
        .buttonStyle(PressableButtonStyle())
        .accessibilityIdentifier("Turn postcard over")
    }

    private func turn(to newSide: PostcardSide) {
        guard newSide != side else { return }
        noteFocused = false
        backFieldFocused = nil
        Haptics.soft()
        if newSide == .back, !recipe.back.isIncluded {
            recipe.back.isIncluded = true
        }
        TumbleAnalytics.shared.capture(.postcardSideViewed(side: newSide.rawValue))
        if reduceMotion {
            withAnimation(Motion.fade) {
                side = newSide
                flipAngle = newSide == .back ? 180 : 0
            }
        } else {
            withAnimation(.spring(response: 0.55, dampingFraction: 0.82)) {
                side = newSide
                flipAngle = newSide == .back ? 180 : 0
            }
        }
    }

    private var backEditor: some View {
        VStack(spacing: 10) {
            messageField
                .padding(.horizontal, 16)
            placeRow
                .padding(.horizontal, 16)
            // While typing, the keyboard needs the room; the card stays
            // visible, and Done in the bar above brings these back.
            if !typing {
                backStyleRow
                backToggle
            }
        }
    }

    private var backToggle: some View {
            Toggle(isOn: Binding(
                get: { recipe.back.isIncluded },
                set: { recipe.back.isIncluded = $0 }
            )) {
                Text("Save the back too")
                    .font(Typography.body)
                    .foregroundStyle(Palette.textSecondary)
            }
            .tint(Palette.amber)
            .padding(.horizontal, 16)
            .accessibilityHint("Saves and shares the back as a second image")
    }

    private var messageField: some View {
        TextField("Write on the back", text: Binding(
            get: { recipe.back.message },
            set: { newValue in
                // Return finishes writing, like the caption on the front. The
                // message still wraps onto several lines on the card.
                if newValue.contains("\n") {
                    recipe.back.message = PostcardMessage.clamp(newValue.replacingOccurrences(of: "\n", with: ""))
                    backFieldFocused = nil
                } else {
                    recipe.back.message = PostcardMessage.clamp(newValue)
                }
            }
        ), axis: .vertical)
        .lineLimit(1...3)
        .submitLabel(.done)
        .font(Typography.script(20))
        .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
        .foregroundStyle(Palette.ink)
        .focused($backFieldFocused, equals: .message)
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .frame(minHeight: EditorChromeMetrics.minimumHitTarget)
        .background(Palette.printStock, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
        .accessibilityLabel("Message on the back")
    }

    private var placeRow: some View {
        HStack(spacing: 8) {
            HStack(spacing: 6) {
                Image(systemName: "mappin.and.ellipse")
                    .foregroundStyle(Palette.textTertiary)
                TextField("Place on the postmark", text: Binding(
                    get: { recipe.back.place },
                    set: { recipe.back.place = PostcardPlace.clamp($0) }
                ))
                .font(Typography.body)
                .foregroundStyle(Palette.textPrimary)
                .focused($backFieldFocused, equals: .place)
                .submitLabel(.done)
                .onSubmit { backFieldFocused = nil }
                .accessibilityLabel("Place on the postmark")
            }
            .padding(.horizontal, 12)
            .frame(height: EditorChromeMetrics.minimumHitTarget)
            .background(Palette.surfaceRaised, in: RoundedRectangle(cornerRadius: 10, style: .continuous))

            if sourceHasLocation {
                Button {
                    Task { await usePhotoLocation() }
                } label: {
                    HStack(spacing: 5) {
                        if lookingUpPlace {
                            ProgressView().controlSize(.small).tint(Palette.ink)
                        } else {
                            Image(systemName: "location.fill").font(.system(size: 12, weight: .semibold))
                        }
                        Text("Photo location")
                    }
                    .font(Typography.captionEmphasized)
                    .foregroundStyle(Palette.ink)
                    .padding(.horizontal, 12)
                    .frame(height: EditorChromeMetrics.minimumHitTarget)
                    .background(Palette.cream, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                }
                .buttonStyle(PressableButtonStyle())
                .disabled(lookingUpPlace)
                .accessibilityLabel("Use the photo's location")
                .accessibilityHint("Looks up the town where the photo was taken. Sends only its coordinates to Apple.")
            }
        }
    }

    private var backStyleRow: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                Button {
                    backFieldFocused = nil
                    showDrawing = true
                } label: {
                    Label(recipe.back.hasDrawing ? "Edit drawing" : "Draw", systemImage: "scribble.variable")
                        .font(Typography.captionEmphasized)
                        .foregroundStyle(Palette.onAmber)
                        .padding(.horizontal, 13)
                        .frame(height: EditorChromeMetrics.chipVisualHeight)
                        .background(Palette.amber, in: Capsule())
                        .frame(minHeight: EditorChromeMetrics.minimumHitTarget)
                        .contentShape(Rectangle())
                }
                .buttonStyle(PressableButtonStyle())

                divider
                ForEach(PostcardStamp.allCases) { stamp in
                    Chip(title: stamp.displayName, selected: recipe.back.stamp == stamp) {
                        Haptics.selection()
                        recipe.back.stampID = stamp.rawValue
                    }
                    .accessibilityLabel("\(stamp.displayName) stamp")
                }
                divider
                ForEach(PostcardPaper.allCases) { paper in
                    Chip(title: paper.displayName, selected: recipe.back.paper == paper) {
                        Haptics.selection()
                        recipe.back.paperID = paper.rawValue
                    }
                    .accessibilityLabel("\(paper.displayName) paper")
                }
            }
            .padding(.horizontal, 16)
        }
    }

    private var divider: some View {
        Rectangle().fill(Palette.hairline).frame(width: 1, height: 22)
    }

    private func usePhotoLocation() async {
        guard let sourceData, !lookingUpPlace else { return }
        lookingUpPlace = true
        defer { lookingUpPlace = false }
        let outcome = await PostmarkPlaceLookup.place(for: sourceData)
        switch outcome {
        case .found(let place):
            Haptics.selection()
            recipe.back.place = place
            TumbleAnalytics.shared.capture(.postmarkPlaceLookup(outcome: "found"))
        case .noLocation:
            sourceHasLocation = false
            TumbleAnalytics.shared.capture(.postmarkPlaceLookup(outcome: "no_location"))
        case .failed:
            message = "Couldn't find a place name for this photo. You can type one instead."
            TumbleAnalytics.shared.capture(.postmarkPlaceLookup(outcome: "failed"))
        }
    }

    private func captureBackConfiguration() {
        guard exportsBack else { return }
        let back = recipe.back
        TumbleAnalytics.shared.capture(.postcardBackConfigured(
            stamp: back.stamp.rawValue,
            paper: back.paper.rawValue,
            hasMessage: !back.message.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
            hasDrawing: back.hasDrawing,
            hasPlace: !back.place.isEmpty
        ))
    }

    /// True when a change affects the graded photo, not just the card around it.
    static func filmChanged(from old: EditRecipe, to new: EditRecipe) -> Bool {
        func filmOnly(_ recipe: EditRecipe) -> EditRecipe {
            var copy = recipe
            copy.frameID = PostcardFrameStyle.none.rawValue
            copy.note = ""
            copy.back = PostcardBack()
            return copy
        }
        return filmOnly(old) != filmOnly(new)
    }

    private func renderFilmPreview() async {
        guard let data = sourceData else { return }
        var filmRecipe = recipe
        filmRecipe.frameID = PostcardFrameStyle.none.rawValue
        filmRecipe.note = ""
        let rendered = await Task.detached(priority: .userInitiated) {
            TumblePhotoFilter.renderEditedPreview(
                from: data,
                recipe: filmRecipe,
                capturedAt: draft.capturedAt,
                maxDimension: 1200
            )
        }.value
        guard !Task.isCancelled else { return }
        filmPreview = rendered
    }

    private func exportData() async -> Data? {
        let availableSource: Data?
        if let sourceData {
            availableSource = sourceData
        } else {
            availableSource = await app.drafts.sourceData(for: draft)
        }
        guard let source = availableSource else { return nil }
        return await FinishedExport.render(
            source: source,
            recipe: recipe,
            frame: format == .postcard ? activeFrame : .none,
            capturedAt: draft.capturedAt,
            seed: draft.id.stableSeed
        )
    }
}

private enum FinishFormat: String {
    case photo
    case postcard

    var title: String { rawValue.capitalized }
    var icon: String { self == .photo ? "photo" : "rectangle.portrait.on.rectangle.portrait" }
}

private enum PostcardSide: String {
    case front
    case back
}

private enum BackField: Hashable {
    case message
    case place
}

private enum FinishAction: String, Equatable {
    case save
    case share
}

private struct FinishActivityView: UIViewControllerRepresentable {
    let items: [Any]
    let completion: (Bool, Error?) -> Void

    func makeUIViewController(context: Context) -> UIActivityViewController {
        let controller = UIActivityViewController(activityItems: items, applicationActivities: nil)
        controller.completionWithItemsHandler = { _, completed, _, error in
            completion(completed, error)
        }
        return controller
    }

    func updateUIViewController(_ controller: UIActivityViewController, context: Context) {}
}
