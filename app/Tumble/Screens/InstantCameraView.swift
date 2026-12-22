import AVFoundation
import PhotosUI
import SwiftData
import SwiftUI
import TumbleAnalytics
import TumbleKit
import UIKit

/// Tumble's first screen: an instant camera. The viewfinder shows the loaded
/// film live; Film opens the shelf, Library takes a photo from the camera
/// roll, and the shutter takes a new one. Either way a print comes out of
/// the slot once, develops, and opens in Finish; a library photo opens
/// straight in Adjust. Sharing or saving is the last step; the slot is then
/// empty for the next one.
struct InstantCameraView: View {
    @Environment(AppModel.self) private var app
    @Environment(\.modelContext) private var context
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @AppStorage(FilmStockCatalog.storageKey) private var selectedStockID = FilmStockCatalog.defaultStock.id
    @StateObject private var camera = CameraController()

    /// Set for a new user's first photo: the answer's film is loaded, a hint
    /// shows, and the print opens as their first postcard instead of Finish.
    var firstRun: FirstPostcardIntent? = nil
    var onFirstPostcard: () -> Void = {}
    @State private var firstPostcard: FirstPostcard?

    @State private var permission = AVCaptureDevice.authorizationStatus(for: .video)
    @State private var selectedItem: PhotosPickerItem?
    @State private var showPhotoPicker = false
    @State private var showShelf = false
    @State private var showCollection = false
    @State private var showSettings = false
    @State private var showIntroduction = false
    @State private var busy = false
    @State private var message: String?

    /// The print in Finish, presented over the camera.
    @State private var finishing: FinishingPrint?
    /// A finished print reopened from the Collection, shown once the Collection closes.
    @State private var reopenedDraft: EditDraft?

    @State private var ejecting: EjectingPrint?
    @State private var ejectOut = false
    @State private var ejectDeveloped = false
    @State private var ejectTask: Task<Void, Never>?
    @State private var flash = 0.0
    @State private var slotFrame: CGRect = .zero
    /// The debug viewfinder photo, seen through the loaded film.
    @State private var demoThroughFilm: UIImage?

    private var loadedStock: FilmStock { FilmStockCatalog.resolve(selectedStockID) }
    /// Whether something full-screen hides the viewfinder, so the camera can rest.
    private var viewfinderHidden: Bool { finishing != nil || firstPostcard != nil || showCollection || showIntroduction }

