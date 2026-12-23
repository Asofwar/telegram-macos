#!/bin/bash
set -eo pipefail
cd "$(dirname "$0")"
swift --version
[ -e packages/Loom/Package.swift ] || git -c url."https://github.com/".insteadOf=git@github.com: submodule update --init --depth 1 -- packages/Loom
if [ ! -d submodules/telegram-ios/submodules/libphonenumber ]; then
  rm -rf submodules/telegram-ios
  git init -q submodules/telegram-ios
  (cd submodules/telegram-ios
   git remote add origin https://github.com/TelegramMessenger/Telegram-iOS.git
   git fetch -q --depth 1 --filter=blob:none origin 9dc6a9106a16162e6935e90f8ee39864e4bfd2b1
   git sparse-checkout set submodules/libphonenumber
   git checkout -q FETCH_HEAD)
fi
cd packages/DocumentXPC
swift build --build-system native --target DocumentXPC 2>&1 | tee ../../build.log | tail -40
echo "RESULT: DocumentXPC compiled"
tests=Tests/DocumentXPCTests
rm -rf Check && mkdir -p Check/XCTest Check/ImportCheck
cp $tests/DocumentImageImportTests.swift Check/ImportCheck/
{ echo 'import AppKit; import XCTest'; echo 'extension XCTestCase {'
  awk '/^    func makeTestPDF\(.*pages: Int/,/^    }$/' $tests/DocumentTestSupport.swift
  awk '/^    func makeTestImage\(/,/^    }$/' $tests/DocumentTestSupport.swift
  awk '/^    func awaitCallback<T>\(/,/^    }$/' $tests/DocumentTestSupport.swift
  echo '}'; } > Check/ImportCheck/Support.swift
cat > Check/XCTest/XCTest.swift <<'S'
import Foundation

public var failures = 0
public var assertions = 0
private let lock = NSLock()

public struct XCTUnwrapError: Error {}

public final class XCTestExpectation {
    public var expectedFulfillmentCount = 1
    public var isInverted = false
    let name: String
    private var count = 0
    init(_ name: String) { self.name = name }
    public func fulfill() { lock.lock(); count += 1; lock.unlock() }
    var fulfilled: Bool { lock.lock(); defer { lock.unlock() }; return count >= expectedFulfillmentCount }
    var overfulfilled: Bool { lock.lock(); defer { lock.unlock() }; return count > expectedFulfillmentCount }
}

open class XCTestCase {
    public init() {}
    public func expectation(description: String) -> XCTestExpectation { XCTestExpectation(description) }
    public func wait(for list: [XCTestExpectation], timeout: TimeInterval, line: UInt = #line) {
        let end = Date().addingTimeInterval(timeout), inverted = list.contains { $0.isInverted }
        while Date() < end, inverted || !list.allSatisfy({ $0.fulfilled }) {
            RunLoop.current.run(mode: .default, before: Date().addingTimeInterval(0.005))
        }
        for item in list { check(item.fulfilled != item.isInverted && !item.overfulfilled, "expectation \(item.name)", line) }
    }
}

private func check(_ passed: Bool, _ message: String, _ line: UInt) {
    lock.lock(); defer { lock.unlock() }
    assertions += 1
    if !passed { failures += 1; print("FAILED line \(line): \(message)") }
}

public func XCTFail(_ message: String = "XCTFail", line: UInt = #line) { check(false, message, line) }
public func XCTAssertTrue(_ value: Bool, line: UInt = #line) { check(value, "not true", line) }
public func XCTAssertFalse(_ value: Bool, line: UInt = #line) { check(!value, "not false", line) }
public func XCTAssertNil(_ value: Any?, line: UInt = #line) { check(value == nil, "not nil", line) }
public func XCTAssertNotNil(_ value: Any?, line: UInt = #line) { check(value != nil, "nil", line) }
public func XCTAssertEqual<T: Equatable>(_ a: T, _ b: T, line: UInt = #line) { check(a == b, "\(a) != \(b)", line) }
public func XCTUnwrap<T>(_ value: @autoclosure () throws -> T?, line: UInt = #line) throws -> T {
    guard let value = try value() else { check(false, "nil", line); throw XCTUnwrapError() }
    return value
}
S
{ echo 'import AppKit; import XCTest'
  echo '_ = NSApplication.shared; NSApp.setActivationPolicy(.accessory)'
  grep -oE 'func test[A-Za-z0-9_]+\(\)( throws)?' $tests/DocumentImageImportTests.swift | sed -E 's/func ([A-Za-z0-9_]+).*/\1/' | while read -r name; do
    echo "print(\"$name\"); do { try DocumentImageImportTests().$name() } catch { XCTFail(\"\\(error)\") }"
  done
  echo 'print("\(assertions) assertions, \(failures) failures"); exit(failures == 0 ? 0 : 1)'
} > Check/ImportCheck/main.swift
grep -q ImportCheck Package.swift || perl -0pi -e 's|(        \.testTarget\(name: "DocumentRecordsTests")|        .target(name: "XCTest", path: "Check/XCTest"),
        .executableTarget(name: "ImportCheck", dependencies: ["XCTest", "DocumentXPC", "DocumentRecords"], path: "Check/ImportCheck"),\n$1|' Package.swift
swift build --build-system native --product ImportCheck 2>&1 | tee ../../tests-build.log | tail -40
.build/debug/ImportCheck
echo "RESULT: DocumentImageImportTests passed"
