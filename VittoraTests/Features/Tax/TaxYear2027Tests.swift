import Foundation
import Testing
import VittoraCore
@testable import Vittora

/// Tax year 2027 for the US and Canada, hand-computed from the published figures:
/// IRS Rev. Proc. 2026-35, Notice 2026-66, Rev. Proc. 2026-24, the SSA 2027 fact
/// sheet, and CRA T4127 (124th edition, effective 1 January 2027).
@Suite("Tax Year 2027")
@MainActor
struct TaxYear2027Tests {

    private func decimal(_ string: String) -> Decimal { Decimal(string: string) ?? .nan }

    // MARK: - United States

    /// Single, $100,000 wages. Standard deduction 16,600, taxable 83,400.
    ///   10% of 12,800 = 1,280.00
    ///   12% of 39,225 = 4,707.00  (12,800 – 52,025)
    ///   22% of 31,375 = 6,902.50  (52,025 – 83,400)
    @Test("2027 US brackets and standard deduction apply to a 2027 profile")
    func usSingle2027() {
        let profile = TaxProfile(
            country: .unitedStates,
            annualIncome: 100_000,
            filingStatus: .single,
            financialYear: "2027"
        )
        let estimate = USTaxCalculator().calculate(profile: profile)
        #expect(estimate.ruleSetID == "US_FEDERAL_TY2027")
        #expect(estimate.standardDeduction == 16_600)
        #expect(estimate.taxableIncome == 83_400)
        #expect(estimate.finalTax == decimal("12889.5"))
        #expect(estimate.marginalRate == 22)
        #expect(!estimate.warnings.contains { $0.contains("not held") })
    }

    @Test("2027 US contribution limits and wage base")
    func usLimits2027() {
        let rules = USTaxRuleTable.rules(for: 2027)
        #expect(rules.contribution401kBase == 25_500)
        #expect(rules.contribution401kCatchUp == 8_500)
        #expect(rules.contribution401kCatchUpAge60To63 == 11_750)
        #expect(rules.contributionIRABase == 7_500)
        #expect(rules.contributionIRACatchUp == 1_100)
        #expect(rules.contributionHSAIndividual == 4_500)
        #expect(rules.contributionHSAFamily == 9_000)
        #expect(rules.socialSecurityWageBase == 192_300)
        #expect(rules.agedAdditionalStandardDeductionUnmarried == 2_100)
        #expect(rules.agedAdditionalStandardDeductionMarried == 1_700)
    }

    // MARK: - Canada

    private func caProfile(income: Decimal, province: CAProvince) -> TaxProfile {
        var advanced = TaxAdvancedInputs()
        advanced.caProvince = province
        return TaxProfile(
            country: .canada,
            annualIncome: income,
            financialYear: "2027",
            advancedInputs: advanced
        )
    }

    /// Ontario $58,000 in 2027. Chosen so no step lands on a half cent.
    ///   CPP 3,133.75 (5.75% of 54,500), 545.00 enhanced deducted, base 2,588.75
    ///   EI 951.20 (1.64%); taxable 57,455
    ///   Federal   8,043.70 - (16,879 + 2,588.75 + 951.20) x 14% = 8,043.70 - 2,858.65 = 5,185.05
    ///   Ontario   2,778.66 + 222.53 = 3,001.19 - (13,261 + 2,588.75 + 951.20) x 5.05% (848.45) = 2,152.74
    ///   Total     5,185.05 + 2,152.74 + 3,133.75 + 951.20 = 11,422.74
    @Test("2027 Canadian rates, the lower base CPP rate and Ontario's indexed table")
    func ontario2027() {
        let estimate = CATaxCalculator().calculate(profile: caProfile(income: 58_000, province: .ontario))
        #expect(estimate.ruleSetID == "CA_TY2027_ON")
        #expect(estimate.taxableIncome == 57_455)
        #expect(estimate.basicTax == decimal("8043.70"))
        #expect(estimate.rebate == decimal("2858.65"))
        #expect(estimate.surcharge == decimal("2152.74"))
        #expect(estimate.finalTax == decimal("11422.74"))
        #expect(estimate.supplementaryLines.first { $0.title.contains("CPP") }?.amount == decimal("3133.75"))
        #expect(!estimate.warnings.contains { $0.contains("not published") })
    }

    /// Revenu Québec had not published 2027 when this table was written, so
    /// Quebec repeats 2026 and the estimate says so. QPP and EI are CRA's 2027
    /// figures: EI at the Quebec rate is 1.29% of 58,000 = 748.20.
    @Test("Quebec 2027 is held at 2026 and the estimate says so")
    func quebecHeldOver2027() {
        let estimate = CATaxCalculator().calculate(profile: caProfile(income: 58_000, province: .quebec))
        #expect(estimate.ruleSetID == "CA_TY2027_QC")
        #expect(estimate.warnings.contains { $0.contains("not published") })
        #expect(estimate.supplementaryLines.first { $0.title.contains("EI") }?.amount == decimal("748.20"))
    }

    @Test("2027 CPP, QPP and EI maximums")
    func caPayroll2027() {
        let rules = CATaxRuleTable.rules(for: 2027)
        #expect(rules.cpp.maximumPensionableEarnings == 76_700)
        #expect(rules.cpp.additionalMaximumPensionableEarnings == 87_400)
        #expect(rules.cpp.ratePercent == decimal("5.75"))
        #expect(rules.qpp.ratePercent == decimal("6.30"))
        #expect(rules.ei.maximumInsurableEarnings == 70_800)
        #expect(rules.ei.quebecRatePercent == decimal("1.29"))
        #expect(rules.heldOverProvinces == [.quebec])
    }
}
