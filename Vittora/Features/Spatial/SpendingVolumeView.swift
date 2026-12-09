#if os(visionOS)
import RealityKit
import SwiftUI
import VittoraCore

/// Category spending as 3D bars in a volume (M3.1.2). Opened from Category Breakdown
/// with that screen's date range; drag to turn the chart.
struct SpendingVolumeView: View {
    static let sceneID = "spending-volume"

    let interval: DateInterval

    @Environment(AppState.self) private var appState
    @Environment(\.dependencies) private var dependencies
    @Environment(\.currencyCode) private var currencyCode
    @State private var breakdowns: [CategoryBreakdown]?
    @State private var turn: Float = 0
    @State private var turnAtDragStart: Float = 0

    var body: some View {
        LockAwareSceneContent {
            if let breakdowns {
                if breakdowns.isEmpty {
                    ContentUnavailableView(
                        String(localized: "No Spending"),
                        systemImage: "chart.bar.xaxis",
                        description: Text(String(localized: "Nothing was spent in this period."))
                    )
                } else {
                    chart(breakdowns)
                        // Rebuilt from scratch when a category or its amount changes (bar
                        // heights are set once, in make): at most eight bars, so diffing
                        // entities would buy nothing.
                        .id(breakdowns.map { "\($0.id)|\($0.amount)" })
                }
            } else {
                ProgressView()
            }
        }
        .task(id: appState.transactionsRefreshVersion) { await load() }
    }

    private func load() async {
        let useCase = CategoryBreakdownUseCase(
            transactionRepository: dependencies.reportingTransactionRepository,
            categoryRepository: dependencies.categoryRepository
        )
        breakdowns = (try? await useCase.execute(dateRange: interval.start...interval.end, type: .expense)) ?? []
    }

    private func chart(_ breakdowns: [CategoryBreakdown]) -> some View {
        let bars = SpatialLayout.bars(breakdowns.map { (id: $0.id, amount: $0.amount) })
        let byID = Dictionary(breakdowns.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
        // The 2D chart's colours, by the same rank, so a category keeps its colour in 3D.
        let colours = Dictionary(
            breakdowns.enumerated().map { ($1.id, VColors.categoryColors[$0 % VColors.categoryColors.count]) },
            uniquingKeysWith: { first, _ in first }
        )
        let baseY: Float = -0.17

        return RealityView { content, attachments in
            let turntable = Entity()
            turntable.name = "turntable"

            let width = Float(bars.count) * SpatialLayout.barSpacing + 0.06
            let base = ModelEntity(
                mesh: .generateBox(width: width, height: 0.01, depth: 0.14, cornerRadius: 0.005),
                materials: [SimpleMaterial(color: .init(white: 0.85, alpha: 0.35), isMetallic: false)]
            )
            base.position = [0, baseY - 0.005, 0]
            turntable.addChild(base)

            for bar in bars {
                let colour = UIColor(colours[bar.id] ?? VColors.primary)
                let box = ModelEntity(
                    mesh: .generateBox(width: 0.065, height: bar.height, depth: 0.065, cornerRadius: 0.004),
                    materials: [SimpleMaterial(color: colour, roughness: 0.35, isMetallic: false)]
                )
                box.position = [bar.x, baseY + bar.height / 2, 0]
                turntable.addChild(box)

                if let label = attachments.entity(for: bar.id) {
                    label.position = [bar.x, baseY + bar.height + 0.035, 0]
                    // Keep the label facing the viewer as the turntable spins;
                    // without this it reads mirrored past a quarter turn.
                    label.components.set(BillboardComponent())
                    turntable.addChild(label)
                }
            }

            // Drag anywhere on the chart to turn it.
            turntable.components.set(InputTargetComponent())
            turntable.generateCollisionShapes(recursive: true)
            content.add(turntable)

            if let title = attachments.entity(for: "title") {
                title.position = [0, 0.2, 0]
                content.add(title)
            }
        } update: { content, _ in
            content.entities.first { $0.name == "turntable" }?
                .transform.rotation = simd_quatf(angle: turn, axis: [0, 1, 0])
        } attachments: {
            Attachment(id: "title") {
                VStack(spacing: 2) {
                    Text(String(localized: "Spending by Category"))
                        .font(.extraLargeTitle2)
                    Text(interval.start..<interval.end, format: .interval.day().month(.abbreviated).year())
                        .font(.title3)
                        .foregroundStyle(.secondary)
                }
                .padding(.horizontal, 28)
                .padding(.vertical, 14)
                .glassBackgroundEffect()
            }
            ForEach(bars) { bar in
                Attachment(id: bar.id) {
                    if let item = byID[bar.id] {
                        VStack(spacing: 0) {
                            Text(item.category.displayName)
                                .font(.headline)
                                .lineLimit(1)
                            Text(item.amount.formatted(currencyCode: currencyCode))
                                .font(.subheadline)
                                .monospacedDigit()
                        }
                        .padding(.horizontal, 12)
                        .padding(.vertical, 6)
                        .glassBackgroundEffect()
                        .accessibilityElement(children: .combine)
                    }
                }
            }
        }
        .gesture(
            DragGesture()
                .targetedToAnyEntity()
                .onChanged { value in
                    turn = turnAtDragStart + Float(value.translation.width) * 0.01
                }
                .onEnded { _ in turnAtDragStart = turn }
        )
        .accessibilityElement(children: .contain)
        .accessibilityLabel(String(localized: "3D chart of spending by category"))
    }
}

/// Opens the 3D chart for `interval`.
struct OpenSpendingVolumeButton: View {
    let interval: DateInterval
    @Environment(\.openWindow) private var openWindow

    var body: some View {
        Button {
            openWindow(id: SpendingVolumeView.sceneID, value: interval)
        } label: {
            Label(String(localized: "View in 3D"), systemImage: "cube")
        }
        .accessibilityIdentifier("category-view-3d")
    }
}
#endif
