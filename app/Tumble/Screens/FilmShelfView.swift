import SwiftUI
import TumbleAnalytics
import TumbleKit
import UIKit

/// "Load a film": every film as a box on a shelf, grouped by pack. Each box
/// shows the sample photo through that film. Films that need Complete carry
/// a padlock and open the Complete paywall.
struct FilmShelfView: View {
    @Environment(AppModel.self) private var app
    @Environment(\.dismiss) private var dismiss

    let loadedStockID: String
    /// The photo each box shows through its film.
    let sample: UIImage?
    /// During onboarding the shelf holds only films the user can load now,
    /// so it never opens the paywall; one line says how many more there are.
    var unlockedOnly = false
    let onLoad: (FilmStock) -> Void

    @State private var lockedPick: FilmStock?

    private let columns = Array(repeating: GridItem(.flexible(), spacing: 12), count: 3)

    var body: some View {
        VStack(spacing: 0) {
            header
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 0) {
                    ForEach(visiblePacks) { pack in
                        packSection(pack)
                    }
                    if unlockedOnly, lockedCount > 0 { moreFilmsNote }
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 30)
            }
            .scrollIndicators(.hidden)
        }
        .background(CameraBody.shelfPaper.ignoresSafeArea())
        .foregroundStyle(CameraBody.ink)
        .task { TumbleAnalytics.shared.screen(.filmShelf) }
        .sheet(item: $lockedPick) { stock in
            CompletePaywallView(
                source: "film_shelf",
                onUnlocked: {
                    lockedPick = nil
                    onLoad(stock)
                },
                onClose: { lockedPick = nil }
            )
            .environment(app)
            .preferredColorScheme(.dark)
        }
    }

    private func shownStocks(in pack: FilmPack) -> [FilmStock] {
        let stocks = FilmStockCatalog.stocks(in: pack.id)
        return unlockedOnly ? stocks.filter { app.purchases.isUnlocked($0) } : stocks
    }

    private var visiblePacks: [FilmPack] {
        FilmStockCatalog.packs.filter { !shownStocks(in: $0).isEmpty }
    }

    private var lockedCount: Int {
        FilmStockCatalog.packs.flatMap { FilmStockCatalog.stocks(in: $0.id) }.filter { !app.purchases.isUnlocked($0) }.count
    }

    private var moreFilmsNote: some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: "shippingbox")
                .font(.system(size: 18, weight: .semibold))
                .foregroundStyle(CameraBody.completeTag)
                .frame(width: 24)
            VStack(alignment: .leading, spacing: 3) {
                Text("\(lockedCount) more films with Tumble Complete")
                    .font(Typography.sans(15, weight: .bold))
                Text("They're on this shelf once your first postcard is done.")
                    .font(Typography.sans(13))
                    .foregroundStyle(CameraBody.inkSoft)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 0)
        }
        .padding(16)
        .background(Color(hex: 0xEFE5D2), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        .padding(.top, 24)
        .accessibilityElement(children: .combine)
    }

    private var header: some View {
        HStack(alignment: .top) {
            VStack(alignment: .leading, spacing: 6) {
                Text("Load a film")
                    .font(Typography.display(32, weight: .regular))
                    .accessibilityAddTraits(.isHeader)
                Text("Tap a box to load it into the camera.")
                    .font(Typography.sans(13))
                    .foregroundStyle(CameraBody.inkSoft)
            }
            Spacer()
            Button { dismiss() } label: {
                Image(systemName: "xmark")
                    .font(.system(size: 15, weight: .bold))
                    .frame(width: 44, height: 44)
                    .background(Color(hex: 0xE4D8C0), in: Circle())
            }
            .buttonStyle(PressableButtonStyle())
            .accessibilityLabel("Close")
        }
        .padding(.horizontal, 20)
        .padding(.top, 22)
        .padding(.bottom, 6)
    }

    private func packSection(_ pack: FilmPack) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .firstTextBaseline) {
                Text(pack.name)
                    .font(Typography.sans(15, weight: .bold))
                    .accessibilityAddTraits(.isHeader)
                Spacer()
                Text(pack.isFree ? "FREE" : "COMPLETE")
                    .font(CameraBody.mono(11))
                    .tracking(0.5)
                    .foregroundStyle(pack.isFree ? CameraBody.freeTag : CameraBody.completeTag)
            }
            LazyVGrid(columns: columns, spacing: 12) {
                ForEach(shownStocks(in: pack)) { stock in
                    let locked = !app.purchases.isUnlocked(stock)
                    Button {
                        Haptics.selection()
                        if locked {
                            TumbleAnalytics.shared.capture(.paywallViewed(type: "complete", source: "film_shelf", packID: stock.packID, remainingShots: nil))
                            lockedPick = stock
                        } else {
                            onLoad(stock)
                        }
                    } label: {
                        FilmBoxView(
                            stock: stock,
                            sample: sample,
                            locked: locked,
                            loaded: stock.id == loadedStockID
                        )
                    }
                    .buttonStyle(PressableButtonStyle())
                    .accessibilityLabel(stock.name)
                    .accessibilityValue([
                        stock.id == loadedStockID ? "Loaded" : nil,
                        locked ? "Needs Tumble Complete" : nil,
                    ].compactMap { $0 }.joined(separator: ", "))
                    .accessibilityAddTraits(stock.id == loadedStockID ? .isSelected : [])
                }
            }
        }
        .padding(.top, 14)
    }
}

