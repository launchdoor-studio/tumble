import SwiftData
import SwiftUI
import TumbleAnalytics
import TumbleKit
import UIKit

/// What a new user says they're making. The answer loads a free film and
/// writes the first line on the back of their first postcard; both can be
/// changed later.
enum FirstPostcardIntent: String, CaseIterable, Identifiable {
    case trip
    case friends
    case family
    case moment

    var id: String { rawValue }

    var title: String {
        switch self {
        case .trip: "A trip"
        case .friends: "Friends"
        case .family: "Family"
        case .moment: "Just a moment"
        }
    }

    /// Always a free (Core) film, so the first postcard never meets a paywall.
    var stockID: String {
        switch self {
        case .trip: "sunbleached"
        case .friends: FilmStockCatalog.LegacyID.fadedInstant
        case .family: FilmStockCatalog.LegacyID.warmArchive
        case .moment: "everyday"
        }
    }

    var message: String {
        switch self {
        case .trip: "Wish you were here."
        case .friends: "Miss you already."
        case .family: "Thinking of you."
        case .moment: "A good day."
        }
    }

    var stampID: String {
        switch self {
        case .trip: PostcardStamp.airmail.rawValue
        case .friends: PostcardStamp.sunset.rawValue
        case .family: PostcardStamp.airmail.rawValue
        case .moment: PostcardStamp.aperture.rawValue
        }
    }

    var stock: FilmStock { FilmStockCatalog.resolve(stockID) }

    /// The recipe for the first print: this film, a Classic postcard, and
    /// the back already turned on with the first line written.
    func firstRecipe(cropPreset: CropPreset?) -> EditRecipe {
        var recipe = EditRecipe(stockID: stockID)
        if let cropPreset { recipe.cropPreset = cropPreset }
        recipe.frameID = PostcardFrameStyle.classicInstant.rawValue
        recipe.back.isIncluded = true
        recipe.back.message = PostcardMessage.clamp(message)
        recipe.back.stampID = stampID
        return recipe
    }
}

/// A brand-new user's way in: welcome, one question, then the camera with
/// the film loaded, and their first postcard. Ends on the ordinary camera.
struct FirstRunFlow: View {
    let onDone: () -> Void
    @AppStorage(FilmStockCatalog.storageKey) private var selectedStockID = FilmStockCatalog.defaultStock.id
    @State private var intent: FirstPostcardIntent?

    var body: some View {
        Group {
            if let intent {
                InstantCameraView(firstRun: intent, onFirstPostcard: onDone)
                    .transition(.opacity)
            } else {
                WelcomeOnboarding { choice in
                    selectedStockID = choice.stockID
                    withAnimation(.easeInOut(duration: 0.35)) { intent = choice }
                }
                .transition(.opacity)
            }
        }
        .preferredColorScheme(.light)
    }
}

