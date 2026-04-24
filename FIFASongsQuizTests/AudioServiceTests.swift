import XCTest
@testable import FIFASongsQuiz

@MainActor final class AudioServiceTests: XCTestCase {

    func testInitialStateIsIdle() {
        let service = AudioService()
        XCTAssertEqual(service.playbackState, .idle)
    }

    func testStopFromIdleRemainsIdle() {
        let service = AudioService()
        service.stop()
        XCTAssertEqual(service.playbackState, .idle)
    }

    func testPauseFromIdleRemainsIdle() {
        let service = AudioService()
        service.pause()
        XCTAssertEqual(service.playbackState, .idle)
    }
}
