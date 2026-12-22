import SwiftUI
import TumbleAnalytics
import TumbleKit
import UIKit

struct StudioView: View {
    @Environment(AppModel.self) private var app
    @Environment(\.dismiss) private var dismiss
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    let draft: EditDraft
    let onSaved: () -> Void
    /// Set when Studio is Adjust, shown inside the print flow: Done hands the
    /// adjusted recipe back, and ✕ calls `onCancel`. The flow decides what
    /// both mean; Studio does not dismiss itself.
    let onDone: ((EditRecipe) -> Void)?
    let onCancel: (() -> Void)?

    @State private var recipe: EditRecipe
    @State private var preview: UIImage?
    @State private var originalPreview: UIImage?
    @State private var showingOriginal = false
    @State private var pressingOriginal = false
    @State private var showDiscard = false
    @State private var showFinish = false
    @State private var selectedTool: StudioTool = .film
    @State private var adjustingAmount = false
    @State private var previewRenderTask: Task<Void, Never>?
    @State private var originalPreviewRecipe: EditRecipe?
    @State private var sourceData: Data?
    @State private var previewWorker = StudioPreviewWorker()
    @State private var selectedPackID: String
    @State private var amountBeforeAdjusting: Double = 1
    /// The two ends of the strength slider for the layer being adjusted: the
    /// photo with that film at 0 and at 100. Strength is a straight blend
    /// between them, so while the slider moves the canvas cross-fades these
    /// instead of waiting on a full render for every step.
    @State private var amountEnds: AmountEnds?
    @State private var scrubbingAmount = false
    /// What `preview` was rendered for.
    @State private var previewRecipe: EditRecipe?
    @State private var previewStockID: String?
    @State private var previewIsStale = false
    @State private var cropBase: UIImage?
    @State private var cropBaseRecipe: EditRecipe?
    /// Which film the strip edits: the base film, or the one laid on top.
    @State private var layer: FilmLayer = .base
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @AppStorage(FilmStockCatalog.storageKey) private var lastSelectedStockID = FilmStockCatalog.defaultStock.id

    init(
        draft: EditDraft,
        onSaved: @escaping () -> Void,
        onDone: ((EditRecipe) -> Void)? = nil,
        onCancel: (() -> Void)? = nil
    ) {
        self.draft = draft
        self.onSaved = onSaved
        self.onDone = onDone
        self.onCancel = onCancel
        _recipe = State(initialValue: draft.recipe)
        _selectedPackID = State(initialValue: draft.recipe.stock.packID)
        _showingOriginal = State(initialValue: DebugLaunch.showsOriginal)
        _selectedTool = State(initialValue:
            StudioTool(rawValue: DebugLaunch.value(for: "-studioTool") ?? "") ?? .film
        )
#if DEBUG
        _adjustingAmount = State(initialValue: ProcessInfo.processInfo.arguments.contains("-amountDemo"))
        // Screenshot scaffolding: open on the film-on-top layer.
        _layer = State(initialValue: draft.recipe.topStockID != nil && ProcessInfo.processInfo.arguments.contains("-demoTopLayer") ? .top : .base)
        _showFinish = State(initialValue: onDone == nil && ProcessInfo.processInfo.arguments.contains("-finishDemo"))
#endif
    }

    var body: some View {
        ZStack {
            EditorBackground()
            VStack(spacing: 0) {
                topBar
                canvas
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .layoutPriority(1)
                editorDock
                    .frame(height: dockHeight)
                    .dynamicTypeSize(...DynamicTypeSize.accessibility1)
            }
            .repairingSafeArea()
        }
        .interactiveDismissDisabled()
        .task {
            sourceData = await app.drafts.sourceData(for: draft)
            await renderPreview(requestedRecipe: recipe)
            if selectedTool == .crop { await renderCropBase() }
            TumbleAnalytics.shared.screen(.studio)
            TumbleAnalytics.shared.capture(.studioOpened(
                source: draft.sourceKind.rawValue,
                initialFilmStockID: recipe.stockID
            ))
        }
        .onChange(of: recipe) { oldValue, value in
            app.drafts.update(value)
            let geometryOnly = oldValue.stockID == value.stockID
                && oldValue.intensity == value.intensity
                && oldValue.topStockID == value.topStockID
                && oldValue.topIntensity == value.topIntensity
                && oldValue.quarterTurns == value.quarterTurns
            if selectedTool == .crop, geometryOnly {
                // The crop canvas draws geometry live; refresh the finished
                // preview once, when the crop tool is left.
                previewIsStale = true
                return
            }
            let filmsChanged = oldValue.stockID != value.stockID || oldValue.topStockID != value.topStockID
            if scrubbingAmount, liveAmountImage != nil, !filmsChanged {
                // The canvas cross-fades the slider's ends; the exact render
                // runs once, when the slider is let go.
                return
            }
            schedulePreviewRender(value, debounce: filmsChanged ? .zero : .milliseconds(45))
            if selectedTool == .crop { Task { await renderCropBase() } }
        }
        .onChange(of: scrubbingAmount) { _, scrubbing in
            if !scrubbing { schedulePreviewRender(recipe, debounce: .zero) }
        }
        .onChange(of: layer) { _, _ in
            if adjustingAmount { Task { await renderAmountEnds() } }
        }
        .onChange(of: selectedTool) { _, tool in
            adjustingAmount = false
            if tool == .crop {
                Task { await renderCropBase() }
            } else if previewIsStale {
                previewIsStale = false
                schedulePreviewRender(recipe, debounce: .zero)
            }
        }
        .onAppear { TumbleAnalytics.shared.pauseReplay() }
        .onDisappear {
            previewRenderTask?.cancel()
            Task { await app.drafts.flush() }
            TumbleAnalytics.shared.resumeReplay()
        }
        .confirmationDialog("Discard this edit?", isPresented: $showDiscard, titleVisibility: .visible) {
            Button("Discard draft", role: .destructive) {
                Task {
                    await app.drafts.discard()
                    dismiss()
                }
            }
            Button("Keep editing", role: .cancel) {}
        } message: {
            Text("The original and your edits have not been saved to Photos.")
        }
        .fullScreenCover(isPresented: $showFinish) {
            FinishView(draft: draft, recipe: $recipe) {
                onSaved()
                dismiss()
            }
            .environment(app)
        }
    }