/// Welcome, then "What are you making today?". Asks for no permission.
struct WelcomeOnboarding: View {
    let onChoose: (FirstPostcardIntent) -> Void
    @State private var asking = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        ZStack {
            CameraBody.shell.ignoresSafeArea()
            if asking {
                question
                    .transition(.asymmetric(insertion: .move(edge: .trailing), removal: .opacity))
            } else {
                welcome
                    .transition(.opacity)
            }
        }
        .foregroundStyle(CameraBody.ink)
        .animation(reduceMotion ? .easeOut(duration: 0.2) : .spring(response: 0.42, dampingFraction: 0.9), value: asking)
        .onAppear {
            TumbleAnalytics.shared.screen(.onboardingWelcome)
            TumbleAnalytics.shared.capture(.onboardingStarted)
        }
    }

    // MARK: Welcome

    private var welcome: some View {
        VStack(spacing: 0) {
            Text("Tumble")
                .font(Typography.display(30, weight: .regular))
                .italic()
                .padding(.top, 12)
            WelcomeCards()
                .frame(maxHeight: 360)
                .padding(.top, 18)
                .accessibilityHidden(true)
            VStack(spacing: 12) {
                Text("Your photos,\nmade into postcards.")
                    .font(Typography.display(36, weight: .regular))
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityAddTraits(.isHeader)
                Text("Take a photo or pick one, load a film, and write on the back.")
                    .font(Typography.sans(16))
                    .foregroundStyle(CameraBody.inkSoft)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(.top, 14)
            Spacer(minLength: 16)
            Button {
                Haptics.selection()
                TumbleAnalytics.shared.capture(.onboardingStepCompleted(step: "welcome"))
                asking = true
            } label: {
                Text("Make your first postcard")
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

    // MARK: Question

    private var question: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                HStack {
                    Spacer()
                    Button("Skip") { choose(.moment, skipped: true) }
                        .font(Typography.sans(15, weight: .semibold))
                        .foregroundStyle(CameraBody.inkSoft)
                        .frame(minWidth: 44, minHeight: 44)
                }
                Text("What are you making today?")
                    .font(Typography.display(34, weight: .regular))
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityAddTraits(.isHeader)
                    .padding(.top, 6)
                Text("We'll load a film and write the first line on the back. You can change both.")
                    .font(Typography.sans(15))
                    .foregroundStyle(CameraBody.inkSoft)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.top, 10)
                VStack(spacing: 12) {
                    ForEach(FirstPostcardIntent.allCases) { intent in
                        answer(intent)
                    }
                }
                .padding(.top, 24)
            }
            .padding(.horizontal, 22)
            .padding(.bottom, 24)
        }
        .scrollBounceBehavior(.basedOnSize)
        .onAppear { TumbleAnalytics.shared.screen(.onboardingQuestion) }
    }

    private func answer(_ intent: FirstPostcardIntent) -> some View {
        Button { choose(intent, skipped: false) } label: {
            HStack(spacing: 14) {
                MiniFilmBox(stock: intent.stock)
                    .scaleEffect(0.78)
                    .frame(width: 50, height: 54)
                VStack(alignment: .leading, spacing: 3) {
                    Text(intent.title)
                        .font(Typography.sans(18, weight: .bold))
                    Text("\(intent.stock.name) · “\(intent.message)”")
                        .font(Typography.sans(13))
                        .foregroundStyle(CameraBody.inkSoft)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                Image(systemName: "chevron.right")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(CameraBody.inkSoft)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
            .frame(minHeight: 84)
            .background(CameraBody.paper, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
            .shadow(color: CameraBody.shadow.opacity(0.10), radius: 6, y: 4)
            .contentShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
        }
        .buttonStyle(PressableButtonStyle())
        .accessibilityLabel(intent.title)
        .accessibilityHint("Loads \(intent.stock.name) and writes \(intent.message) on the back")
    }

    private func choose(_ intent: FirstPostcardIntent, skipped: Bool) {
        Haptics.selection()
        TumbleAnalytics.shared.capture(.onboardingAnswered(intent: skipped ? "skipped" : intent.rawValue))
        TumbleAnalytics.shared.capture(.onboardingStepCompleted(step: "question"))
        onChoose(intent)
    }
}

/// A print and the back of a postcard, tossed on the table.
private struct WelcomeCards: View {
    private static let photo = UIImage(named: "sample-beach-run")
    private static let capturedAt = Date(timeIntervalSince1970: 1_781_000_000)

    var body: some View {
        GeometryReader { proxy in
            let width = min(proxy.size.width * 0.6, 230)
            ZStack {
                PostcardBackView(
                    back: PostcardBack(isIncluded: true, message: "Wish you were here."),
                    capturedAt: Self.capturedAt,
                    width: width,
                    aspect: 1.25
                )
                .frame(width: width, height: width * 1.25)
                .shadow(color: CameraBody.shadow.opacity(0.22), radius: 14, y: 12)
                .rotationEffect(.degrees(-9))
                .offset(x: -proxy.size.width * 0.14, y: -6)

                VStack(alignment: .leading, spacing: 0) {
                    Color.clear
                        .aspectRatio(1, contentMode: .fit)
                        .overlay {
                            if let photo = Self.photo {
                                Image(uiImage: photo).resizable().scaledToFill()
                            }
                        }
                        .clipped()
                    Text("summer, again")
                        .font(Typography.scriptFixed(22))
                        .foregroundStyle(CameraBody.ink.opacity(0.8))
                        .padding(.vertical, 8)
                        .padding(.horizontal, 2)
                }
                .padding([.horizontal, .top], 12)
                .frame(width: width)
                .background(CameraBody.paper)
                .shadow(color: CameraBody.shadow.opacity(0.28), radius: 16, y: 14)
                .rotationEffect(.degrees(6))
                .offset(x: proxy.size.width * 0.12, y: 14)
            }
            .frame(width: proxy.size.width, height: proxy.size.height)
        }
    }
}

/// The first postcard: the developed print, turned over to a back with the
/// first line written, then saved. Shown instead of Finish for a new
/// user's first photo; Adjust and Finish come with the second.
struct FirstPostcardView: View {
    @Environment(AppModel.self) private var app
    @Environment(\.modelContext) private var context
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    let draft: EditDraft
    let source: EditSourceKind
    let onFinished: () -> Void

    @State private var recipe: EditRecipe
    @State private var filmPreview: UIImage?
    @State private var flipAngle: Double = 0
    @State private var phase: Phase = .front
    @State private var busy = false
    @State private var message: String?
    @State private var keptOnlyInTumble = false
    @State private var showConsent = false
    @FocusState private var noteFocused: Bool

    private enum Phase { case front, back, saved }

    private let frame = PostcardFrameStyle.classicInstant

    init(draft: EditDraft, source: EditSourceKind, onFinished: @escaping () -> Void) {
        self.draft = draft
        self.source = source
        self.onFinished = onFinished
        _recipe = State(initialValue: draft.recipe)
    }

    var body: some View {
        ZStack {
            RadialGradient(
                colors: [Color(hex: 0x2A3540), Color(hex: 0x12171C)],
                center: UnitPoint(x: 0.5, y: 0.35),
                startRadius: 10,
                endRadius: 600
            )
            .ignoresSafeArea()

            GeometryReader { proxy in
                VStack(spacing: 0) {
                    Text(phase == .front ? "Developed on \(recipe.stock.name)" : "The back")
                        .font(CameraBody.mono(12))
                        .tracking(1.4)
                        .textCase(.uppercase)
                        .foregroundStyle(Color(hex: 0xC9BDA6))
                        .padding(.top, 16)
                    card(width: min(proxy.size.width - 64, 330, (proxy.size.height - 330) / frame.renderAspect(hasNote: false)))
                        .padding(.top, 24)
                    caption
                        .padding(.top, 22)
                    if phase != .front { noteField.padding(.top, 14) }
                    Spacer(minLength: 12)
                    actions
                }
                .padding(.horizontal, 24)
                .padding(.bottom, 12)
                .frame(width: proxy.size.width, height: proxy.size.height)
            }

            if phase == .saved { savedToast }
        }
        .foregroundStyle(Palette.cream)
        .animation(reduceMotion ? .easeOut(duration: 0.2) : .spring(response: 0.4, dampingFraction: 0.85), value: phase)
        .task {
            TumbleAnalytics.shared.screen(.onboardingDevelop)
            await renderPreview()
        }
        .onChange(of: recipe) { _, new in app.drafts.update(new) }
        .sheet(isPresented: $showConsent) {
            AnalyticsConsentSheet(path: source.rawValue) { onFinished() }
                .presentationDetents([.medium])
                .presentationCornerRadius(28)
                .interactiveDismissDisabled()
                .preferredColorScheme(.light)
        }
        .alert("Tumble", isPresented: Binding(
            get: { message != nil },
            set: { if !$0 { message = nil } }
        )) {
            Button("Try again") { message = nil; Task { await save() } }
            Button("Keep it in Tumble only") { message = nil; Task { await keepWithoutPhotos() } }
        } message: { Text(message ?? "") }
    }

    // MARK: Card

    private func card(width: CGFloat) -> some View {
        let aspect = frame.renderAspect(hasNote: false)
        let showingBack = flipAngle >= 90
        return ZStack {
            if showingBack {
                PostcardBackView(back: recipe.back, capturedAt: draft.capturedAt, width: width, aspect: aspect, showsMessagePlaceholder: true)
                    .rotation3DEffect(.degrees(180), axis: (x: 0, y: 1, z: 0))
                    .accessibilityLabel("The back of your postcard: \(recipe.back.message)")
            } else if let filmPreview {
                PostcardFrameView(style: frame, image: filmPreview, note: nil, capturedAt: draft.capturedAt, seed: draft.id.stableSeed, width: width)
                    .accessibilityLabel("Your postcard, on \(recipe.stock.name)")
            } else {
                ProgressView().tint(Palette.amber)
            }
        }
        .frame(width: width, height: width * aspect)
        .shadow(color: .black.opacity(0.5), radius: 24, y: 18)
        .rotation3DEffect(.degrees(flipAngle), axis: (x: 0, y: 1, z: 0), perspective: 0.5)
    }

    @ViewBuilder private var caption: some View {
        switch phase {
        case .front:
            VStack(spacing: 8) {
                Text("There it is.")
                    .font(Typography.display(30, weight: .regular))
                Text("Now turn it over and write on the back.")
                    .font(Typography.sans(15))
                    .foregroundStyle(Color(hex: 0xC9BDA6))
            }
            .multilineTextAlignment(.center)
        case .back, .saved:
            Text("We wrote the first line. Make it yours.")
                .font(Typography.sans(15))
                .foregroundStyle(Color(hex: 0xC9BDA6))
                .multilineTextAlignment(.center)
        }
    }

    private var noteField: some View {
        TextField("Write something", text: Binding(
            get: { recipe.back.message },
            set: { recipe.back.message = PostcardMessage.clamp($0.replacingOccurrences(of: "\n", with: "")) }
        ))
        .font(Typography.script(22))
        .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
        .foregroundStyle(Palette.ink)
        .focused($noteFocused)
        .submitLabel(.done)
        .onSubmit { noteFocused = false }
        .disabled(phase == .saved)
        .padding(.horizontal, 14)
        .frame(minHeight: 48)
        .background(Palette.printStock, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
        .accessibilityLabel("Note on the back")
    }

    @ViewBuilder private var actions: some View {
        VStack(spacing: 10) {
            switch phase {
            case .front:
                Button { turnOver() } label: {
                    Label("Turn it over", systemImage: "arrow.trianglehead.2.clockwise.rotate.90")
                }
                .buttonStyle(PrimaryButtonStyle(height: 56))
                .disabled(filmPreview == nil)
            case .back:
                Button { Task { await save() } } label: {
                    HStack(spacing: 8) {
                        if busy { ProgressView().tint(Palette.ink) }
                        Text("Save postcard")
                    }
                }
                .buttonStyle(PrimaryButtonStyle(height: 56))
                .disabled(busy)
                Button("See the front") { turn(to: 0) }
                    .buttonStyle(SecondaryButtonStyle(height: 48))
                    .disabled(busy)
            case .saved:
                Button("Start shooting") { finish() }
                    .buttonStyle(PrimaryButtonStyle(height: 56))
            }
        }
        .dynamicTypeSize(...DynamicTypeSize.accessibility1)
    }

    private var savedToast: some View {
        VStack {
            HStack(spacing: 12) {
                Image(systemName: "checkmark")
                    .font(.system(size: 16, weight: .bold))
                    .foregroundStyle(CameraBody.paper)
                    .frame(width: 34, height: 34)
                    .background(Color(hex: 0x5E8B5A), in: Circle())
                VStack(alignment: .leading, spacing: 2) {
                    Text(keptOnlyInTumble ? "Your first postcard is kept" : "Your first postcard is saved")
                        .font(Typography.sans(15, weight: .bold))
                    Text(keptOnlyInTumble ? "It's in your Collection." : "Front and back are in Photos and your Collection.")
                        .font(Typography.sans(13))
                        .foregroundStyle(CameraBody.inkSoft)
                        .fixedSize(horizontal: false, vertical: true)
                }
                Spacer(minLength: 0)
            }
            .foregroundStyle(CameraBody.ink)
            .padding(14)
            .background(CameraBody.paper, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            .shadow(color: .black.opacity(0.4), radius: 16, y: 10)
            .padding(.horizontal, 20)
            .padding(.top, 8)
            .accessibilityElement(children: .combine)
            Spacer()
        }
        .transition(.move(edge: .top).combined(with: .opacity))
    }

    // MARK: Actions

    private func turnOver() {
        TumbleAnalytics.shared.capture(.onboardingStepCompleted(step: "reveal"))
        TumbleAnalytics.shared.screen(.onboardingPayoff)
        turn(to: 180)
        phase = .back
    }

    private func turn(to angle: Double) {
        Haptics.soft()
        if angle == 0 { phase = .front }
        withAnimation(reduceMotion ? .easeOut(duration: 0.2) : .spring(response: 0.6, dampingFraction: 0.82)) {
            flipAngle = angle
        }
    }

    private func renderPreview() async {
        guard let data = await app.drafts.sourceData(for: draft) else { return }
        var filmRecipe = recipe
        filmRecipe.frameID = PostcardFrameStyle.none.rawValue
        filmRecipe.note = ""
        let capturedAt = draft.capturedAt
        filmPreview = await Task.detached(priority: .userInitiated) {
            TumblePhotoFilter.renderEditedPreview(from: data, recipe: filmRecipe, capturedAt: capturedAt, maxDimension: 1200)
        }.value
    }

    private func rendered() async -> (front: Data, back: Data, source: Data)? {
        guard let source = await app.drafts.sourceData(for: draft),
              let front = await FinishedExport.render(source: source, recipe: recipe, frame: frame, capturedAt: draft.capturedAt, seed: draft.id.stableSeed),
              let back = FinishedExport.renderBack(recipe: recipe, frame: frame, capturedAt: draft.capturedAt)
        else { return nil }
        return (front, back, source)
    }

    private func save() async {
        noteFocused = false
        busy = true
        defer { busy = false }
        await app.drafts.flush()
        TumbleAnalytics.shared.capture(.exportStarted(format: "postcard", action: "save", premium: false))
        guard let files = await rendered() else {
            TumbleAnalytics.shared.capture(.exportFailed(reason: "render", format: "postcard", action: "save"))
            message = "Your postcard could not be rendered. Try again, or keep it in Tumble."
            return
        }
        let result = await PhotoLibrarySaver.saveImagesData([files.front, files.back])
        guard case .saved = result else {
            TumbleAnalytics.shared.capture(.exportFailed(reason: result == .denied ? "photos_permission" : "photos_write", format: "postcard", action: "save"))
            message = result == .denied
                ? "Tumble can't add to Photos. Allow it in Settings and try again, or keep the postcard in Tumble for now."
                : "Your postcard could not be saved to Photos. Try again, or keep it in Tumble."
            return
        }
        TumbleAnalytics.shared.capture(.exportCompleted(format: "postcard", action: "save", frameStyle: frame.rawValue, sides: 2))
        ReviewPrompter.shared.recordSuccessfulExport()
        await keep(files)
    }

    private func keepWithoutPhotos() async {
        busy = true
        defer { busy = false }
        guard let files = await rendered() else {
            message = "Your postcard could not be rendered. Try again."
            return
        }
        keptOnlyInTumble = true
        await keep(files)
    }

    private func keep(_ files: (front: Data, back: Data, source: Data)) async {
        await DrawerArchive.keep(draft: draft, recipe: recipe, source: files.source, finished: files.front, back: files.back, in: context)
        TumbleAnalytics.shared.capture(.postcardBackConfigured(
            stamp: recipe.back.stampID,
            paper: recipe.back.paperID,
            hasMessage: !recipe.back.message.isEmpty,
            hasDrawing: false,
            hasPlace: !recipe.back.place.isEmpty
        ))
        TumbleAnalytics.shared.capture(.onboardingStepCompleted(step: "saved"))
        await app.drafts.discard()
        Haptics.success()
        phase = .saved
    }

    /// Where consent is required and not yet given, ask now, after the
    /// first save. Elsewhere analytics is on by default (see Settings).
    private func finish() {
        if TumbleAnalytics.shared.needsConsentPrompt {
            showConsent = true
        } else {
            TumbleAnalytics.shared.capture(.onboardingCompleted(path: source.rawValue, tier: "free"))
            onFinished()
        }
    }
}

/// The analytics question, asked once after the first postcard is saved,
/// only where the law requires consent.
private struct AnalyticsConsentSheet: View {
    let path: String
    let onDone: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Help make Tumble better?")
                .font(Typography.display(28, weight: .regular))
                .accessibilityAddTraits(.isHeader)
            Text("Share anonymous product events, crash diagnostics and masked session replays, such as which screens you reach and which films you load. Never your photos, notes or places.")
                .font(Typography.sans(15))
                .foregroundStyle(CameraBody.inkSoft)
                .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 8)
            Button {
                TumbleAnalytics.shared.setReplayEnabled(true)
                TumbleAnalytics.shared.setEnabled(true)
                // Nothing before consent was recorded, so the funnel starts here.
                TumbleAnalytics.shared.capture(.onboardingCompleted(path: path, tier: "free"))
                onDone()
            } label: {
                Text("Share usage")
                    .font(Typography.sans(17, weight: .semibold))
                    .frame(maxWidth: .infinity, minHeight: 54)
                    .foregroundStyle(CameraBody.paper)
                    .background(CameraBody.ink, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            }
            .buttonStyle(PressableButtonStyle())
            Button { onDone() } label: {
                Text("Not now")
                    .font(Typography.sans(15, weight: .semibold))
                    .frame(maxWidth: .infinity, minHeight: 48)
                    .foregroundStyle(CameraBody.ink)
                    .background(CameraBody.recess.opacity(0.6), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
            }
            .buttonStyle(PressableButtonStyle())
            Text("Change this any time in Settings.")
                .font(Typography.sans(12))
                .foregroundStyle(CameraBody.inkSoft)
                .frame(maxWidth: .infinity)
        }
        .foregroundStyle(CameraBody.ink)
        .padding(24)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .background(CameraBody.paper.ignoresSafeArea())
    }
}
