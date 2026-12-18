#if DEBUG
import Foundation

/// Store-gallery only. Under `--uitesting`, "Choose File" in statement import
/// reads the statement the UI test passes in its launch environment instead of
/// opening the document picker, which a UI test cannot drive reliably. The file
/// still goes through the same `loadCSV` path a picked file does. Compiled out of
/// Release builds, so the shipping app has no way to skip the picker.
enum UITestImportFixture {
    static var current: (data: Data, fileName: String)? {
        let info = ProcessInfo.processInfo
        guard info.arguments.contains("--uitesting"),
              let encoded = info.environment["UITEST_IMPORT_FIXTURE_BASE64"],
              let data = Data(base64Encoded: encoded) else { return nil }
        return (data, info.environment["UITEST_IMPORT_FIXTURE_NAME"] ?? "statement.csv")
    }
}
#endif