    // MARK: Top bar

    private var topBar: some View {
        EditorTopBar(title: selectedTool == .crop ? "Crop" : (onDone == nil ? nil : "Adjust")) {
            if onDone != nil {
                IconButton("xmark", accessibilityLabel: "Cancel adjustments") { onCancel?() }
            } else {
                IconButton("xmark", accessibilityLabel: "Cancel editing") { showDiscard = true }
            }
        } trailing: {
            if selectedTool == .film { compareButton }
            if let onDone {
                Button {
                    app.drafts.update(recipe)
                    onDone(recipe)
                } label: {
                    Text("Done")
                }
                .buttonStyle(PrimaryButtonStyle(fill: false, height: EditorChromeMetrics.topBarPrimaryVisualHeight))
                .disabled(preview == nil)
            } else {
                Button { openFinish() } label: {
                    HStack(spacing: 5) {
                        Text("Next")
                        Image(systemName: "arrow.right")
                            .font(.system(size: 13, weight: .bold))
                    }
                }
                .buttonStyle(PrimaryButtonStyle(fill: false, height: EditorChromeMetrics.topBarPrimaryVisualHeight))
                .accessibilityLabel("Next")
                .disabled(preview == nil)
            }
        }
    }

    private var compareButton: some View {
        Button {
            showingOriginal.toggle()
            Haptics.selection()
            if showingOriginal { TumbleAnalytics.shared.capture(.originalComparisonUsed) }
        } label: {
            Image(systemName: "circle.lefthalf.filled")
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(showingOriginal ? Palette.ink : Palette.textPrimary)
                .frame(width: EditorChromeMetrics.iconButtonVisual, height: EditorChromeMetrics.iconButtonVisual)
                .background(showingOriginal ? Palette.cream : Palette.surfaceRaised, in: Circle())
                .overlay(Circle().stroke(Palette.hairline))
                .frame(width: EditorChromeMetrics.minimumHitTarget, height: EditorChromeMetrics.minimumHitTarget)
                .contentShape(Rectangle())
        }
        .buttonStyle(PressableButtonStyle())
        .accessibilityLabel("Compare")
        .accessibilityValue(showingOriginal ? "Showing original" : "Showing film")
        .accessibilityHint("Double tap to switch between Original and Film. Touch and hold the photo to peek.")
    }

    // MARK: Canvas

    @ViewBuilder private var canvas: some View {
        switch selectedTool {
        case .crop:
            CropCanvas(base: cropBase, recipe: $recipe)
                .padding(.horizontal, EditorChromeMetrics.canvasHorizontalPadding)
                .padding(.vertical, EditorChromeMetrics.canvasVerticalPadding)
                .transition(.opacity)
        case .film:
            resultCanvas
                .transition(.opacity)
        }
    }

