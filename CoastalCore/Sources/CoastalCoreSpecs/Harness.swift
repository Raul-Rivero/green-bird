import Foundation

/// Minimal assertion harness so specs run via `swift run` under Command Line
/// Tools (no XCTest). Records failures and reports a non-zero exit code.
final class Harness {
    private(set) var passed = 0
    private(set) var failures: [String] = []

    func expect(_ condition: Bool, _ message: String,
                file: StaticString = #file, line: UInt = #line) {
        if condition {
            passed += 1
        } else {
            failures.append("FAIL [\(short(file)):\(line)]: \(message)")
        }
    }

    func equal<T: Equatable>(_ actual: T, _ expected: T, _ message: String,
                             file: StaticString = #file, line: UInt = #line) {
        if actual == expected {
            passed += 1
        } else {
            failures.append("FAIL [\(short(file)):\(line)]: \(message) — got \(actual), expected \(expected)")
        }
    }

    func notNil<T>(_ value: T?, _ message: String,
                   file: StaticString = #file, line: UInt = #line) {
        expect(value != nil, message, file: file, line: line)
    }

    func isNil<T>(_ value: T?, _ message: String,
                  file: StaticString = #file, line: UInt = #line) {
        expect(value == nil, message, file: file, line: line)
    }

    /// Prints a summary and returns the process exit code.
    func summarize() -> Int32 {
        if failures.isEmpty {
            print("✅ All specs passed (\(passed) checks)")
            return 0
        }
        print("❌ \(failures.count) failure(s), \(passed) passed:")
        for f in failures { print("  \(f)") }
        return 1
    }

    private func short(_ file: StaticString) -> String {
        URL(fileURLWithPath: "\(file)").lastPathComponent
    }
}
