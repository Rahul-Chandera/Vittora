.PHONY: help build-ios build-macos build-visionos build-for-testing test test-unit test-ios-ui test-ios-ui-core test-ios-ui-audit test-ios-ui-onboarding test-tax test-sync test-data test-recurring ci-clean

SCHEME := Vittora
CONFIG := Debug
TEST_DERIVED := .build-ci

# One derived-data tree for all three test targets. They run serially (`make test`
# and CI's matrix legs are one target per runner), and the scheme builds the same
# 10-target graph for each, so separate trees meant compiling the identical 983
# files three times — about 14 minutes per CI run.
TEST_DD := $(TEST_DERIVED)/DerivedData

# Override in CI after Scripts/ci/resolve-ios-simulator-destination.sh
IOS_SIM_DEST ?= platform=iOS Simulator,name=iPhone 17

# Ad-hoc signing for Simulator installs (no Apple ID secret on CI). The Simulator has
# no device Secure Enclave; real SE encryption paths remain manual/device-gated (L5).
IOS_TEST_SIGN_FLAGS := CODE_SIGNING_ALLOWED=YES CODE_SIGN_IDENTITY=-

# Serial testing on CI avoids parallel simulator clone instability.
ifeq ($(GITHUB_ACTIONS),true)
IOS_CI_SERIAL_FLAGS := -parallel-testing-enabled NO -maximum-parallel-testing-workers 1
else
IOS_CI_SERIAL_FLAGS :=
endif