    private var resultCanvas: some View {
        ZStack {
            if let live = liveAmountImage {
                ZStack {
                    Image(uiImage: live.low).resizable().scaledToFit()
                    Image(uiImage: live.high).resizable().scaledToFit().opacity(live.amount)
                }
                .accessibilityLabel("Photo with \(filmDescription)")
            } else if let image = shownImage {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFit()
                    .id(showsOriginal ? "original" : (previewStockID ?? Self.filmKey(recipe)))
                    .transition(.opacity)
                    .accessibilityLabel(showsOriginal ? "Original photo" : "Photo with \(filmDescription)")
            } else {
                ProgressView().tint(Palette.amber)
            }
        }
        .animation(Motion.fade, value: previewStockID)
        .animation(Motion.fade, value: showsOriginal)
        .padding(.horizontal, EditorChromeMetrics.canvasHorizontalPadding)
        .padding(.vertical, EditorChromeMetrics.canvasVerticalPadding)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .contentShape(Rectangle())
        .onLongPressGesture(minimumDuration: 0.08, maximumDistance: 44, pressing: { pressed in
            if pressed, !pressingOriginal {
                TumbleAnalytics.shared.capture(.originalComparisonUsed)
            }
            pressingOriginal = pressed
        }, perform: {})
        .overlay(alignment: .topLeading) {
            if showsOriginal {
                Text("Original")
                    .trackedLabel()
                    .foregroundStyle(Palette.textPrimary)
                    .padding(.horizontal, 10)
                    .frame(height: 28)
                    .background(.black.opacity(0.6), in: Capsule())
                    .padding(EditorChromeMetrics.overlayInset)
                    .transition(.opacity)
                    .accessibilityHidden(true)
            }
        }
    }

    // MARK: Dock

    private var editorDock: some View {
        VStack(spacing: 0) {
            Group {
                switch selectedTool {
                case .film:
                    if adjustingAmount {
                        amountPanel
                            .transition(.move(edge: .bottom).combined(with: .opacity))
                    } else {
                        filmBrowser
                            .transition(.opacity)
                    }
                case .crop:
                    cropControls
                        .transition(.opacity)
                }
            }
            .frame(maxHeight: .infinity)

            SegmentedPill(
                options: StudioTool.allCases,
                selection: selectedTool,
                title: { $0.title },
                icon: { $0.icon }
            ) { selectedTool = $0 }
            .padding(.horizontal, 16)
            .frame(height: EditorChromeMetrics.toolSwitcherHeight)
        }
        .padding(.bottom, 2)
        .background(Palette.surface.ignoresSafeArea(edges: .bottom))
        .overlay(alignment: .top) { Rectangle().fill(Palette.hairline).frame(height: 1) }
        .animation(Motion.spring(reduceMotion: reduceMotion), value: adjustingAmount)
        .animation(Motion.fade, value: selectedTool)
    }

