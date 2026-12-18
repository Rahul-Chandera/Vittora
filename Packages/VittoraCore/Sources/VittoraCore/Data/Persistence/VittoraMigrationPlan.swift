import SwiftData

// MARK: - Shared model sets

private enum VittoraSchemaModels {
    /// Model types whose shape never changed across V1–V8; nonisolated so
    /// `VersionedSchema.models` stays Sendable-safe.
    ///
    /// IMPORTANT: models that changed between versions (SDTransaction,
    /// SDAccount, SDDebt, SDCategory, SDSavingsGoal) must NOT live here. Each VersionedSchema has to
    /// reference a *frozen snapshot* of the shape it actually had, never the
    /// live class — aliasing the live class made V3–V6 produce identical
    /// schema checksums, and CoreData aborts staged migration with
    /// "Duplicate version checksums detected" (crash on any store upgrade).
    static let sharedBaseline: [any PersistentModel.Type] = [
        SDBudget.self,
        SDPayee.self,
        SDRecurringRule.self,
        SDDocument.self,
        SDTaxProfile.self,
    ]

    /// Frozen split shapes shared by V1–V9. Both models gain currency columns in V10.
    static let preV10Splits: [any PersistentModel.Type] = [
        VittoraSchemaV9.SDSplitGroup.self,
        VittoraSchemaV9.SDGroupExpense.self,
    ]

    /// Frozen shapes shared by V1–V6. Both models change in V7.
    static let preV7CategoryAndGoal: [any PersistentModel.Type] = [
        VittoraSchemaV6.SDCategory.self,
        VittoraSchemaV6.SDSavingsGoal.self,
    ]
}

public enum VittoraSchemaV1: VersionedSchema {
    public static let versionIdentifier = Schema.Version(1, 0, 0)

    public static var models: [any PersistentModel.Type] {
        [
            VittoraSchemaV1.SDTransaction.self,
            VittoraSchemaV1.SDAccount.self,
            VittoraSchemaV1.SDDebt.self,
        ] + VittoraSchemaModels.sharedBaseline + VittoraSchemaModels.preV7CategoryAndGoal
            + VittoraSchemaModels.preV10Splits
    }
}

/// Schema V2 (DATAINTEGRITY-1): adds the optional `SDTransaction.transferPairID`
/// that links the two legs of a transfer. The change is purely additive (a new
/// optional attribute with no default required), so the V1→V2 step is a
/// CloudKit-safe lightweight migration.
public enum VittoraSchemaV2: VersionedSchema {
    public static let versionIdentifier = Schema.Version(2, 0, 0)

    public static var models: [any PersistentModel.Type] {
        [
            VittoraSchemaV2.SDTransaction.self,
            VittoraSchemaV1.SDAccount.self,
            VittoraSchemaV1.SDDebt.self,
        ] + VittoraSchemaModels.sharedBaseline + VittoraSchemaModels.preV7CategoryAndGoal
            + VittoraSchemaModels.preV10Splits
    }
}

/// Schema V3 (DATAINTEGRITY-1, A3): adds the optional
/// `SDTransaction.transferDirectionRawValue` so each transfer leg's balance
/// effect is derivable from a single row (paired via `transferPairID`). Purely
/// additive (a new optional attribute, no default required), so the V2→V3 step
/// is a CloudKit-safe lightweight migration. Legacy transfer legs keep
/// `transferDirection == nil` and remain non-derivable.
public enum VittoraSchemaV3: VersionedSchema {
    public static let versionIdentifier = Schema.Version(3, 0, 0)

    public static var models: [any PersistentModel.Type] {
        [
            VittoraSchemaV7.SDTransaction.self,
            VittoraSchemaV1.SDAccount.self,
            VittoraSchemaV1.SDDebt.self,
        ] + VittoraSchemaModels.sharedBaseline + VittoraSchemaModels.preV7CategoryAndGoal
            + VittoraSchemaModels.preV10Splits
    }
}

/// Schema V4 (DATAINTEGRITY-12, A7): adds the optional `SDAccount.openingBalance`
/// used by balance reconciliation. Purely additive (a new optional attribute,
/// no default required), so the V3→V4 step is a CloudKit-safe lightweight
/// migration. Legacy rows keep `openingBalance == nil`; reconciliation derives
/// the implied opening on read instead of pinning a baseline at migrate time.
///
/// NOTE (merge-order versioning): A3 (`transferDirection`) merged first and kept
/// V3; A7 (`openingBalance`) rebased onto that tip and took V4. The two additive
/// changes are independent — V3 touches `SDTransaction`, V4 touches `SDAccount`.
public enum VittoraSchemaV4: VersionedSchema {
    public static let versionIdentifier = Schema.Version(4, 0, 0)