# CI sets PREBUILT_TESTS=1 after unpacking the products from the
# `build-for-testing` job. The three test targets then run the identical test
# selection against those products instead of compiling their own copy. Unset
# locally, so `make test` builds and tests in one step exactly as before.
PREBUILT_TESTS ?=
ifeq ($(PREBUILT_TESTS),)
XC_TEST_INPUT := -scheme $(SCHEME) -configuration $(CONFIG) -derivedDataPath $(TEST_DD) $(IOS_TEST_SIGN_FLAGS)
XC_TEST_ACTION := test
else
# Recursive `=`: the glob has to run when the recipe does, after CI untars the
# products. The filename embeds the SDK version and archs, so it cannot be spelled out.
XC_TEST_INPUT = -xctestrun $(firstword $(wildcard $(TEST_DD)/Build/Products/*.xctestrun))
XC_TEST_ACTION := test-without-building
endif

help:
	@echo "Vittora developer commands"
	@echo ""
	@echo "  make build-ios        Compile iOS target (no signing)"
	@echo "  make build-macos      Compile macOS target (no signing)"
	@echo "  make test             Run unit + UI tests on iOS Simulator (CI default)"
	@echo "  make build-for-testing  Compile the simulator test bundle only (CI shares it across jobs)"
	@echo "  make test-unit        Run VittoraTests on iOS Simulator"
	@echo "  make test-ios-ui      Run VittoraUITests on iOS Simulator (core suite, then onboarding)"
	@echo "  make test-ios-ui-onboarding  Run OnboardingFlowUITests only (second pass in CI gate)"
	@echo "  make test-tax         Run US tax calculator tests (macOS host; needs macOS 26+)"
	@echo "  make test-sync        Run sync conflict tests (macOS host; needs macOS 26+)"
	@echo "  make test-data        Run data/document repository tests (macOS host; needs macOS 26+)"
	@echo "  make test-recurring   Run recurring use case tests (macOS host; needs macOS 26+)"
	@echo "  make ci-clean         Remove CI test result bundles"
	@echo ""
	@echo "Note: make test runs on the iOS Simulator so GitHub macos-15 runners can execute"
	@echo "      against iOS 26.x. macOS-host-specific tests (#if os(macOS)) need a self-hosted"
	@echo "      macOS 26 runner or Xcode Cloud for full macOS coverage."

build-ios:
	xcodebuild \
		-scheme $(SCHEME) \
		-configuration $(CONFIG) \
		-destination 'generic/platform=iOS' \
		-derivedDataPath .build-ios \
		build CODE_SIGNING_ALLOWED=NO

build-visionos:
	xcodebuild \
		-scheme $(SCHEME) \
		-configuration $(CONFIG) \
		-destination 'generic/platform=visionOS' \
		-derivedDataPath .build-visionos \
		build CODE_SIGNING_ALLOWED=NO

build-macos:
	xcodebuild \
		-scheme $(SCHEME) \
		-configuration $(CONFIG) \
		-destination 'platform=macOS' \
		-derivedDataPath .build-macos \
		build CODE_SIGNING_ALLOWED=NO

ci-clean:
	rm -rf $(TEST_DERIVED)

# Compile the simulator test bundle once per CI run. Each matrix leg then only
# installs and runs it — measured at 8.7-12.1 min of duplicated compile per leg.
# ARCHS=arm64: every macos-15 runner is arm64, and the simulator executes the
# arm64 slice, so the x86_64 slice was compiled and shipped but never run.
build-for-testing:
	@mkdir -p $(TEST_DERIVED)
	xcodebuild \
		-scheme $(SCHEME) \
		-configuration $(CONFIG) \
		-destination 'generic/platform=iOS Simulator' \
		-derivedDataPath $(TEST_DD) \
		ARCHS=arm64 ONLY_ACTIVE_ARCH=NO \
		$(IOS_TEST_SIGN_FLAGS) \
		build-for-testing

test: ci-clean test-unit test-ios-ui

test-unit:
	@mkdir -p $(TEST_DERIVED)
	@rm -rf '$(TEST_DERIVED)/Test-Unit.xcresult'
	xcodebuild \
		$(XC_TEST_INPUT) \
		-destination '$(IOS_SIM_DEST)' \
		-resultBundlePath '$(TEST_DERIVED)/Test-Unit.xcresult' \
		-only-testing:VittoraTests \
		-skip-testing:VittoraTests/ModelContainerOnDiskTests \
		$(IOS_CI_SERIAL_FLAGS) \
		$(XC_TEST_ACTION)

test-ios-ui: test-ios-ui-core test-ios-ui-audit test-ios-ui-onboarding

# The 18 accessibility audits are split out of this leg, not merely tidied into
# their own name. performAccessibilityAudit samples every element on screen and
# is by far the most expensive thing in the suite; sharing a runner with 58 other
# UI tests is what produced "Audit failed to complete in time" — XCTest's own
# audit timeout, which reports nothing about the screen under test. Two legs also
# run in parallel where one ran serially, so wall-clock drops rather than doubles.
test-ios-ui-core:
	@mkdir -p $(TEST_DERIVED)
	@rm -rf '$(TEST_DERIVED)/Test-iOS-UI.xcresult'
	xcodebuild \
		$(XC_TEST_INPUT) \
		-destination '$(IOS_SIM_DEST)' \
		-resultBundlePath '$(TEST_DERIVED)/Test-iOS-UI.xcresult' \
		-only-testing:VittoraUITests \
		-skip-testing:VittoraUITests/OnboardingFlowUITests \
		-skip-testing:VittoraUITests/AccessibilityAuditUITests \
		$(IOS_CI_SERIAL_FLAGS) \
		$(XC_TEST_ACTION)

test-ios-ui-audit:
	@mkdir -p $(TEST_DERIVED)
	@rm -rf '$(TEST_DERIVED)/Test-iOS-UI-Audit.xcresult'
	xcodebuild \
		$(XC_TEST_INPUT) \
		-destination '$(IOS_SIM_DEST)' \
		-resultBundlePath '$(TEST_DERIVED)/Test-iOS-UI-Audit.xcresult' \
		-only-testing:VittoraUITests/AccessibilityAuditUITests \
		$(IOS_CI_SERIAL_FLAGS) \
		$(XC_TEST_ACTION)

test-ios-ui-onboarding:
	@mkdir -p $(TEST_DERIVED)
	@rm -rf '$(TEST_DERIVED)/Test-iOS-UI-Onboarding.xcresult'
	xcodebuild \
		$(XC_TEST_INPUT) \
		-destination '$(IOS_SIM_DEST)' \
		-resultBundlePath '$(TEST_DERIVED)/Test-iOS-UI-Onboarding.xcresult' \
		-only-testing:VittoraUITests/OnboardingFlowUITests \
		$(IOS_CI_SERIAL_FLAGS) \
		$(XC_TEST_ACTION)

test-tax:
	xcodebuild \
		-scheme $(SCHEME) \
		-configuration $(CONFIG) \
		-destination 'platform=macOS' \
		-derivedDataPath .build \
		-only-testing:VittoraTests/TaxUseCaseTests \
		-only-testing:VittoraTests/TaxCalculatorRegressionTests \
		-only-testing:VittoraTests/TaxReviewRegressionTests \
		-only-testing:VittoraTests/TaxRuleTableGoldenTests \
		-only-testing:VittoraTests/TaxRuleTableLookupTests \
		-only-testing:VittoraTests/UKTaxCalculatorTests \
		-only-testing:VittoraTests/AUTaxCalculatorTests \
		-only-testing:VittoraTests/CATaxCalculatorTests \
		-only-testing:VittoraTests/USPreTaxContributionTests \
		-only-testing:VittoraTests/USContributionScenarioTests \
		-only-testing:VittoraTests/SavingsAllocationAndUSHeadroomTests \
		-only-testing:VittoraTests/TaxEffectiveRateContractTests \
		-only-testing:VittoraTests/EstimateTaxSavingUseCaseTests \
		-only-testing:VittoraTests/India80CProjectionTests \
		-only-testing:VittoraTests/IndiaSectionDeductionEngineTests \
		-only-testing:VittoraTests/IndiaComplianceTipsTests \
		-only-testing:VittoraTests/TaxProfileFormViewModelTests \
		-only-testing:VittoraTests/TaxEstimateViewModelTests \
		test

test-sync:
	xcodebuild \
		-scheme $(SCHEME) \
		-configuration $(CONFIG) \
		-destination 'platform=macOS' \
		-derivedDataPath .build \
		-only-testing:VittoraTests/SyncConflictHandlerTests \
		-only-testing:VittoraTests/ReconcileAccountBalanceUseCaseTests \
		-only-testing:VittoraTests/SyncIntegrityValidatorTests \
		-only-testing:VittoraTests/CloudKitSyncMonitorMessageTests \
		test

test-data:
	@# Dedicated derived-data dir: concurrent xcodebuild jobs sharing .build cause on-disk store races.
	xcodebuild \
		-scheme $(SCHEME) \
		-configuration $(CONFIG) \
		-destination 'platform=macOS' \
		-derivedDataPath .build-test-data \
		-only-testing:VittoraTests/DataManagementServiceTests \
		-only-testing:VittoraTests/ModelContainerConfigTests \
		-only-testing:VittoraTests/ModelContainerOnDiskTests \
		-only-testing:VittoraTests/SwiftDataDocumentRepositoryTests \
		-parallel-testing-enabled NO \
		-maximum-parallel-testing-workers 1 \
		test

test-recurring:
	xcodebuild \
		-scheme $(SCHEME) \
		-configuration $(CONFIG) \
		-destination 'platform=macOS' \
		-derivedDataPath .build \
		-only-testing:VittoraTests/RecurringUseCaseTests \
		test