    private var filmBrowser: some View {
        VStack(alignment: .leading, spacing: 4) {
            layerSwitch
            HStack(spacing: 6) {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 6) {
                        ForEach(FilmStockCatalog.packs) { pack in
                            Chip(title: pack.name, selected: selectedPackID == pack.id) {
                                Haptics.selection()
                                withAnimation(Motion.fade) { selectedPackID = pack.id }
                            }
                        }
                    }
                    .padding(.horizontal, 16)
                }
                .accessibilityElement(children: .contain)
                .accessibilityLabel("Film collection")

                IconButton("slider.horizontal.3", accessibilityLabel: "Adjust film amount") { beginAdjustingAmount() }
                    .padding(.trailing, 8)
                    .disabled(layer == .top && recipe.topStock == nil)
            }
            filmPicker
        }
        .padding(.top, 6)
        .foregroundStyle(Palette.textPrimary)
    }

    private var filmPicker: some View {
        ScrollViewReader { reader in
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(alignment: .top, spacing: 10) {
                    ForEach(
                        FilmStockCatalog.groupedByPack.first(where: { $0.pack.id == selectedPackID })?.stocks ?? []
                    ) { stock in
                        let selected = layerStockID == stock.id
                        FilmThumbnailCard(
                            stock: stock,
                            sourceData: sourceData,
                            draftID: draft.id,
                            capturedAt: draft.capturedAt,
                            quarterTurns: recipe.quarterTurns,
                            selected: selected,
                            amount: layerIntensity,
                            premium: !app.purchases.isUnlocked(stock),
                            under: layer == .top
                                ? FilmUnder(stockID: recipe.stockID, intensity: recipe.intensity, topIntensity: recipe.topIntensity)
                                : nil
                        ) {
                            if selected {
                                beginAdjustingAmount()
                            } else if layer == .top {
                                selectTopFilm(stock)
                            } else {
                                selectFilm(stock)
                            }
                        }
                        .id(stock.id)
                    }
                }
                .padding(.horizontal, 16)
            }
            .onAppear { reader.scrollTo(recipe.stockID, anchor: .center) }
            .onChange(of: selectedPackID) { _, packID in
                // Show the selected film if it is in this collection;
                // otherwise start the strip at the collection's first film.
                if let id = layerStockID, FilmStockCatalog.stock(for: id)?.packID == packID {
                    reader.scrollTo(id, anchor: .center)
                } else if let first = FilmStockCatalog.groupedByPack.first(where: { $0.pack.id == packID })?.stocks.first {
                    reader.scrollTo(first.id, anchor: .leading)
                }
            }
        }
    }

    /// Strength for the film being adjusted. Cancel and Done sit where
    /// iOS puts them; the slider is full width with its value beside the
    /// label, and four common strengths are one tap away.
    private var amountPanel: some View {
        VStack(spacing: 0) {
            HStack(alignment: .center, spacing: 8) {
                Button("Cancel") {
                    layerIntensityBinding.wrappedValue = amountBeforeAdjusting
                    adjustingAmount = false
                }
                .font(Typography.body)
                .foregroundStyle(Palette.textSecondary)
                .frame(minWidth: EditorChromeMetrics.minimumHitTarget, minHeight: EditorChromeMetrics.minimumHitTarget, alignment: .leading)
                .accessibilityLabel("Cancel film amount")

                VStack(spacing: 2) {
                    HStack(spacing: 5) {
                        Text(layer == .top ? "\(layerStock.name) on top" : layerStock.name)
                            .font(Typography.headline)
                            .lineLimit(1)
                        if !app.purchases.isUnlocked(layerStock) {
                            Image(systemName: "lock.fill")
                                .font(.system(size: 11, weight: .bold))
                                .foregroundStyle(Palette.amber)
                                .accessibilityLabel("Postie Complete")
                        }
                    }
                    Text(layerStock.blurb)
                        .font(Typography.caption)
                        .foregroundStyle(Palette.textSecondary)
                        .lineLimit(1)
                }
                .foregroundStyle(Palette.textPrimary)
                .frame(maxWidth: .infinity)

                Button("Done") { adjustingAmount = false }
                    .font(Typography.headline)
                    .foregroundStyle(Palette.amber)
                    .frame(minWidth: EditorChromeMetrics.minimumHitTarget, minHeight: EditorChromeMetrics.minimumHitTarget, alignment: .trailing)
                    .accessibilityLabel("Done adjusting film amount")
            }
            .padding(.horizontal, 16)
            .padding(.top, 8)

            Spacer(minLength: 8)

            VStack(spacing: 6) {
                HStack(alignment: .firstTextBaseline) {
                    Text("Strength")
                        .font(Typography.captionEmphasized)
                        .foregroundStyle(Palette.textSecondary)
                    Spacer()
                    Text("\(Int((layerIntensity * 100).rounded()))")
                        .font(.system(.title2, design: .rounded, weight: .semibold).monospacedDigit())
                        .foregroundStyle(Palette.textPrimary)
                        .contentTransition(.numericText())
                        .accessibilityHidden(true)
                }
                CompactAmountSlider(value: layerIntensityBinding) { editing in
                    scrubbingAmount = editing
                }
            }
            .padding(.horizontal, 20)

            Spacer(minLength: 8)

            HStack(spacing: 8) {
                ForEach([25, 50, 75, 100], id: \.self) { stop in
                    Chip(title: "\(stop)", selected: Int((layerIntensity * 100).rounded()) == stop) {
                        Haptics.selection()
                        layerIntensityBinding.wrappedValue = Double(stop) / 100
                    }
                    .accessibilityLabel("\(stop) percent")
                }
            }
            .padding(.bottom, 10)
        }
        .frame(maxHeight: .infinity)
    }

    private var cropControls: some View {
        VStack(spacing: 6) {
            HStack(spacing: 4) {
                IconButton("rotate.right", accessibilityLabel: "Rotate") { rotateQuarterTurn() }
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 6) {
                        ForEach(CropPreset.allCases) { preset in
                            Chip(title: preset.label, selected: recipe.cropPreset == preset) {
                                selectCropPreset(preset)
                            }
                            .accessibilityLabel(preset.accessibilityName)
                        }
                    }
                    .padding(.horizontal, 4)
                }
                IconButton("arrow.counterclockwise", accessibilityLabel: "Reset crop") { resetGeometry() }
            }
            .padding(.horizontal, 8)

            StraightenRuler(degrees: $recipe.straighten)
                .padding(.horizontal, 16)
        }
        .padding(.top, 6)
        .frame(maxHeight: .infinity, alignment: .top)
    }

    // MARK: Actions

    private func openFinish() {
        app.drafts.update(recipe)
        TumbleAnalytics.shared.capture(.finishOpened(
            filmStockID: recipe.stockID,
            premium: !app.purchases.isUnlocked(recipe.stock)
        ))
        showFinish = true
    }

    private func beginAdjustingAmount() {
        amountBeforeAdjusting = layerIntensity
        Haptics.selection()
        adjustingAmount = true
        Task { await renderAmountEnds() }
    }

    /// Renders the slider's two ends for the current layer, unless they are
    /// already rendered for this film, crop and other layer.
    private func renderAmountEnds() async {
        guard let data = sourceData else { return }
        let key = AmountEnds.key(for: recipe, layer: layer)
        guard amountEnds?.key != key else { return }
        var low = recipe, high = recipe
        if layer == .base {
            low.intensity = 0
            high.intensity = 1
        } else {
            low.topIntensity = 0
            high.topIntensity = 1
        }
        let capturedAt = draft.capturedAt
        guard let lowImage = await previewWorker.renderBase(data: data, recipe: low, capturedAt: capturedAt, maxDimension: 900),
              let highImage = await previewWorker.renderBase(data: data, recipe: high, capturedAt: capturedAt, maxDimension: 900),
              AmountEnds.key(for: recipe, layer: layer) == key
        else { return }
        amountEnds = AmountEnds(key: key, low: lowImage, high: highImage)
    }

    /// The cross-fade is exact for the top film, and for the base film when
    /// nothing is on top; under a top film it is a close stand-in that the
    /// full render replaces as soon as the slider is let go.
    private var liveAmountImage: (low: UIImage, high: UIImage, amount: Double)? {
        guard adjustingAmount, scrubbingAmount || previewRecipe != recipe, !showsOriginal, let amountEnds,
              amountEnds.key == AmountEnds.key(for: recipe, layer: layer) else { return nil }
        return (amountEnds.low, amountEnds.high, layerIntensity)
    }

    private func selectFilm(_ stock: FilmStock) {
        recipe.stockID = stock.id
        selectedPackID = stock.packID
        // From Adjust, the camera keeps the film loaded in it.
        if onDone == nil { lastSelectedStockID = stock.id }
        showingOriginal = false
        Haptics.selection()
        TumbleAnalytics.shared.capture(.filmPreviewed(
            filmStockID: stock.id,
            packID: stock.packID,
            premium: !app.purchases.isUnlocked(stock)
        ))
    }

    private func selectTopFilm(_ stock: FilmStock) {
        if recipe.topStockID == nil { recipe.topIntensity = EditRecipe.defaultTopIntensity }
        recipe.topStockID = stock.id
        selectedPackID = stock.packID
        showingOriginal = false
        Haptics.selection()
        TumbleAnalytics.shared.capture(.filmLayerAdded(
            baseFilmStockID: recipe.stockID,
            topFilmStockID: stock.id,
            premium: !app.purchases.isUnlocked(stock)
        ))
    }

    private func removeTopFilm() {
        Haptics.selection()
        recipe.topStockID = nil
        layer = .base
        selectedPackID = recipe.stock.packID
    }

    // MARK: Layers

    private var layerSwitch: some View {
        HStack(spacing: 8) {
            layerChip(
                label: "Base",
                film: recipe.stock.name,
                selected: layer == .base,
                accessibility: "Base film, \(recipe.stock.name)"
            ) { switchLayer(to: .base) }

            if let top = recipe.topStock {
                layerChip(
                    label: "On top",
                    film: top.name,
                    selected: layer == .top,
                    accessibility: "Film on top, \(top.name)"
                ) { switchLayer(to: .top) }
                Button { removeTopFilm() } label: {
                    Image(systemName: "xmark")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundStyle(Palette.textSecondary)
                        .frame(width: 26, height: 26)
                        .background(Palette.surfaceRaised, in: Circle())
                        .frame(width: 44, height: 44)
                        .contentShape(Rectangle())
                }
                .buttonStyle(PressableButtonStyle())
                .accessibilityLabel("Remove \(top.name) from on top")
            } else {
                Button { switchLayer(to: .top) } label: {
                    Label("Film on top", systemImage: "plus")
                        .font(Typography.captionEmphasized)
                        .foregroundStyle(layer == .top ? Palette.onAmber : Palette.textPrimary)
                        .padding(.horizontal, 12)
                        .frame(height: 32)
                        .background(layer == .top ? Palette.amber : Palette.surfaceRaised, in: Capsule())
                        .overlay(Capsule().stroke(Palette.hairline))
                        .frame(minHeight: 44)
                        .contentShape(Rectangle())
                }
                .buttonStyle(PressableButtonStyle())
                .accessibilityLabel("Add a film on top")
                .accessibilityHint("Then pick a film to lay over the base film")
                .accessibilityAddTraits(layer == .top ? .isSelected : [])
            }
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 16)
    }

    private func layerChip(
        label: String,
        film: String,
        selected: Bool,
        accessibility: String,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            HStack(spacing: 5) {
                Text(label.uppercased())
                    .font(.system(size: 10, weight: .bold))
                    .tracking(0.6)
                    .opacity(0.7)
                Text(film)
                    .font(Typography.captionEmphasized)
                    .lineLimit(1)
            }
            .foregroundStyle(selected ? Palette.onAmber : Palette.textPrimary)
            .padding(.horizontal, 12)
            .frame(height: 32)
            .background(selected ? Palette.amber : Palette.surfaceRaised, in: Capsule())
            .overlay(Capsule().stroke(Palette.hairline))
            .frame(minHeight: 44)
            .contentShape(Rectangle())
        }
        .buttonStyle(PressableButtonStyle())
        .accessibilityLabel(accessibility)
        .accessibilityAddTraits(selected ? .isSelected : [])
    }

    private func switchLayer(to newLayer: FilmLayer) {
        guard newLayer != layer else { return }
        Haptics.selection()
        layer = newLayer
        if let id = layerStockID, let stock = FilmStockCatalog.stock(for: id) {
            selectedPackID = stock.packID
        }
    }

    /// The film the strip is editing, if that layer has one.
    private var layerStockID: String? { layer == .base ? recipe.stockID : recipe.topStockID }
    private var layerStock: FilmStock { layer == .base ? recipe.stock : (recipe.topStock ?? recipe.stock) }
    private var layerIntensity: Double { layer == .base ? recipe.intensity : recipe.topIntensity }
    private var layerIntensityBinding: Binding<Double> {
        layer == .base ? $recipe.intensity : $recipe.topIntensity
    }

    private var filmDescription: String {
        if let top = recipe.topStock { return "\(recipe.stock.name), with \(top.name) on top" }
        return recipe.stock.name
    }

    static func filmKey(_ recipe: EditRecipe) -> String {
        [recipe.stockID, recipe.topStockID].compactMap { $0 }.joined(separator: "+")
    }

    private var cropBaseAspect: Double {
        guard let cropBase, cropBase.size.height > 0 else { return 1 }
        return cropBase.size.width / cropBase.size.height
    }

    private func selectCropPreset(_ preset: CropPreset) {
        guard preset != recipe.cropPreset else { return }
        Haptics.selection()
        let current = CropGeometry.effectiveCrop(for: recipe, imageAspect: cropBaseAspect)
        withAnimation(Motion.spring(reduceMotion: reduceMotion)) {
            recipe.cropPreset = preset
            // Free keeps whatever is framed now; a locked shape starts as the
            // largest centered crop of that shape.
            recipe.crop = preset == .freeform ? current : .full
        }
    }

    private func rotateQuarterTurn() {
        Haptics.selection()
        recipe.quarterTurns = (recipe.quarterTurns + 1) % 4
        // The image changes shape, so any drawn crop no longer applies.
        recipe.crop = .full
    }

    private func resetGeometry() {
        Haptics.soft()
        withAnimation(Motion.spring(reduceMotion: reduceMotion)) {
            recipe.cropPreset = .original
            recipe.crop = .full
            recipe.quarterTurns = 0
            recipe.straighten = 0
        }
    }

    // MARK: Derived

    private var showsOriginal: Bool { showingOriginal || pressingOriginal }

    private var shownImage: UIImage? { showsOriginal ? originalPreview : preview }

    private var dockHeight: CGFloat {
        if dynamicTypeSize.isAccessibilitySize { return EditorChromeMetrics.studioDockAccessibilityHeight }
        if dynamicTypeSize >= .xLarge { return EditorChromeMetrics.studioDockLargeTextHeight }
        return EditorChromeMetrics.studioDockHeight
    }

    private func schedulePreviewRender(_ requestedRecipe: EditRecipe, debounce: Duration) {
        previewRenderTask?.cancel()
        previewRenderTask = Task { @MainActor in
            if debounce != .zero {
                try? await Task.sleep(for: debounce)
            }
            guard !Task.isCancelled else { return }
            await renderPreview(requestedRecipe: requestedRecipe)
        }
    }

    private func renderPreview(requestedRecipe: EditRecipe) async {
        guard let data = sourceData else {
            preview = nil
            originalPreview = nil
            return
        }
        let capturedAt = draft.capturedAt
        var sourceRecipe = requestedRecipe
        sourceRecipe.stockID = FilmStockCatalog.defaultStock.id
        sourceRecipe.intensity = 0
        sourceRecipe.topStockID = nil
        sourceRecipe.frameID = PostcardFrameStyle.none.rawValue
        sourceRecipe.note = ""
        let needsOriginal = originalPreviewRecipe != sourceRecipe
        guard let rendered = await previewWorker.render(
            data: data,
            recipe: requestedRecipe,
            sourceRecipe: sourceRecipe,
            capturedAt: capturedAt,
            needsOriginal: needsOriginal
        ) else { return }
        guard !Task.isCancelled, requestedRecipe == recipe else { return }
        preview = rendered.preview
        previewRecipe = requestedRecipe
        previewStockID = Self.filmKey(requestedRecipe)
        if let original = rendered.original {
            originalPreview = original
            originalPreviewRecipe = sourceRecipe
        }
    }


    /// The film-rendered photo after quarter turns, before straightening and
    /// cropping: what the crop canvas draws its geometry over.
    private func renderCropBase() async {
        guard let data = sourceData else { return }
        var baseRecipe = recipe
        baseRecipe.straighten = 0
        baseRecipe.cropPreset = .original
        baseRecipe.crop = .full
        baseRecipe.frameID = PostcardFrameStyle.none.rawValue
        baseRecipe.note = ""
        guard baseRecipe != cropBaseRecipe else { return }
        let capturedAt = draft.capturedAt
        guard let image = await previewWorker.renderBase(data: data, recipe: baseRecipe, capturedAt: capturedAt) else { return }
        cropBase = image
        cropBaseRecipe = baseRecipe
    }
}