/// One film box: the sample through the film, the film's colour band, and
/// its name. A padlock marks Complete films; the loaded box is ringed.
private struct FilmBoxView: View {
    let stock: FilmStock
    let sample: UIImage?
    let locked: Bool
    let loaded: Bool
    @State private var image: UIImage?

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Color.clear
                .frame(height: 64)
                .overlay {
                    if let image {
                        Image(uiImage: image).resizable().scaledToFill()
                    } else {
                        FilmBoxColor.color(for: stock.id).opacity(0.35)
                    }
                }
                .clipped()
            FilmBoxColor.color(for: stock.id).frame(height: 5)
            Text(stock.name)
                .font(Typography.sans(12, weight: .bold))
                .lineLimit(2, reservesSpace: true)
                .multilineTextAlignment(.leading)
                .padding(.horizontal, 8)
                .padding(.vertical, 8)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(CameraBody.paper)
        .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .stroke(CameraBody.ink, lineWidth: loaded ? 3 : 0)
        }
        .shadow(color: CameraBody.shadow.opacity(loaded ? 0 : 0.15), radius: 4, y: 3)
        .overlay(alignment: .topTrailing) {
            if locked {
                Image(systemName: "lock.fill")
                    .font(.system(size: 10, weight: .bold))
                    .foregroundStyle(Palette.cream)
                    .frame(width: 24, height: 24)
                    .background(Color.black.opacity(0.7), in: Circle())
                    .padding(6)
            }
        }
        .overlay(alignment: .topLeading) {
            if loaded {
                Text("LOADED")
                    .font(CameraBody.mono(9))
                    .tracking(0.5)
                    .foregroundStyle(Palette.cream)
                    .padding(.horizontal, 7)
                    .padding(.vertical, 3)
                    .background(CameraBody.ink, in: Capsule())
                    .padding(6)
            }
        }
        .task(id: stock.id) {
            guard image == nil, let sample else { return }
            image = await FilmShelfSamples.shared.image(for: stock, sample: sample)
        }
    }
}

/// Small renders of the sample through each film, kept while the app runs so
/// reopening the shelf is instant.
@MainActor
final class FilmShelfSamples {
    static let shared = FilmShelfSamples()
    private var cache: [String: UIImage] = [:]
    private weak var cachedSample: UIImage?

    func image(for stock: FilmStock, sample: UIImage) async -> UIImage? {
        if cachedSample !== sample {
            cache.removeAll()
            cachedSample = sample
        }
        if let cached = cache[stock.id] { return cached }
        let rendered = await Task.detached(priority: .userInitiated) {
            TumblePhotoFilter.renderLivePreview(from: sample, stock: stock, maxDimension: 240)
        }.value
        if let rendered, cachedSample === sample { cache[stock.id] = rendered }
        return rendered
    }

    func clear() {
        cache.removeAll()
        cachedSample = nil
    }
}
