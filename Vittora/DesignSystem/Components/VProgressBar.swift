import SwiftUI
import VittoraCore

/// An animated budget progress bar with semantic coloring based on spending thresholds.
/// Changes color from green (safe) to orange (warning) to red (danger).
struct VProgressBar: View {
    let spent: Decimal
    let limit: Decimal
    let showLabel: Bool
    let animated: Bool
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    init(
        spent: Decimal,
        limit: Decimal,
        showLabel: Bool = true,
        animated: Bool = true
    ) {
        self.spent = spent
        self.limit = limit
        self.showLabel = showLabel
        self.animated = animated
    }

    var body: some View {
        VStack(spacing: VSpacing.sm) {
            // ponytail: no GeometryReader. A List re-measures every row at each Dynamic Type
            // step, and a GeometryReader per card made the Budgets accessibility audit the
            // slowest screen (it hit XCTest's 15 s limit). The fill is a Shape sized by its rect.
            RoundedRectangle(cornerRadius: VSpacing.cornerRadiusSM)
                .fill(VColors.progressTrack)
                .overlay(alignment: .leading) {
                    ProgressFill(fraction: min(max(progress, 0), 1), cornerRadius: VSpacing.cornerRadiusSM)
                        .fill(progressGradient)
                        .if(animated && !reduceMotion) { view in
                            view.animation(.easeInOut(duration: 0.6), value: progress)
                        }
                }
                .overlay(alignment: .trailing) {
                    // Status indicator (non-color signal for warning/danger/overflow)
                    if progress >= 0.75 {
                        Image(systemName: progress > 1.0 ? "exclamationmark.circle.fill" : "exclamationmark.triangle.fill")
                            .font(VTypography.caption1Bold)
                            .foregroundColor(statusColor)
                            .padding(.horizontal, VSpacing.xs)
                            .accessibilityLabel(progress > 1.0
                                ? String(localized: "Over budget")
                                : progress >= 0.9
                                    ? String(localized: "Near limit")
                                    : String(localized: "Approaching limit"))
                    }
                }
                .frame(height: 8)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(String(localized: "Budget progress"))
                .accessibilityValue(accessibilityStatusLabel)

            if showLabel {
                HStack(spacing: VSpacing.md) {
                    VStack(alignment: .leading, spacing: VSpacing.xs) {
                        Text(String(localized: "Spent"))
                            .font(VTypography.caption2)
                            .foregroundColor(VColors.textSecondary)
                        VAmountText(spent, size: .caption)
                    }

                    VStack(alignment: .leading, spacing: VSpacing.xs) {
                        Text(String(localized: "Limit"))
                            .font(VTypography.caption2)
                            .foregroundColor(VColors.textSecondary)
                        VAmountText(limit, size: .caption)
                    }

                    Spacer()

                    VStack(alignment: .trailing, spacing: VSpacing.xs) {
                        Text(String(localized: "Progress"))
                            .font(VTypography.caption2)
                            .foregroundColor(VColors.textSecondary)
                        HStack(spacing: VSpacing.xxs) {
                            if progress >= 1.0 {
                                Image(systemName: "exclamationmark.triangle.fill")
                                    .font(.caption)
                                    .foregroundColor(statusColor)
                                    .accessibilityHidden(true)
                            }
                            Text("\(progressPercentage)%")
                                .font(VTypography.caption1Bold)
                                .foregroundColor(statusColor)
                        }
                    }
                }
            }
        }
    }

    private var accessibilityStatusLabel: String {
        if progress > 1.0 {
            return "\(progressPercentage)%, \(String(localized: "over budget"))"
        } else if progress >= 0.9 {
            return "\(progressPercentage)%, \(String(localized: "near limit"))"
        } else {
            return "\(progressPercentage)%"
        }
    }

    private var progress: CGFloat {
        guard limit > 0 else { return 0 }
        return CGFloat(truncating: NSDecimalNumber(decimal: spent / limit))
    }

    private var progressPercentage: Int {
        Int(progress * 100)
    }

    private var statusColor: Color {
        if progress < 0.75 {
            return VColors.budgetSafe
        } else if progress < 0.9 {
            return VColors.budgetWarning
        } else {
            return VColors.budgetDanger
        }
    }

    private var progressGradient: LinearGradient {
        if progress < 0.75 {
            return LinearGradient(
                gradient: Gradient(colors: [VColors.budgetSafeFill, VColors.budgetSafeFill.opacity(0.8)]),
                startPoint: .leading,
                endPoint: .trailing
            )
        } else if progress < 0.9 {
            return LinearGradient(
                gradient: Gradient(colors: [VColors.budgetWarning, VColors.budgetWarning.opacity(0.8)]),
                startPoint: .leading,
                endPoint: .trailing
            )
        } else {
            return LinearGradient(
                gradient: Gradient(colors: [VColors.budgetDanger, VColors.budgetDanger.opacity(0.8)]),
                startPoint: .leading,
                endPoint: .trailing
            )
        }
    }
}

/// The filled part of the bar: a rounded rect `fraction` of the available width.
nonisolated private struct ProgressFill: Shape {
    var fraction: CGFloat
    let cornerRadius: CGFloat

    var animatableData: CGFloat {
        get { fraction }
        set { fraction = newValue }
    }

    func path(in rect: CGRect) -> Path {
        guard fraction > 0 else { return Path() }
        var fill = rect
        fill.size.width = rect.width * fraction
        return Path(roundedRect: fill, cornerRadius: cornerRadius)
    }
}

// MARK: - Preview
#Preview {
    VStack(spacing: VSpacing.xl) {
        VCard {
            VStack(alignment: .leading, spacing: VSpacing.lg) {
                Text(verbatim: "Budget Progress Examples")
                    .font(VTypography.title3)
                    .foregroundColor(VColors.textPrimary)

                VStack(alignment: .leading, spacing: VSpacing.md) {
                    Text(verbatim: "Safe (30%)")
                        .font(VTypography.subheadline)
                        .foregroundColor(VColors.textSecondary)
                    VProgressBar(spent: 300, limit: 1000, showLabel: true)
                }

                VStack(alignment: .leading, spacing: VSpacing.md) {
                    Text(verbatim: "Warning (80%)")
                        .font(VTypography.subheadline)
                        .foregroundColor(VColors.textSecondary)
                    VProgressBar(spent: 800, limit: 1000, showLabel: true)
                }

                VStack(alignment: .leading, spacing: VSpacing.md) {
                    Text(verbatim: "Danger (120% - Over Budget)")
                        .font(VTypography.subheadline)
                        .foregroundColor(VColors.textSecondary)
                    VProgressBar(spent: 1200, limit: 1000, showLabel: true)
                }

                VStack(alignment: .leading, spacing: VSpacing.md) {
                    Text(verbatim: "Compact (no label)")
                        .font(VTypography.subheadline)
                        .foregroundColor(VColors.textSecondary)
                    VProgressBar(spent: 450, limit: 1000, showLabel: false)
                }
            }
        }

        Spacer()
    }
    .padding(VSpacing.screenPadding)
    .background(VColors.background)
}