private struct CompactAmountSlider: View {
    @Binding var value: Double
    /// Called with true when a drag starts and false when it ends.
    var onEditingChanged: (Bool) -> Void = { _ in }

    @State private var dragging = false
    private let knobDiameter: CGFloat = 26

    var body: some View {
        GeometryReader { proxy in
            let travel = max(1, proxy.size.width - knobDiameter)
            let knobCenter = (knobDiameter / 2) + (travel * value)

            ZStack(alignment: .leading) {
                Capsule()
                    .fill(Palette.cream.opacity(0.16))
                    .frame(height: 6)
                // Quarter marks, so 25/50/75 can be found by eye.
                ForEach([0.25, 0.5, 0.75], id: \.self) { mark in
                    Capsule()
                        .fill(Palette.cream.opacity(0.35))
                        .frame(width: 2, height: 12)
                        .offset(x: knobDiameter / 2 + travel * mark - 1)
                }
                Capsule()
                    .fill(Palette.amber)
                    .frame(width: knobCenter, height: 6)
                Circle()
                    .fill(Palette.cream)
                    .frame(width: knobDiameter, height: knobDiameter)
                    .scaleEffect(dragging ? 1.12 : 1)
                    .shadow(color: .black.opacity(0.3), radius: 3, y: 1)
                    .offset(x: knobCenter - (knobDiameter / 2))
                    .animation(.easeOut(duration: 0.12), value: dragging)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .contentShape(Rectangle())
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { gesture in
                        if !dragging {
                            dragging = true
                            onEditingChanged(true)
                        }
                        let next = min(1, max(0, (gesture.location.x - knobDiameter / 2) / travel))
                        if (value < 1 && next >= 1) || (value > 0 && next <= 0) { Haptics.soft() }
                        value = next
                    }
                    .onEnded { _ in
                        dragging = false
                        onEditingChanged(false)
                    }
            )
        }
        .frame(height: EditorChromeMetrics.minimumHitTarget)
        .accessibilityElement()
        .accessibilityLabel("Film amount")
        .accessibilityValue("\(Int((value * 100).rounded())) percent")
        .accessibilityAdjustableAction { direction in
            switch direction {
            case .increment: value = min(1, value + 0.05)
            case .decrement: value = max(0, value - 0.05)
            @unknown default: break
            }
        }
    }
}

