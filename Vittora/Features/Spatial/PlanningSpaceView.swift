#if os(visionOS)
import RealityKit
import SwiftUI
import VittoraCore

/// Immersive planning mode (M3.1.4): every active savings goal stands around you as a
/// glass column filled to its progress, with what is left and what it needs per month.
struct PlanningSpaceView: View {
    static let sceneID = "planning-space"
    /// The ornament fits eight tabs; eight columns is also as many as an arc holds legibly.
    private static let maxGoals = 8
    private static let columnHeight: Float = 0.6
    private static let columnRadius: Float = 0.11

    @Environment(AppState.self) private var appState
    @Environment(SettingsViewModel.self) private var settingsVM
    @Environment(\.dependencies) private var dependencies
    @Environment(\.currencyCode) private var currencyCode
    @Environment(\.dismissImmersiveSpace) private var dismissImmersiveSpace
    @State private var goals: [SavingsGoalEntity]?

    private var hidesFigures: Bool {
        appState.hidesFigures(appLockEnabled: settingsVM.isAppLockEnabled) || appState.isPrivacyShieldVisible
    }

    var body: some View {
        // ZStack, not Group: Group hands its modifiers to its children, and before the
        // goals load it has none, so the load task would never start.
        ZStack {
            if let goals, !hidesFigures {
                space(goals)
                    .id(goals.map(\.id))
            }
        }
        .task(id: appState.refreshVersion(for: .savings)) { await load() }
        // Kept in step however the space closes: the button, the lock, or the Digital Crown.
        .onAppear { appState.isPlanningSpaceOpen = true }
        .onDisappear { appState.isPlanningSpaceOpen = false }
        // A space surrounds the user, so a lock notice cannot stand in for it the way it
        // does in a window: the space closes and the figures go with it.
        .onChange(of: hidesFigures, initial: true) { _, hides in
            if hides { Task { await dismissImmersiveSpace() } }
        }
    }

    private func load() async {
        let all = (try? await FetchSavingsGoalsUseCase(savingsGoalRepository: dependencies.savingsGoalRepository).execute()) ?? []
        goals = Array(
            all.filter { $0.status == .active }
                .sorted { ($0.targetDate ?? .distantFuture) < ($1.targetDate ?? .distantFuture) }
                .prefix(Self.maxGoals)
        )
    }

    private func space(_ goals: [SavingsGoalEntity]) -> some View {
        let positions = SpatialLayout.arc(count: goals.count)

        return RealityView { content, attachments in
            for (goal, position) in zip(goals, positions) {
                content.add(column(for: goal, at: position))
                if let label = attachments.entity(for: goal.id) {
                    label.position = position + [0, Self.columnHeight + 0.18, 0]
                    content.add(label)
                }
            }
            if let summary = attachments.entity(for: "summary") {
                summary.position = [0, 1.98, -1.7]
                content.add(summary)
            }
        } attachments: {
            Attachment(id: "summary") { summary(goals) }
            ForEach(goals) { goal in
                Attachment(id: goal.id) { label(for: goal) }
            }
        }
    }

    /// A clear glass column with the goal's colour filled to its progress.
    private func column(for goal: SavingsGoalEntity, at position: SIMD3<Float>) -> Entity {
        let root = Entity()
        root.position = position

        var glass = PhysicallyBasedMaterial()
        glass.baseColor = .init(tint: .white)
        glass.roughness = 0.05
        glass.blending = .transparent(opacity: 0.18)
        let shell = ModelEntity(
            mesh: .generateCylinder(height: Self.columnHeight, radius: Self.columnRadius),
            materials: [glass]
        )
        shell.position.y = Self.columnHeight / 2
        root.addChild(shell)

        let fillHeight = max(0.005, Float(goal.progressFraction) * Self.columnHeight)
        let colour = UIColor(Color(hex: goal.colorHex) ?? VColors.primary)
        let fill = ModelEntity(
            mesh: .generateCylinder(height: fillHeight, radius: Self.columnRadius * 0.9),
            materials: [SimpleMaterial(color: colour, roughness: 0.3, isMetallic: false)]
        )
        fill.position.y = fillHeight / 2
        root.addChild(fill)
        return root
    }

    private func label(for goal: SavingsGoalEntity) -> some View {
        VStack(spacing: 4) {
            Text(goal.name)
                .font(.title2.bold())
                .lineLimit(1)
            Text(String(localized: "\(goal.currentAmount.formatted(currencyCode: currencyCode)) of \(goal.targetAmount.formatted(currencyCode: currencyCode))"))
                .font(.title3)
                .monospacedDigit()
            if let monthly = goal.monthlySavingsNeeded {
                Text(String(localized: "\(monthly.formatted(currencyCode: currencyCode)) a month to stay on track"))
                    .font(.headline)
                    .foregroundStyle(.secondary)
            } else if let targetDate = goal.targetDate {
                Text(targetDate, format: .dateTime.month(.abbreviated).year())
                    .font(.headline)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(20)
        .frame(maxWidth: 360)
        .glassBackgroundEffect()
        .accessibilityElement(children: .combine)
    }

    private func summary(_ goals: [SavingsGoalEntity]) -> some View {
        let saved = goals.reduce(Decimal(0)) { $0 + $1.currentAmount }
        let target = goals.reduce(Decimal(0)) { $0 + $1.targetAmount }
        let monthly = goals.compactMap(\.monthlySavingsNeeded).reduce(Decimal(0), +)

        return VStack(spacing: 10) {
            Text(String(localized: "Your Savings Plan"))
                .font(.extraLargeTitle2)
            if goals.isEmpty {
                Text(String(localized: "Add a savings goal to see it here."))
                    .foregroundStyle(.secondary)
            } else {
                Text(String(localized: "\(saved.formatted(currencyCode: currencyCode)) saved of \(target.formatted(currencyCode: currencyCode))"))
                    .font(.title)
                    .monospacedDigit()
                if monthly > 0 {
                    Text(String(localized: "\(monthly.formatted(currencyCode: currencyCode)) a month keeps every goal on track"))
                        .font(.title3)
                        .foregroundStyle(.secondary)
                }
            }
            Button(String(localized: "Done")) {
                Task { await dismissImmersiveSpace() }
            }
            .accessibilityIdentifier("planning-space-done")
        }
        .padding(32)
        .glassBackgroundEffect()
    }
}

/// Opens the planning space from the Savings screen.
struct EnterPlanningSpaceButton: View {
    @Environment(AppState.self) private var appState
    @Environment(\.openImmersiveSpace) private var openImmersiveSpace
    @Environment(\.dismissImmersiveSpace) private var dismissImmersiveSpace

    var body: some View {
        Button {
            Task {
                if appState.isPlanningSpaceOpen {
                    await dismissImmersiveSpace()
                } else {
                    await openImmersiveSpace(id: PlanningSpaceView.sceneID)
                }
            }
        } label: {
            if appState.isPlanningSpaceOpen {
                Label(String(localized: "Exit Planning Space"), systemImage: "xmark")
            } else {
                Label(String(localized: "Planning Space"), systemImage: "visionpro")
            }
        }
        .accessibilityIdentifier("savings-planning-space")
    }
}
#endif
