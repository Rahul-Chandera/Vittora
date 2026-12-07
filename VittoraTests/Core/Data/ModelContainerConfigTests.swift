import Testing
import SwiftData
import Foundation
import VittoraCore
@testable import Vittora

/// Fast in-memory schema checks — safe in the full CI unit-test batch.
@Suite("ModelContainer (versioned schema)")
@MainActor
struct ModelContainerConfigTests {

    @Test("in-memory container loads")
    func inMemoryContainerLoads() throws {
        let container = try ModelContainerConfig.makeContainer(inMemory: true)
        #expect(container.configurations.isEmpty == false)
    }

    @Test("container allows insert and fetch")
    func insertAndFetch() throws {
        let container = try ModelContainerConfig.makeContainer(inMemory: true)
        let ctx = ModelContext(container)
        let tx = SDTransaction(amount: 42, externalID: UUID().uuidString)
        ctx.insert(tx)
        try ctx.save()
        let txs = try ctx.fetch(FetchDescriptor<SDTransaction>())
        #expect(txs.count == 1)
        #expect(txs.first?.amount == 42)
    }

    @Test("SDDocument matches current filesystem-backed shape")
    func sdDocumentShape() {
        let doc = SDDocument()
        #expect(doc.fileName == "")
        #expect(doc.mimeType == "image/jpeg")
        #expect(doc.transactionID == nil)
    }

    @Test("migration plan declares V1–V10")
    func migrationPlanShape() {
        #expect(VittoraMigrationPlan.schemas.count == 10)
        #expect(VittoraMigrationPlan.stages.count == 9)
        #expect(VittoraSchemaV1.versionIdentifier == Schema.Version(1, 0, 0))
        #expect(VittoraSchemaV2.versionIdentifier == Schema.Version(2, 0, 0))
        #expect(VittoraSchemaV3.versionIdentifier == Schema.Version(3, 0, 0))
        #expect(VittoraSchemaV4.versionIdentifier == Schema.Version(4, 0, 0))
        #expect(VittoraSchemaV5.versionIdentifier == Schema.Version(5, 0, 0))
        #expect(VittoraSchemaV6.versionIdentifier == Schema.Version(6, 0, 0))
        #expect(VittoraSchemaV7.versionIdentifier == Schema.Version(7, 0, 0))
        #expect(VittoraSchemaV8.versionIdentifier == Schema.Version(8, 0, 0))
        #expect(VittoraSchemaV9.versionIdentifier == Schema.Version(9, 0, 0))
        #expect(VittoraSchemaV10.versionIdentifier == Schema.Version(10, 0, 0))
    }

    @Test("only V10 references the live split models")
    func splitSnapshotsAreFrozenBeforeV10() {
        #expect(VittoraSchemaV10.models.contains(where: { $0 == SDSplitGroup.self }))
        #expect(VittoraSchemaV10.models.contains(where: { $0 == SDGroupExpense.self }))
        for schema in VittoraMigrationPlan.schemas.dropLast() {
            #expect(!schema.models.contains(where: { $0 == SDSplitGroup.self }), "\(schema) must use the frozen SDSplitGroup")
            #expect(!schema.models.contains(where: { $0 == SDGroupExpense.self }), "\(schema) must use the frozen SDGroupExpense")
            #expect(schema.models.contains(where: { $0 == VittoraSchemaV9.SDSplitGroup.self }))
        }
    }

    @Test("schema snapshots differ between V1, V2, V3, V7, and V8")
    func schemaTransactionSnapshotsDifferByVersion() {
        #expect(VittoraSchemaV1.models.contains(where: { $0 == VittoraSchemaV1.SDTransaction.self }))
        #expect(VittoraSchemaV2.models.contains(where: { $0 == VittoraSchemaV2.SDTransaction.self }))
        // V3–V7 share one frozen shape. V8 and V9 both reference the live class, which is
        // safe while V9 only ADDS an entity: the two differ by SDInvestment, so their
        // checksums differ even though SDTransaction is the same class in both.
        // Aliasing the live model from an older version is exactly what produces
        // "Duplicate version checksums detected" on a staged migration.
        #expect(VittoraSchemaV3.models.contains(where: { $0 == VittoraSchemaV7.SDTransaction.self }))
        #expect(VittoraSchemaV7.models.contains(where: { $0 == VittoraSchemaV7.SDTransaction.self }))
        #expect(VittoraSchemaV8.models.contains(where: { $0 == SDTransaction.self }))
        #expect(!VittoraSchemaV3.models.contains(where: { $0 == SDTransaction.self }))
        #expect(!VittoraSchemaV7.models.contains(where: { $0 == SDTransaction.self }))
        #expect(!VittoraSchemaV1.models.contains(where: { $0 == SDTransaction.self }))
        #expect(!VittoraSchemaV2.models.contains(where: { $0 == SDTransaction.self }))
    }
}