private struct FilmThumbnailCard: View {
    let stock: FilmStock
    let sourceData: Data?
    let draftID: UUID
    let capturedAt: Date
    let quarterTurns: Int
    let selected: Bool
    let amount: Double
    let premium: Bool
    /// In the "on top" strip, the base film each thumbnail is laid over.
    var under: FilmUnder? = nil
    let action: () -> Void

    @State private var image: UIImage?

    var body: some View {
        Button(action: action) {
            VStack(spacing: 6) {
                Color.clear
                    .frame(
                        width: EditorChromeMetrics.filmThumbnailWidth,
                        height: EditorChromeMetrics.filmThumbnailHeight
                    )
                    .overlay {
                        if let image {
                            Image(uiImage: image).resizable().scaledToFill()
                        } else {
                            Palette.surfaceRaised.overlay(ProgressView().tint(Palette.amber))
                        }
                    }
                    .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                    .contentShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                .overlay(alignment: .bottomTrailing) {
                    if premium {
                        Image(systemName: "lock.fill")
                            .font(.system(size: 9, weight: .bold))
                            .foregroundStyle(Palette.textPrimary)
                            .frame(width: 20, height: 20)
                            .background(.black.opacity(0.6), in: Circle())
                            .padding(5)
                    }
                }
                .overlay(alignment: .bottomLeading) {
                    if selected {
                        HStack(spacing: 3) {
                            Image(systemName: "slider.horizontal.3")
                                .font(.system(size: 9, weight: .bold))
                            Text("\(Int((amount * 100).rounded()))")
                                .font(.system(size: 11, weight: .bold).monospacedDigit())
                        }
                        .foregroundStyle(Palette.onAmber)
                        .padding(.horizontal, 6)
                        .frame(height: 20)
                        .background(Palette.amber, in: Capsule())
                        .padding(5)
                    }
                }
                .overlay {
                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                        .stroke(selected ? Palette.amber : Palette.hairline, lineWidth: selected ? 2 : 1)
                }

                Text(stock.name)
                    .font(selected ? Typography.captionEmphasized : Typography.caption)
                    .foregroundStyle(selected ? Palette.amber : Palette.textSecondary)
                    .multilineTextAlignment(.center)
                    .lineLimit(2)
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(width: EditorChromeMetrics.filmThumbnailWidth + 8, alignment: .top)
            }
            .frame(width: EditorChromeMetrics.filmThumbnailWidth + 8)
            .frame(minHeight: EditorChromeMetrics.minimumHitTarget)
            .contentShape(Rectangle())
        }
        .buttonStyle(PressableButtonStyle())
        .task(id: "\(draftID.uuidString)|\(stock.id)|\(quarterTurns)|\(under?.key ?? "")|\(sourceData == nil ? 0 : 1)") {
            guard let sourceData else { return }
            let key = "\(draftID.uuidString)|\(stock.id)|\(quarterTurns)|\(under?.key ?? "")"
            if let data = await FilmThumbnailRepository.shared.thumbnail(
                key: key,
                sourceData: sourceData,
                stock: stock,
                quarterTurns: quarterTurns,
                capturedAt: capturedAt,
                under: under
            ) {
                image = UIImage(data: data)
            }
        }
        .accessibilityLabel("\(stock.name). \(stock.blurb)\(premium ? ". Postie Complete" : "")")
        .accessibilityHint(selected ? "Double tap to adjust the amount" : "")
        .accessibilityAddTraits(selected ? .isSelected : [])
    }
}

