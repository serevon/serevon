import Testing
@testable import SEREVONCore

@Test func versionFallsBackOutsideABundle() {
    #expect(AppVersion.current == "0.0.0-dev")
}
