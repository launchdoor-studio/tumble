import PencilKit
import SwiftUI
import TumbleKit

/// Full-screen drawing on the back of the postcard. The card is shown at
/// `canvasWidth`, and the drawing is stored in that coordinate space so it can
/// be scaled to any export size.
struct PostcardDrawingSheet: View {
    let back: PostcardBack
    let capturedAt: Date
    let aspect: CGFloat
    let onDone: (_ drawing: Data?, _ canvasWidth: Double) -> Void
    let onCancel: () -> Void

    @State private var drawing = PKDrawing()
    @State private var inkIndex = 0
    @State private var canvasWidth: CGFloat = 0
    @State private var undoTick = 0

    private let inks: [(name: String, color: UIColor)] = [
        ("Ink", UIColor(red: 0.12, green: 0.16, blue: 0.20, alpha: 1)),
        ("Red", UIColor(red: 0.78, green: 0.24, blue: 0.18, alpha: 1)),
        ("Blue", UIColor(red: 0.15, green: 0.29, blue: 0.54, alpha: 1)),
    ]

    var body: some View {
        ZStack {
            EditorBackground()
            VStack(spacing: 0) {
                EditorTopBar(title: "Draw on the back") {
                    Button("Cancel") { onCancel() }
                        .font(Typography.headline)
                        .foregroundStyle(Palette.textSecondary)
                        .frame(minHeight: EditorChromeMetrics.minimumHitTarget)
                } trailing: {
                    Button("Done") {
                        let data = drawing.strokes.isEmpty ? nil : drawing.dataRepresentation()
                        onDone(data, Double(canvasWidth))
                    }
                    .font(Typography.headline)
                    .foregroundStyle(Palette.amber)
                    .frame(minHeight: EditorChromeMetrics.minimumHitTarget)
                }

                GeometryReader { proxy in
                    let width = min(proxy.size.width - 32, (proxy.size.height - 32) / aspect)
                    ZStack {
                        PostcardBackView(
                            back: backWithoutDrawing,
                            capturedAt: capturedAt,
                            width: width,
                            aspect: aspect
                        )
                        PostcardCanvas(drawing: $drawing, ink: inks[inkIndex].color, undoTick: undoTick)
                            .frame(width: width, height: width * aspect)
                    }
                    .frame(width: width, height: width * aspect)
                    .shadow(color: .black.opacity(0.4), radius: 18, y: 10)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .onAppear { prepare(width: width) }
                }

                toolbar
            }
            .repairingSafeArea()
        }
    }

    private var backWithoutDrawing: PostcardBack {
        var copy = back
        copy.drawing = nil
        return copy
    }

    private var toolbar: some View {
        HStack(spacing: 14) {
            ForEach(inks.indices, id: \.self) { index in
                Button {
                    Haptics.selection()
                    inkIndex = index
                } label: {
                    Circle()
                        .fill(Color(inks[index].color))
                        .frame(width: 30, height: 30)
                        .overlay(Circle().stroke(Palette.cream, lineWidth: inkIndex == index ? 3 : 0).padding(-4))
                        .frame(width: EditorChromeMetrics.minimumHitTarget, height: EditorChromeMetrics.minimumHitTarget)
                }
                .accessibilityLabel("\(inks[index].name) pen")
                .accessibilityAddTraits(inkIndex == index ? .isSelected : [])
            }
            Spacer()
            IconButton("arrow.uturn.backward", accessibilityLabel: "Undo") {
                undoTick += 1
            }
            IconButton("trash", accessibilityLabel: "Clear drawing") {
                drawing = PKDrawing()
            }
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 12)
        .background(Palette.surface.ignoresSafeArea(edges: .bottom))
    }

    /// Opens with the saved drawing, rescaled if it was made at another width.
    private func prepare(width: CGFloat) {
        guard canvasWidth == 0 else { return }
        canvasWidth = width
        guard back.hasDrawing, let data = back.drawing, var saved = try? PKDrawing(data: data) else { return }
        let factor = width / CGFloat(back.drawingCanvasWidth)
        if abs(factor - 1) > 0.001 {
            saved = saved.transformed(using: CGAffineTransform(scaleX: factor, y: factor))
        }
        drawing = saved
    }
}

/// A transparent PencilKit canvas that draws with a finger or Pencil, in
/// light appearance so dark ink stays dark.
private struct PostcardCanvas: UIViewRepresentable {
    @Binding var drawing: PKDrawing
    let ink: UIColor
    let undoTick: Int

    func makeUIView(context: Context) -> PKCanvasView {
        let canvas = PKCanvasView()
        canvas.backgroundColor = .clear
        canvas.isOpaque = false
        canvas.drawingPolicy = .anyInput
        canvas.overrideUserInterfaceStyle = .light
        canvas.isScrollEnabled = false
        canvas.drawing = drawing
        canvas.tool = PKInkingTool(.pen, color: ink, width: 4)
        canvas.delegate = context.coordinator
        canvas.accessibilityLabel = "Drawing area"
        return canvas
    }

    func updateUIView(_ canvas: PKCanvasView, context: Context) {
        canvas.tool = PKInkingTool(.pen, color: ink, width: 4)
        if canvas.drawing != drawing { canvas.drawing = drawing }
        if context.coordinator.lastUndoTick != undoTick {
            context.coordinator.lastUndoTick = undoTick
            canvas.undoManager?.undo()
            // Some strokes are not registered with the undo manager when the
            // canvas is hosted in SwiftUI; fall back to removing the last one.
            if canvas.drawing == drawing, !drawing.strokes.isEmpty {
                var strokes = drawing.strokes
                strokes.removeLast()
                canvas.drawing = PKDrawing(strokes: strokes)
            }
            drawing = canvas.drawing
        }
    }

    func makeCoordinator() -> Coordinator { Coordinator(drawing: $drawing, undoTick: undoTick) }

    final class Coordinator: NSObject, PKCanvasViewDelegate {
        var drawing: Binding<PKDrawing>
        var lastUndoTick: Int

        init(drawing: Binding<PKDrawing>, undoTick: Int) {
            self.drawing = drawing
            self.lastUndoTick = undoTick
        }

        func canvasViewDrawingDidChange(_ canvasView: PKCanvasView) {
            drawing.wrappedValue = canvasView.drawing
        }
    }
}