private actor FilmThumbnailRepository {
    static let shared = FilmThumbnailRepository()
    private var values: [String: Data] = [:]
    private var order: [String] = []
    private let limit = 32

    func thumbnail(
        key: String,
        sourceData: Data,
        stock: FilmStock,
        quarterTurns: Int,
        capturedAt: Date,
        under: FilmUnder?
    ) -> Data? {
        if let cached = values[key] { return cached }
        guard !Task.isCancelled else { return nil }
        let recipe = under.map {
            EditRecipe(
                stockID: $0.stockID,
                intensity: $0.intensity,
                quarterTurns: quarterTurns,
                topStockID: stock.id,
                topIntensity: $0.topIntensity
            )
        } ?? EditRecipe(stockID: stock.id, quarterTurns: quarterTurns)
        guard let image = TumblePhotoFilter.renderEditedPreview(
            from: sourceData,
            recipe: recipe,
            capturedAt: capturedAt,
            maxDimension: 320
        ), !Task.isCancelled,
              let data = image.jpegData(compressionQuality: 0.76) else { return nil }
        values[key] = data
        order.append(key)
        while order.count > limit {
            values.removeValue(forKey: order.removeFirst())
        }
        return data
    }
}

private enum FilmLayer {
    case base
    case top
}

/// The base film a thumbnail in the "on top" strip is laid over.
private struct FilmUnder: Sendable {
    let stockID: String
    let intensity: Double
    let topIntensity: Double