    var body: some View {
        GeometryReader { proxy in
            let side = min(proxy.size.width - 50, proxy.size.height * 0.46, 420)
            ZStack {
                VStack(spacing: 0) {
                    topBar
                        .padding(.top, 8)
                    viewfinder
                        .frame(width: side, height: side)
                        .padding(.top, 18)
                    PrintSlot()
                        .frame(width: side - 30)
                        .onGeometryChange(for: CGRect.self) { $0.frame(in: .named(Self.space)) } action: { slotFrame = $0 }
                        .padding(.top, 22)
                        .zIndex(1)
                    if firstRun != nil, ejecting == nil { firstRunHint.padding(.top, 22) }
                    Spacer(minLength: 12)
                    controls
                        .padding(.bottom, 16)
                }
                .padding(.horizontal, 20)

                if let ejecting { ejectLayer(ejecting) }

                Color.white
                    .opacity(flash)
                    .ignoresSafeArea()
                    .allowsHitTesting(false)
            }
            .coordinateSpace(.named(Self.space))
        }
        // Finish, the Collection and the introduction cover the camera completely;
        // keep VoiceOver from reaching the controls underneath.
        .accessibilityHidden(viewfinderHidden)
        .background(CameraBody.shell.ignoresSafeArea())
        .foregroundStyle(CameraBody.ink)
        .background {
            // The picker is hosted on its own view, apart from the covers below.
            Color.clear
                .photosPicker(isPresented: $showPhotoPicker, selection: $selectedItem, matching: .images)
        }
        .task { await appear() }
        .task(id: selectedStockID) {
            guard let demo = cameraDemoImage else { return }
            let stock = loadedStock
            demoThroughFilm = await Task.detached(priority: .userInitiated) {
                TumblePhotoFilter.renderLivePreview(from: demo, stock: stock, maxDimension: 900)
            }.value
        }
        .onChange(of: selectedStockID) { _, _ in updatePreviewFilm() }
        .onChange(of: viewfinderHidden) { _, hidden in
            if hidden {
                stopCamera()
            } else if permission == .authorized {
                startCamera()
            } else if permission == .notDetermined, cameraDemoData == nil {
                requestCamera()
            }
        }
        .onChange(of: selectedItem) { _, item in
            guard let item else { return }
            Task { await importPhoto(item) }
        }
        .onDisappear { stopCamera() }
        .sheet(isPresented: $showShelf) {
            FilmShelfView(loadedStockID: selectedStockID, sample: shelfSample, unlockedOnly: firstRun != nil) { stock in
                load(stock)
                showShelf = false
            }
            .environment(app)
            // Six free films fit in a shorter sheet during onboarding.
            .presentationDetents(firstRun != nil ? [.fraction(0.64), .large] : [.large])
            .presentationCornerRadius(28)
            .presentationBackground(CameraBody.shelfPaper)
            .preferredColorScheme(.light)
        }
        .fullScreenCover(item: $finishing) { print in
            PrintFlowView(draft: print.draft, startsAdjusting: print.startsAdjusting, reopened: print.reopened)
                .environment(app)
                .preferredColorScheme(.dark)
        }
        .fullScreenCover(item: $firstPostcard) { first in
            FirstPostcardView(draft: first.draft, source: first.source) {
                firstPostcard = nil
                onFirstPostcard()
            }
            .environment(app)
            .preferredColorScheme(.dark)
        }
        .fullScreenCover(isPresented: $showCollection, onDismiss: {
            guard let reopenedDraft else { return }
            self.reopenedDraft = nil
            finishing = FinishingPrint(draft: reopenedDraft, reopened: true)
        }) {
            CollectionView { draft in
                reopenedDraft = draft
                showCollection = false
            }
            .environment(app)
            .repairingSafeArea()
            .preferredColorScheme(.dark)
        }
        .sheet(isPresented: $showSettings) {
            TumbleSettingsView(onReplayIntroduction: { showIntroduction = true })
                .environment(app)
                .preferredColorScheme(.dark)
        }
        .fullScreenCover(isPresented: $showIntroduction) {
            WelcomeOnboarding { intent in
                load(intent.stock)
                showIntroduction = false
            }
            .preferredColorScheme(.light)
        }
        .alert("Tumble", isPresented: Binding(
            get: { message != nil },
            set: { if !$0 { message = nil } }
        )) { Button("OK") { message = nil } } message: { Text(message ?? "") }
        .onOpenURL { url in
            guard url.scheme == "tumble", url.host == "camera" else { return }
            requestCamera()
        }
    }

    private static let space = "cameraBody"

    // MARK: Top bar

    private var topBar: some View {
        HStack {
            CollectionPileButton { showCollection = true }
                .disabled(firstRun != nil)
                .opacity(firstRun != nil ? 0.4 : 1)
                // As wide as the flash and settings pair, so the wordmark stays centred.
                .frame(width: 96, alignment: .leading)
            Spacer()
            Text("Tumble")
                .font(Typography.display(30, weight: .regular))
                .italic()
                .accessibilityAddTraits(.isHeader)
            Spacer()
            HStack(spacing: 8) {
                ShellButton(
                    systemName: camera.flashMode == .on ? "bolt.fill" : "bolt.slash",
                    accessibilityLabel: camera.flashMode == .on ? "Flash on" : "Flash off",
                    lit: camera.flashMode == .on
                ) { camera.toggleFlash() }
                .disabled(!camera.supportsFlash)
                .opacity(camera.supportsFlash ? 1 : 0.45)
                ShellButton(systemName: "gearshape", accessibilityLabel: "Settings") { showSettings = true }
                    .disabled(firstRun != nil)
                    .opacity(firstRun != nil ? 0.4 : 1)
            }
        }
    }