    public static var models: [any PersistentModel.Type] {
        [
            VittoraSchemaV7.SDTransaction.self,
            VittoraSchemaV4.SDAccount.self,
            VittoraSchemaV1.SDDebt.self,
        ] + VittoraSchemaModels.sharedBaseline + VittoraSchemaModels.preV7CategoryAndGoal
            + VittoraSchemaModels.preV10Splits
    }
}

/// Schema V5 (DATAINTEGRITY-7, A11): adds `SDDebt.linkedTransactionIDsJSON`
/// (JSON-encoded `[UUID]`, CloudKit-safe) so repeated partial settlements
/// retain every cash leg instead of overwriting a single `linkedTransactionID`.
/// Purely additive (new String column defaults to `"[]"`; legacy scalar kept for
/// read-side merge), so the V4→V5 step is a CloudKit-safe lightweight migration.
public enum VittoraSchemaV5: VersionedSchema {
    public static let versionIdentifier = Schema.Version(5, 0, 0)

    public static var models: [any PersistentModel.Type] {
        [
            VittoraSchemaV7.SDTransaction.self,
            VittoraSchemaV4.SDAccount.self,
            SDDebt.self,
        ] + VittoraSchemaModels.sharedBaseline + VittoraSchemaModels.preV7CategoryAndGoal
            + VittoraSchemaModels.preV10Splits
    }
}

/// Schema V6 (FUNCTIONAL-4, C4): adds optional `SDAccount.statementDayOfMonth` and
/// `SDAccount.dueDayOfMonth` for credit-card billing reminders. Purely additive
/// (new optional Int columns), so the V5→V6 step is a CloudKit-safe lightweight
/// migration.
public enum VittoraSchemaV6: VersionedSchema {
    public static let versionIdentifier = Schema.Version(6, 0, 0)

    public static var models: [any PersistentModel.Type] {
        [
            VittoraSchemaV7.SDTransaction.self,
            SDAccount.self,
            SDDebt.self,
        ] + VittoraSchemaModels.sharedBaseline + VittoraSchemaModels.preV7CategoryAndGoal
            + VittoraSchemaModels.preV10Splits
    }
}

/// Schema V7 (G1/G2): classifies spending categories and flags emergency-fund
/// savings goals. Both additions are CloudKit-safe lightweight columns.
public enum VittoraSchemaV7: VersionedSchema {
    public static let versionIdentifier = Schema.Version(7, 0, 0)

    public static var models: [any PersistentModel.Type] {
        [
            VittoraSchemaV7.SDTransaction.self,
            SDAccount.self,
            SDDebt.self,
            SDCategory.self,
            SDSavingsGoal.self,
        ] + VittoraSchemaModels.sharedBaseline + VittoraSchemaModels.preV10Splits
    }
}

/// Schema V8 (M3.2 instrumentation): adds the optional
/// `SDTransaction.categorySuggestionRawValue`, recording what the smart categorizer
/// proposed at creation so 1.8.0's on-device classifier has a labelled corpus.
/// Purely additive (one new optional String column, no default required), so the
/// V7→V8 step is a CloudKit-safe lightweight migration. Pre-V8 rows keep nil, which
/// reads as "not instrumented" and is deliberately NOT backfilled.
public enum VittoraSchemaV8: VersionedSchema {
    public static let versionIdentifier = Schema.Version(8, 0, 0)

    public static var models: [any PersistentModel.Type] {
        [
            VittoraSchemaV10.SDTransaction.self,
            SDAccount.self,
            SDDebt.self,
            SDCategory.self,
            SDSavingsGoal.self,
        ] + VittoraSchemaModels.sharedBaseline + VittoraSchemaModels.preV10Splits
    }
}

public enum VittoraSchemaV9: VersionedSchema {
    public static let versionIdentifier = Schema.Version(9, 0, 0)

    /// Adds `SDInvestment` and changes nothing else, so V8 may keep aliasing the live
    /// classes — a new entity does not alter the shape of an existing one, which is the
    /// only thing the frozen-snapshot rule above guards against.
    public static var models: [any PersistentModel.Type] {
        VittoraSchemaV8.models + [SDInvestment.self]
    }
}

