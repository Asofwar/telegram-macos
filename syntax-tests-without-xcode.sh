#!/bin/bash
set -eo pipefail
cd "$(dirname "$0")/packages/RichTextEditorViews"
tests=Tests/RichTextEditorViewsTests
rm -rf Check && mkdir -p Check/XCTest Check/SyntaxCheck
cp $tests/SyntaxHighlightTests.swift $tests/Support/CanvasTestHelpers.swift Check/SyntaxCheck/
cat > Check/XCTest/XCTest.swift <<'S'
import Foundation

public var failures = 0
public var assertions = 0

open class XCTestCase {
    public init() {}
    open func setUp() {}
}

private func check(_ passed: Bool, _ message: String, _ line: UInt) {
    assertions += 1
    if !passed { failures += 1; print("FAILED line \(line): \(message)") }
}

public func XCTFail(_ message: String = "XCTFail", line: UInt = #line) { check(false, message, line) }
public func XCTAssertTrue(_ value: Bool, line: UInt = #line) { check(value, "not true", line) }
public func XCTAssertFalse(_ value: Bool, line: UInt = #line) { check(!value, "not false", line) }
public func XCTAssertEqual<T: Equatable>(_ a: T, _ b: T, line: UInt = #line) { check(a == b, "\(a) != \(b)", line) }
public func XCTAssertNotEqual<T: Equatable>(_ a: T, _ b: T, line: UInt = #line) { check(a != b, "\(a) == \(b)", line) }
public func XCTAssertGreaterThan<T: Comparable>(_ a: T, _ b: T, line: UInt = #line) { check(a > b, "\(a) <= \(b)", line) }
S
{
  echo 'import AppKit; import XCTest'
  echo 'guard #available(macOS 12, *) else { exit(2) }'
  echo '_ = NSApplication.shared; NSApp.setActivationPolicy(.accessory)'
  grep -oE 'func test_[A-Za-z0-9_]+' $tests/SyntaxHighlightTests.swift | sed 's/func //' | while read -r name; do
    echo "print(\"$name\"); SyntaxHighlightTests().$name()"
  done
  echo 'print("\(assertions) assertions, \(failures) failures"); exit(failures == 0 ? 0 : 1)'
} > Check/SyntaxCheck/main.swift
grep -q SyntaxCheck Package.swift || perl -0pi -e 's|(        \.testTarget\(\n            name: "RichTextEditorViewsTests")|        .target(name: "XCTest", path: "Check/XCTest"),
        .executableTarget(name: "SyntaxCheck", dependencies: [
            "XCTest", "RichTextEditorViews",
            .product(name: "PlatformMac", package: "PlatformMac"), .product(name: "PlatformServices", package: "PlatformServices"),
            .product(name: "LoomUI", package: "Loom"), .product(name: "LoomCore", package: "Loom"),
            .product(name: "RichTextEditorCore", package: "RichTextEditor"),
        ], path: "Check/SyntaxCheck"),\n$1|' Package.swift
swift build --build-system native --product SyntaxCheck 2>&1 | tail -30
.build/debug/SyntaxCheck
