import SwiftUI
import VittoraCore

/// An empty state view showing a large icon, title, subtitle, and optional action button.
/// Used when no data is available or no results are found.
struct VEmptyState: View {
    let iconName: String
    let title: String
    let subtitle: String?
    let actionLabel: String?
    let actionHandler: (() -> Void)?
    /// A quieter second way in, under the main action (e.g. Transactions' "Import a statement").
    let secondaryActionLabel: String?
    let secondaryActionHandler: (() -> Void)?
    let secondaryActionIdentifier: String?

    init(
        icon: String,
        title: String,
        subtitle: String? = nil,
        actionLabel: String? = nil,
        action: (() -> Void)? = nil,
        secondaryActionLabel: String? = nil,
        secondaryActionIdentifier: String? = nil,
        secondaryAction: (() -> Void)? = nil
    ) {
        self.iconName = icon
        self.title = title
        self.subtitle = subtitle
        self.actionLabel = actionLabel
        self.actionHandler = action
        self.secondaryActionLabel = secondaryActionLabel
        self.secondaryActionHandler = secondaryAction
        self.secondaryActionIdentifier = secondaryActionIdentifier
    }

    var body: some View {
        VStack(spacing: VSpacing.lg) {
            Spacer()

            VStack(spacing: VSpacing.md) {
                Image(systemName: iconName)
                    .font(VTypography.largeTitle)
                    .foregroundColor(VColors.textTertiary)
                    .padding(VSpacing.lg)
                    .background(VColors.tertiaryBackground)
                    .clipShape(Circle())
                    .accessibilityHidden(true)

                VStack(spacing: VSpacing.sm) {
                    Text(title)
                        .font(VTypography.title2)
                        .foregroundColor(VColors.textPrimary)
                        .multilineTextAlignment(.center)

                    if let subtitle = subtitle {
                        Text(subtitle)
                            .font(VTypography.body)
                            .foregroundColor(VColors.textSecondary)
                            .multilineTextAlignment(.center)
                    }
                }
            }

            // Same prominent style as every other action button in the app
            // (e.g. Savings' "Create Goal"), for a consistent corner radius.
            if let actionLabel = actionLabel, let actionHandler = actionHandler {
                Button(actionLabel, action: actionHandler)
                    .buttonStyle(.borderedProminent)
                    .tint(VColors.primary)
            }

            if let secondaryActionLabel, let secondaryActionHandler {
                // The on-surface accent, not the brand fill: this label sits on the
                // page, where brand green misses text contrast.
                Button(secondaryActionLabel, action: secondaryActionHandler)
                    .buttonStyle(.bordered)
                    .tint(VColors.primaryOnSurface)
                    .accessibilityIdentifier(secondaryActionIdentifier ?? "")
            }

            Spacer()
        }
        .padding(VSpacing.screenPadding)
        .accessibilityElement(children: .contain)
    }
}

// MARK: - Preview
#Preview {
    VStack(spacing: VSpacing.xl) {
        VEmptyState(
            icon: VIcons.Actions.search,
            title: "No Transactions",
            subtitle: "Start by adding your first transaction to get started.",
            actionLabel: "Add Transaction",
            action: {}
        )
    }
    .background(VColors.background)
}
