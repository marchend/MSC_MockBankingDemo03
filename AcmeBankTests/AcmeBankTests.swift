import XCTest

/// Bootstrap proof-of-life: confirms the XCTest runner is wired up and
/// the test target compiles. Real behaviour tests belong in feature
/// stories — they use @testable import AcmeBank and inject mock
/// repositories via constructor injection.
final class AcmeBankTests: XCTestCase {
    func test_bootstrapSmokeTest() {
        XCTAssertEqual(1 + 1, 2, "Basic arithmetic works — test runner is operational")
    }
}
