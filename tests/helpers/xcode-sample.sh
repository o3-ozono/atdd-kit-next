# Helpers for the tests that run the tests of a small Swift package with Xcode.

# have_xcode: succeed when the command xcodebuild of Xcode works. The command
# line tools alone also have an xcodebuild, and that one only prints an error.
have_xcode() { xcodebuild -version >/dev/null 2>&1; }

# xcode_sample <folder>: write the package Sample into the folder. It has tests
# of XCTest and of Swift Testing that pass, fail, are skipped, or are expected
# to fail. It needs no simulator, because it also builds for macOS.
xcode_sample() {
  mkdir -p "$1/Sources/Sample" "$1/Tests/SampleTests" "$1/Tests/OtherTests"
  cat > "$1/Package.swift" <<'SWIFT'
// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "Sample",
    products: [.library(name: "Sample", targets: ["Sample"])],
    targets: [
        .target(name: "Sample"),
        .testTarget(name: "SampleTests", dependencies: ["Sample"]),
        .testTarget(name: "OtherTests", dependencies: ["Sample"]),
    ]
)
SWIFT
  cat > "$1/Sources/Sample/Sample.swift" <<'SWIFT'
public func plus(_ a: Int, _ b: Int) -> Int { a + b }
SWIFT
  cat > "$1/Tests/SampleTests/OldTests.swift" <<'SWIFT'
import XCTest
@testable import Sample

final class OldTests: XCTestCase {
    func testPlus() { XCTAssertEqual(plus(1, 2), 3) }
    func testFails() { XCTAssertEqual(plus(1, 2), 4) }
    func testSkips() throws { throw XCTSkip("not here") }
    func testExpected() { XCTExpectFailure("known"); XCTFail("not yet") }
}
SWIFT
  cat > "$1/Tests/SampleTests/NewTests.swift" <<'SWIFT'
import Testing
@testable import Sample

@Suite struct NewSuite {
    @Test func sums() { #expect(plus(1, 2) == 3) }
    @Test(arguments: [1, 2]) func many(_ n: Int) { #expect(plus(n, 0) == n) }
    @Test(.disabled("off")) func off() {}
    @Test func 足し算() { #expect(plus(2, 2) == 4) }
    @Suite struct Inner { @Test func deep() { #expect(plus(0, 0) == 0) } }
}
SWIFT
  cat > "$1/Tests/OtherTests/MoreTests.swift" <<'SWIFT'
import XCTest
@testable import Sample

final class MoreTests: XCTestCase {
    func testMore() { XCTAssertEqual(plus(3, 3), 6) }
}
SWIFT
}

# break_sample <folder>: add a test file that does not compile.
break_sample() {
  printf 'func broken() { let x: Int = "a" }\n' > "$1/Tests/OtherTests/Broken.swift"
}
