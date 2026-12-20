import SwiftUI
import VittoraCore

struct TransactionRowView: View {
    let transaction: TransactionEntity
    var category: CategoryEntity?
    var payeeName: String?
    var showSelection: Bool = false
    var isSelected: Bool = false

    private let formattedAmount: String
    private let amountColor: Color
    private let formattedTimeText: String
    private let typeLabel: String
    private let accessibilityText: String
    private let rowAccessibilityIdentifier: String

    @ScaledMetric(relativeTo: .body) private var categoryIconSize: CGFloat = 40

    init(
        transaction: TransactionEntity,
        category: CategoryEntity? = nil,
        payeeName: String? = nil,
        currencyCode: String = CurrencyDefaults.code,
        showSelection: Bool = false,
        isSelected: Bool = false
    ) {
        self.transaction = transaction
        self.category = category
        self.payeeName = payeeName
        self.showSelection = showSelection
        self.isSelected = isSelected

        formattedAmount = CurrencyFormatter.format(transaction.amount, currencyCode: currencyCode)
        amountColor = Self.color(for: transaction.type)
        formattedTimeText = transaction.date.formatted(date: .omitted, time: .shortened)
        typeLabel = transaction.type.displayName

        let title = Self.title(note: transaction.note, payeeName: payeeName, category: category)
        let cat = category.map { ", \($0.displayName)" } ?? ""
        var description = "\(title.text)\(title.isCategory ? "" : cat), \(typeLabel), \(formattedTimeText), \(formattedAmount)"
        if showSelection {
            description += isSelected
                ? ", \(String(localized: "Selected"))"
                : ", \(String(localized: "Not selected"))"
        }
        accessibilityText = description
        rowAccessibilityIdentifier = Self.makeAccessibilityIdentifier(for: transaction)
    }

    /// Row title: the note if the user wrote one, then the payee (imported
    /// statement rows have no note), then the category, then "Transaction".
    static func title(
        note: String?,
        payeeName: String?,
        category: CategoryEntity?
    ) -> (text: String, isCategory: Bool) {
        for candidate in [note, payeeName] {
            if let text = candidate?.trimmingCharacters(in: .whitespacesAndNewlines), !text.isEmpty {
                return (text, false)
            }
        }
        if let category { return (category.displayName, true) }
        return (String(localized: "Transaction"), false)
    }

    private var displayTitle: (text: String, isCategory: Bool) {
        Self.title(note: transaction.note, payeeName: payeeName, category: category)
    }

    var body: some View {
        HStack(spacing: VSpacing.md) {
            if showSelection {
                Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                    .font(.body)
                    .foregroundColor(isSelected ? VColors.primaryOnSurface : VColors.textTertiary)
                    .accessibilityHidden(true)
            }

            ZStack {
                Circle()
                    .fill(
                        (Color(hex: category?.colorHex ?? "#007AFF") ?? .blue).opacity(0.15)
                    )
                    .frame(width: categoryIconSize, height: categoryIconSize)

                Image(systemName: category?.icon ?? "circle")
                    .font(.body)
                    .foregroundColor(Color(hex: category?.colorHex ?? "#007AFF") ?? .blue)
            }
            .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: VSpacing.xs) {
                Text(displayTitle.text)
                    .font(VTypography.body)
                    .foregroundColor(VColors.textPrimary)
                    .adaptiveLineLimit(1)

                // One line each: in a split view's list column (iPhone Duo
                // landscape) this wrapped to "Gro-/ceries" and "12:00 A/M".
                // The category gives way first; the time stays whole.
                HStack(spacing: VSpacing.sm) {
                    // Only as a subtitle when the title is not already the category.
                    if !displayTitle.isCategory, let categoryName = category?.displayName {
                        Text(categoryName)
                            .font(VTypography.caption2)
                            .foregroundColor(VColors.textSecondary)
                            .adaptiveLineLimit(1)
                    }

                    Text(formattedTimeText)
                        .font(VTypography.caption2)
                        .foregroundColor(VColors.textTertiary)
                        .adaptiveLineLimit(1)
                        .layoutPriority(1)
                }
            }
            // Fill instead of a Spacer: a Spacer costs two HStack gaps plus its
            // own minimum, ~20 pt the title needs in a narrow list column.
            .frame(maxWidth: .infinity, alignment: .leading)

            // The title truncates before the amount does: "$200.0/0" and
            // "Adjust-/ment" wrapped in iPad mini's portrait split view.
            VStack(alignment: .trailing, spacing: VSpacing.xs) {
                Text(formattedAmount)
                    .font(VTypography.body)
                    .fontWeight(.semibold)
                    .foregroundColor(amountColor)
                    .adaptiveLineLimit(1)

                Text(typeLabel)
                    .font(VTypography.caption2)
                    .foregroundColor(amountColor)
                    .adaptiveLineLimit(1)
            }
            .layoutPriority(1)
        }
        .padding(VSpacing.md)
        .contentShape(Rectangle())
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(accessibilityText)
        .accessibilityIdentifier(rowAccessibilityIdentifier)
        .vittoraPointerHighlight()
    }

    /// Shared with RecentTransactionsList on the Dashboard, which had its own
    /// binary `type == .income ? income : expense` and so painted transfers and
    /// adjustments in the expense red. One switch, so the same transaction
    /// cannot be two colours on two screens.
    static func color(for type: TransactionType) -> Color {
        switch type {
        case .expense:
            return VColors.expense
        case .income:
            return VColors.income
        case .transfer:
            return VColors.transfer
        case .adjustment:
            // On-surface, not the fill: this colours the amount TEXT and the
            // type label on a card. The fill accent is solved to carry white
            // content on top of it, and with the purple accent on the OLED
            // card it measures 3.35:1 against the 4.5:1 body-text minimum.
            return VColors.primaryOnSurface
        }
    }

    private static func makeAccessibilityIdentifier(for transaction: TransactionEntity) -> String {
        let base = transaction.note?.trimmingCharacters(in: .whitespacesAndNewlines).lowercased() ?? ""
        let normalized = base
            .replacingOccurrences(of: "[^a-z0-9]+", with: "-", options: .regularExpression)
            .trimmingCharacters(in: CharacterSet(charactersIn: "-"))

        if normalized.isEmpty {
            return "transaction-row-\(transaction.id.uuidString.lowercased())"
        }

        return "transaction-row-\(normalized)"
    }
}

#Preview {
    VStack {
        TransactionRowView(
            transaction: TransactionEntity(
                amount: 25.50,
                note: "Coffee",
                type: .expense,
                paymentMethod: .cash
            ),
            category: CategoryEntity(
                name: "Food",
                icon: "fork.knife",
                colorHex: "#FF9500"
            )
        )

        TransactionRowView(
            transaction: TransactionEntity(
                amount: 1500.00,
                note: "Salary",
                type: .income,
                paymentMethod: .bankTransfer
            ),
            category: CategoryEntity(
                name: "Income",
                icon: "banknote",
                colorHex: "#34C759"
            ),
            showSelection: true,
            isSelected: true
        )
    }
    .padding(VSpacing.md)
    .background(VColors.background)
}