    /// The one hint on a new user's camera.
    private var firstRunHint: some View {
        (Text(loadedStock.name).bold() + Text(" is loaded. Take a photo, or pick one from your library."))
            .font(Typography.sans(15))
            .foregroundStyle(CameraBody.paper)
            .multilineTextAlignment(.center)
            .fixedSize(horizontal: false, vertical: true)
            .padding(.horizontal, 16)
            .padding(.vertical, 14)
            .frame(maxWidth: 320)
            .background(CameraBody.ink, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            .transition(.opacity)
    }

    // MARK: Viewfinder

    private var viewfinder: some View {
        ZStack {
            if let demo = cameraDemoImage {
                Image(uiImage: demoThroughFilm ?? demo).resizable().scaledToFill()
            } else if permission == .authorized {
                LiveFilmCameraPreview(session: camera.session, renderer: camera.previewRenderer)
            } else {
                permissionPlaceholder
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color(hex: 0x2E4052))
        .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
        .overlay(alignment: .topLeading) { filmPill.padding(12) }
        .overlay(alignment: .bottomTrailing) {
            if permission == .authorized && camera.canSwitchCameras {
                Button { camera.switchCamera() } label: {
                    Image(systemName: "arrow.triangle.2.circlepath.camera")
                        .font(.system(size: 17, weight: .semibold))
                        .foregroundStyle(Palette.cream)
                        .frame(width: 44, height: 44)
                        .background(Color(hex: 0x0D0E10).opacity(0.55), in: Circle())
                }
                .buttonStyle(PressableButtonStyle())
                .accessibilityLabel("Switch camera")
                .padding(10)
            }
        }
        .padding(11)
        .background(CameraBody.ink, in: RoundedRectangle(cornerRadius: 30, style: .continuous))
        .shadow(color: CameraBody.shadow.opacity(0.25), radius: 15, y: 14)
        .contentShape(RoundedRectangle(cornerRadius: 30, style: .continuous))
        .onTapGesture { if permission != .authorized { requestCamera() } }
    }

    private var filmPill: some View {
        Button { openShelf() } label: {
            HStack(spacing: 6) {
                Circle().fill(FilmBoxColor.color(for: loadedStock.id)).frame(width: 8, height: 8)
                Text(loadedStock.name.uppercased())
                    .font(CameraBody.mono(11))
                    .tracking(0.6)
                    .lineLimit(1)
            }
            .foregroundStyle(Palette.cream)
            .padding(.horizontal, 10)
            .padding(.vertical, 6)
            .background(Color(hex: 0x0D0E10).opacity(0.62), in: Capsule())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("\(loadedStock.name) loaded")
        .accessibilityHint("Opens the film shelf")
    }

    @ViewBuilder private var permissionPlaceholder: some View {
        VStack(spacing: 10) {
            Image(systemName: permission == .denied ? "video.slash" : "camera.aperture")
                .font(.system(size: 36, weight: .light))
                .foregroundStyle(Palette.amber)
            Text(permission == .denied ? "The camera is off" : "Tap to turn on the camera")
                .font(Typography.display(21))
                .foregroundStyle(Palette.cream)
                .multilineTextAlignment(.center)
            Text("Library works without it.")
                .font(Typography.sans(13))
                .foregroundStyle(Palette.cream.opacity(0.68))
            if permission == .denied {
                Button("Open Settings") { openSystemSettings() }
                    .font(Typography.sans(14, weight: .bold))
                    .foregroundStyle(Palette.amber)
                    .padding(.top, 4)
            }
        }
        .padding(20)
    }

    // MARK: Controls

    private var controls: some View {
        HStack(alignment: .top) {
            Button { openShelf() } label: {
                VStack(spacing: 8) {
                    MiniFilmBox(stock: loadedStock)
                    Text("Film").font(Typography.sans(13, weight: .semibold))
                }
                .frame(width: 78)
            }
            .buttonStyle(PressableButtonStyle())
            .accessibilityLabel("Film, \(loadedStock.name) loaded")
            .accessibilityHint("Opens the film shelf")
            .accessibilityIdentifier("camera.film")

            Spacer()
            ShutterButton(busy: busy) { shoot() }
                .disabled(busy || ejecting != nil)
            Spacer()

            Button {
                TumbleAnalytics.shared.capture(.sourceSelected(source: EditSourceKind.library.rawValue))
                showPhotoPicker = true
            } label: {
                VStack(spacing: 8) {
                    LibraryStack()
                    Text("Library").font(Typography.sans(13, weight: .semibold))
                }
                .frame(width: 78)
            }
            .buttonStyle(PressableButtonStyle())
            .disabled(busy || ejecting != nil)
            .accessibilityLabel("Library")
            .accessibilityHint("Choose a photo from your camera roll")
        }
        .padding(.horizontal, 12)
    }

    // MARK: Eject

    private func ejectLayer(_ print: EjectingPrint) -> some View {
        let size = EjectingPrintView.size
        return ZStack {
            CameraBody.ink.opacity(0.35)
                .ignoresSafeArea()
                .onTapGesture { openEjected() }
            Button { openEjected() } label: {
                EjectingPrintView(image: print.image, caption: print.caption, developed: ejectDeveloped)
                    .offset(y: ejectOut ? 0 : -size.height)
            }
            .buttonStyle(.plain)
            .frame(width: size.width + 40, height: size.height + 40, alignment: .top)
            .clipped()
            .position(x: slotFrame.midX, y: slotFrame.midY + (size.height + 40) / 2)
            .accessibilityLabel(ejectDeveloped ? "Your print is ready" : "Your print is developing")
            .accessibilityHint("Opens Finish")
            PrintSlot()
                .frame(width: slotFrame.width)
                .position(x: slotFrame.midX, y: slotFrame.midY)
        }
        .transition(.opacity)
    }

    // MARK: Actions

    private func appear() async {
        await app.startStore()
        TumbleAnalytics.shared.screen(.camera)
        TumbleAnalytics.shared.capture(.cameraViewed(permission: permissionName))
#if DEBUG
        DebugSeed.run(in: context)
        await DebugSeed.drawerDemo(in: context)
        if DebugLaunch.clearsDraft { await app.drafts.discard() }
        if DebugLaunch.opensSettings { showSettings = true }
        if DebugLaunch.opensPhotoPicker { showPhotoPicker = true }
        if ProcessInfo.processInfo.arguments.contains("-openCollection") || ProcessInfo.processInfo.arguments.contains("-openDrawer") { showCollection = true }
        if ProcessInfo.processInfo.arguments.contains("-shelfDemo") { showShelf = true }
        if await openDemoDraft() { return }
        if ProcessInfo.processInfo.arguments.contains("-ejectDemo"), let data = cameraDemoData {
            await makePrint(data: data, source: .camera)
            return
        }
#endif
        // An edit left open when the app was closed comes straight back.
        if let draft = app.drafts.activeDraft {
            if firstRun != nil {
                firstPostcard = FirstPostcard(draft: draft, source: draft.sourceKind)
            } else {
                finishing = FinishingPrint(draft: draft)
            }
            return
        }
        // A new user's camera asks for access only when the shutter is tapped.
        if firstRun != nil {
            TumbleAnalytics.shared.screen(.onboardingCapture)
            return
        }
        // The demo viewfinder needs no camera, so it never asks for access.
        guard cameraDemoData == nil else { return }
        switch permission {
        case .authorized: startCamera()
        case .notDetermined: requestCamera()
        default: break
        }
    }

    private func openShelf() {
        Haptics.selection()
        TumbleAnalytics.shared.capture(.filmShelfOpened(loadedFilmStockID: selectedStockID))
        showShelf = true
    }

    private func load(_ stock: FilmStock) {
        guard stock.id != selectedStockID else { return }
        selectedStockID = stock.id
        TumbleAnalytics.shared.capture(.filmStockSelected(filmStockID: stock.id, packID: stock.packID))
    }

    private func shoot() {
        guard !busy, ejecting == nil else { return }
        TumbleAnalytics.shared.capture(.sourceSelected(source: EditSourceKind.camera.rawValue))
#if DEBUG
        if let data = cameraDemoData {
            fireFlash()
            Task { await makePrint(data: data, source: .camera) }
            return
        }
#endif
        guard permission == .authorized else {
            requestCamera()
            return
        }
        fireFlash()
        busy = true
        camera.captureResult { result in
            switch result {
            case .success(let photo):
                Task { await makePrint(data: photo.data, source: .camera) }
            case .unavailable(let reason):
                busy = false
                TumbleAnalytics.shared.capture(.sourcePreparationFinished(source: "camera", outcome: "failed", reason: "unavailable"))
                message = reason
            case .failure(let reason, _):
                busy = false
                TumbleAnalytics.shared.capture(.sourcePreparationFinished(source: "camera", outcome: "failed", reason: "capture"))
                message = reason
            }
        }
    }

    private func fireFlash() {
        Haptics.soft()
        flash = reduceMotion ? 0.5 : 1
        withAnimation(.easeOut(duration: 0.5)) { flash = 0 }
    }

    private func importPhoto(_ item: PhotosPickerItem) async {
        busy = true
        defer { selectedItem = nil }
        do {
            guard let data = try await item.loadTransferable(type: Data.self) else {
                busy = false
                TumbleAnalytics.shared.capture(.sourcePreparationFinished(source: "library", outcome: "failed", reason: "unreadable"))
                message = "That image could not be imported."
                return
            }
            await makePrint(data: data, source: .library)
        } catch {
            busy = false
            TumbleAnalytics.shared.capture(.sourcePreparationFinished(source: "library", outcome: "failed", reason: "load"))
            message = "That image could not be imported."
        }
    }

    /// Makes the private draft, renders it through the loaded film, and ejects it.
    private func makePrint(data: Data, source: EditSourceKind) async {
        busy = true
        defer { busy = false }
        var recipe = EditRecipe(stockID: selectedStockID)
        // The viewfinder is square, so a shot comes out the way it was framed.
        if source == .camera { recipe.cropPreset = .square }
        if let firstRun {
            recipe = firstRun.firstRecipe(cropPreset: source == .camera ? .square : nil)
            recipe.stockID = selectedStockID
        }
        do {
            let draft = try await app.drafts.create(imageData: data, source: source, recipe: recipe)
            TumbleAnalytics.shared.capture(.sourcePreparationFinished(source: source.rawValue, outcome: "completed", reason: nil))
            // A library photo is already a picture: it opens straight in
            // Adjust rather than coming out of the camera as a print.
            // The first photo always develops: that reveal is the introduction.
            if source == .library, firstRun == nil {
                finishing = FinishingPrint(draft: draft, startsAdjusting: true)
                return
            }
            let capturedAt = draft.capturedAt
            let image = await Task.detached(priority: .userInitiated) {
                TumblePhotoFilter.renderEditedPreview(from: data, recipe: recipe, capturedAt: capturedAt, maxDimension: 720)
            }.value
            eject(EjectingPrint(draft: draft, image: image, caption: recipe.stock.name))
        } catch {
            TumbleAnalytics.shared.capture(.sourcePreparationFinished(source: source.rawValue, outcome: "failed", reason: "draft"))
            message = "Tumble could not make a private draft. Nothing was saved."
        }
    }

    private func eject(_ print: EjectingPrint) {
        ejectTask?.cancel()
        ejectOut = false
        ejectDeveloped = false
        withAnimation(.easeOut(duration: 0.2)) { ejecting = print }
        ejectTask = Task { @MainActor in
            try? await Task.sleep(for: .milliseconds(60))
            withAnimation(reduceMotion ? .easeOut(duration: 0.25) : .timingCurve(0.2, 0.8, 0.3, 1, duration: 1.1)) {
                ejectOut = true
            }
            withAnimation(.easeOut(duration: reduceMotion ? 0.4 : 2.4).delay(reduceMotion ? 0.2 : 0.6)) {
                ejectDeveloped = true
            }
            if !reduceMotion { await motorWhirr() }
            try? await Task.sleep(for: .milliseconds(reduceMotion ? 1600 : 2700))
            guard !Task.isCancelled else { return }
#if DEBUG
            // Screenshot scaffolding: leave the developed print in the slot.
            if ProcessInfo.processInfo.arguments.contains("-ejectHold") { return }
#endif
            openEjected()
        }
    }

    /// A short run of light taps while the print feeds out, like the motor.
    private func motorWhirr() async {
        let generator = UIImpactFeedbackGenerator(style: .rigid)
        generator.prepare()
        for _ in 0..<12 {
            guard !Task.isCancelled else { return }
            generator.impactOccurred(intensity: 0.35)
            try? await Task.sleep(for: .milliseconds(75))
        }
    }

    private func openEjected() {
        guard let print = ejecting, finishing == nil, firstPostcard == nil else { return }
        ejectTask?.cancel()
        let draft = app.drafts.activeDraft ?? print.draft
        if firstRun != nil {
            TumbleAnalytics.shared.capture(.onboardingStepCompleted(step: "first_photo"))
            firstPostcard = FirstPostcard(draft: draft, source: draft.sourceKind)
        } else {
            finishing = FinishingPrint(draft: draft)
        }
        Task { @MainActor in
            // Clear the print once the cover has slid over it.
            try? await Task.sleep(for: .milliseconds(600))
            ejecting = nil
        }
    }

    // MARK: Camera

    private var permissionName: String {
        switch permission {
        case .authorized: "authorized"
        case .denied: "denied"
        case .restricted: "restricted"
        case .notDetermined: "not_determined"
        @unknown default: "unknown"
        }
    }

    private func requestCamera() {
        switch AVCaptureDevice.authorizationStatus(for: .video) {
        case .authorized:
            permission = .authorized
            startCamera()
        case .notDetermined:
            Task {
                let granted = await AVCaptureDevice.requestAccess(for: .video)
                permission = granted ? .authorized : .denied
                TumbleAnalytics.shared.capture(.permissionResponded(
                    permission: "camera",
                    outcome: granted ? "granted" : "denied",
                    context: "instant_camera"
                ))
                if granted { startCamera() }
            }
        case .denied, .restricted:
            permission = .denied
        @unknown default:
            permission = .denied
        }
    }

    private func startCamera() {
        guard cameraDemoImage == nil, !viewfinderHidden else { return }
        updatePreviewFilm()
        camera.start()
        TumbleAnalytics.shared.pauseReplay()
    }

    private func stopCamera() {
        camera.stop()
        TumbleAnalytics.shared.resumeReplay()
    }

    private func updatePreviewFilm() {
        camera.previewStock = loadedStock
        camera.previewIntensity = 1
    }

    private func openSystemSettings() {
        guard let url = URL(string: UIApplication.openSettingsURLString) else { return }
        UIApplication.shared.open(url)
    }

    /// The photo the shelf's film boxes show.
    private var shelfSample: UIImage? {
        cameraDemoImage ?? UIImage(named: "sample-coastal-drive")
    }

    // MARK: Debug

    private var cameraDemoData: Data? {
#if DEBUG
        guard ProcessInfo.processInfo.arguments.contains("-cameraDemo") else { return nil }
        // UI tests have no copied photo, so fall back to a bundled sample.
        return DebugLaunch.demoImageData
            ?? UIImage(named: "sample-coastal-drive")?.jpegData(compressionQuality: 0.92)
#else
        return nil
#endif
    }

    private var cameraDemoImage: UIImage? { Self.cameraDemoImage }

    private static let cameraDemoImage: UIImage? = {
#if DEBUG
        guard ProcessInfo.processInfo.arguments.contains("-cameraDemo") else { return nil }
        return (DebugLaunch.demoImageData ?? UIImage(named: "sample-coastal-drive")?.jpegData(compressionQuality: 0.92))
            .flatMap(UIImage.init(data:))
#else
        return nil
#endif
    }()

#if DEBUG
    /// `-finishDemo` and `-studioDemo` open a sample print in Finish, or in
    /// Adjust, for screenshots.
    private func openDemoDraft() async -> Bool {
        let arguments = ProcessInfo.processInfo.arguments
        let adjusting = arguments.contains("-studioDemo")
        guard adjusting || arguments.contains("-finishDemo") else { return false }
        guard let data = DebugLaunch.demoImageData
            ?? UIImage(named: "onboarding-editorial")?.jpegData(compressionQuality: 0.96)
            ?? FilmScene.goldenHour.image(size: 1600).jpegData(compressionQuality: 0.96)
        else { return false }
        let stockID = DebugLaunch.value(for: "-demoStock") ?? selectedStockID
        guard var draft = try? await app.drafts.create(imageData: data, source: .library, stockID: stockID) else { return false }
        if let crop = DebugLaunch.value(for: "-demoCrop"), let preset = CropPreset(rawValue: crop) {
            draft.recipe.cropPreset = preset
        }
        if let frame = DebugLaunch.value(for: "-demoFrame"), PostcardFrameStyle(rawValue: frame) != nil {
            draft.recipe.frameID = frame
        }
        if let note = DebugLaunch.value(for: "-demoNote") {
            draft.recipe.note = note
        }
        if arguments.contains("-demoBack") {
            draft.recipe.back.isIncluded = true
            if let text = DebugLaunch.value(for: "-demoBackMessage") { draft.recipe.back.message = PostcardMessage.clamp(text) }
            if let place = DebugLaunch.value(for: "-demoPlace") { draft.recipe.back.place = PostcardPlace.clamp(place) }
            if let stamp = DebugLaunch.value(for: "-demoStamp") { draft.recipe.back.stampID = stamp }
            if let paper = DebugLaunch.value(for: "-demoPaper") { draft.recipe.back.paperID = paper }
        }
        if let top = DebugLaunch.value(for: "-demoTopStock") {
            draft.recipe.topStockID = top
            if let amount = DebugLaunch.value(for: "-demoTopIntensity").flatMap(Double.init) {
                draft.recipe.topIntensity = amount
            }
        }
        if let degrees = DebugLaunch.value(for: "-demoStraighten").flatMap(Double.init) {
            draft.recipe.straighten = degrees
        }
        app.drafts.update(draft.recipe)
        finishing = FinishingPrint(draft: app.drafts.activeDraft ?? draft, startsAdjusting: adjusting)
        return true
    }
#endif
}

private struct FinishingPrint: Identifiable {
    let id = UUID()
    let draft: EditDraft
    var startsAdjusting = false
    var reopened = false
}

private struct FirstPostcard: Identifiable {
    let id = UUID()
    let draft: EditDraft
    let source: EditSourceKind
}

private struct EjectingPrint {
    let draft: EditDraft
    let image: UIImage?
    let caption: String
}

/// The Library button's picture: two prints, one tipped behind the other.
private struct LibraryStack: View {
    private static let sample = UIImage(named: "sample-rainy-crosswalk")

    var body: some View {
        ZStack(alignment: .topLeading) {
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(Color(hex: 0xCDBFA5))
                .frame(width: 56, height: 60)
                .rotationEffect(.degrees(8))
                .offset(x: 8, y: 4)
            Color.clear
                .frame(width: 56, height: 60)
                .overlay {
                    if let image = Self.sample {
                        Image(uiImage: image).resizable().scaledToFill()
                    } else {
                        Color(hex: 0x2E4052)
                    }
                }
                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).stroke(CameraBody.paper, lineWidth: 3))
                .shadow(color: CameraBody.shadow.opacity(0.2), radius: 5, y: 4)
        }
        .frame(width: 64, height: 64, alignment: .topLeading)
        .accessibilityHidden(true)
    }
}
