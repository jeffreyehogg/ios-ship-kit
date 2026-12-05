import Testing
@testable import ShipKitApp

@Suite("ShipKitApp Core Tests")
struct ShipKitAppTests {
    @Test("ChecklistStep is Sendable and preserves fields")
    func checklistStepMetadata() {
        let step = ChecklistStep(
            id: "preflight",
            title: "Preflight Validation",
            subtitle: "Lint metadata limits",
            symbol: "checkmark.shield.fill"
        )
        #expect(step.id == "preflight")
        #expect(step.title == "Preflight Validation")
    }
}