/// Schema V10 (M2.1.8, multi-currency splits): adds optional `SDSplitGroup.currencyCode`
/// and `SDGroupExpense.currencyCode` / `exchangeRate`. Purely additive (new optional
/// columns, no default required), so the V9→V10 step is a CloudKit-safe lightweight
/// migration. Pre-V10 rows keep nil, which reads as "the app's main currency" for a
/// group and "the group's currency" for an expense — exactly how they behaved before.
public enum VittoraSchemaV10: VersionedSchema {
    public static let versionIdentifier = Schema.Version(10, 0, 0)

    public static var models: [any PersistentModel.Type] {
        [
            VittoraSchemaV10.SDTransaction.self,
            SDAccount.self,
            SDDebt.self,
            SDCategory.self,
            SDSavingsGoal.self,
            SDSplitGroup.self,
            SDGroupExpense.self,
            SDInvestment.self,
        ] + VittoraSchemaModels.sharedBaseline
    }
}

/// Schema V11 (GST input credits): adds optional `SDTransaction.gstAmount`, the GST
/// included in an expense. Purely additive (one new optional Decimal column, no
/// default required), so the V10→V11 step is a CloudKit-safe lightweight migration.
/// Pre-V11 rows keep nil, which reads as "no GST recorded".
public enum VittoraSchemaV11: VersionedSchema {
    public static let versionIdentifier = Schema.Version(11, 0, 0)

    /// Current version — the only one that references the live models.
    public static var models: [any PersistentModel.Type] {
        [
            SDTransaction.self,
            SDAccount.self,
            SDDebt.self,
            SDCategory.self,
            SDSavingsGoal.self,
            SDSplitGroup.self,
            SDGroupExpense.self,
            SDInvestment.self,
        ] + VittoraSchemaModels.sharedBaseline
    }
}

public enum VittoraMigrationPlan: SchemaMigrationPlan {
    public static var schemas: [any VersionedSchema.Type] {
        [
            VittoraSchemaV1.self,
            VittoraSchemaV2.self,
            VittoraSchemaV3.self,
            VittoraSchemaV4.self,
            VittoraSchemaV5.self,
            VittoraSchemaV6.self,
            VittoraSchemaV7.self,
            VittoraSchemaV8.self,
            VittoraSchemaV9.self,
            VittoraSchemaV10.self,
            VittoraSchemaV11.self,
        ]
    }

    public static var stages: [MigrationStage] {
        [
            .lightweight(
                fromVersion: VittoraSchemaV1.self,
                toVersion: VittoraSchemaV2.self
            ),
            .lightweight(
                fromVersion: VittoraSchemaV2.self,
                toVersion: VittoraSchemaV3.self
            ),
            .lightweight(
                fromVersion: VittoraSchemaV3.self,
                toVersion: VittoraSchemaV4.self
            ),
            .lightweight(
                fromVersion: VittoraSchemaV4.self,
                toVersion: VittoraSchemaV5.self
            ),
            .lightweight(
                fromVersion: VittoraSchemaV5.self,
                toVersion: VittoraSchemaV6.self
            ),
            .custom(
                fromVersion: VittoraSchemaV6.self,
                toVersion: VittoraSchemaV7.self,
                willMigrate: nil,
                didMigrate: { context in
                    let categories = try context.fetch(FetchDescriptor<SDCategory>())
                    for category in categories {
                        category.spendingBucket = SpendingBucket.defaultBucket(
                            categoryName: category.name,
                            type: category.type
                        )
                    }
                    try context.save()
                }
            ),
            .lightweight(
                fromVersion: VittoraSchemaV7.self,
                toVersion: VittoraSchemaV8.self
            ),
            // Adding an entity is lightweight: no existing row is rewritten, and an
            // upgraded store simply gains an empty SDInvestment table.
            .lightweight(
                fromVersion: VittoraSchemaV8.self,
                toVersion: VittoraSchemaV9.self
            ),
            .lightweight(
                fromVersion: VittoraSchemaV9.self,
                toVersion: VittoraSchemaV10.self
            ),
            .lightweight(
                fromVersion: VittoraSchemaV10.self,
                toVersion: VittoraSchemaV11.self
            ),
        ]
    }
}