    var key: String {
        "\(stockID)@\(Int((intensity * 100).rounded()))+\(Int((topIntensity * 100).rounded()))"
    }
}

/// The strength slider's two ends, and what they were rendered for.
private struct AmountEnds {
    let key: EditRecipe
    let low: UIImage
    let high: UIImage

    /// The recipe with the adjusted layer's strength zeroed: everything else
    /// that changes the picture is part of the key.
    static func key(for recipe: EditRecipe, layer: FilmLayer) -> EditRecipe {
        var key = recipe
        if layer == .base { key.intensity = 0 } else { key.topIntensity = 0 }
        key.frameID = PostcardFrameStyle.none.rawValue
        key.note = ""
        key.back = PostcardBack()
        return key
    }
}

private struct StudioPreviewResult: @unchecked Sendable {
    let preview: UIImage?
    let original: UIImage?
}

/// Serializes Core Image work so rapid filter taps cannot leave several
/// detached GPU renders fighting each other. Cancelled queued requests exit
/// before decoding or rendering; the newest request runs next.
private actor StudioPreviewWorker {
    func renderBase(data: Data, recipe: EditRecipe, capturedAt: Date, maxDimension: CGFloat = 1200) -> UIImage? {
        guard !Task.isCancelled else { return nil }
        return TumblePhotoFilter.renderEditedPreview(
            from: data,
            recipe: recipe,
            capturedAt: capturedAt,
            maxDimension: maxDimension
        )
    }

    func render(
        data: Data,
        recipe: EditRecipe,
        sourceRecipe: EditRecipe,
        capturedAt: Date,
        needsOriginal: Bool
    ) -> StudioPreviewResult? {
        guard !Task.isCancelled else { return nil }
        let preview = TumblePhotoFilter.renderEditedPreview(
            from: data,
            recipe: recipe,
            capturedAt: capturedAt
        )
        guard !Task.isCancelled else { return nil }
        let original = needsOriginal
            ? TumblePhotoFilter.renderEditedPreview(
                from: data,
                recipe: sourceRecipe,
                capturedAt: capturedAt
            )
            : nil
        guard !Task.isCancelled else { return nil }
        return StudioPreviewResult(preview: preview, original: original)
    }
}

private enum StudioTool: String, CaseIterable, Identifiable {
    case film
    case crop

    var id: String { rawValue }

    var title: String {
        switch self {
        case .film: return "Film"
        case .crop: return "Crop"
        }
    }

    var icon: String {
        switch self {
        case .film: return "camera.filters"
        case .crop: return "crop.rotate"
        }
    }
}
