import XCTest
@testable import SetShot

final class SchedulerManagerTests: XCTestCase {
    func testAFolderTheUserOwnsHasNoOtherOwner() {
        XCTAssertNil(SchedulerManager.otherOwner(of: FileManager.default.temporaryDirectory))
    }

    func testAFolderOwnedBySomeoneElseNamesTheOwner() {
        // /usr belongs to root, the owner a stray installer left on one tester's LaunchAgents.
        XCTAssertEqual(SchedulerManager.otherOwner(of: URL(fileURLWithPath: "/usr")), "root")
    }

    func testTheOwnerErrorGivesTheFixingCommand() {
        let message = SchedulerManager.SchedulerError.folderOwnedByOther(owner: "root").errorDescription ?? ""
        XCTAssertTrue(message.contains("belongs to root"))
        XCTAssertTrue(message.contains("sudo chown \(NSUserName()) ~/Library/LaunchAgents"))
    }
}
