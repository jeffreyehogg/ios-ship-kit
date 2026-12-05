import SwiftUI

struct ChecklistStep: Identifiable, Sendable {
    let id: String
    let title: String
    let subtitle: String
    let symbol: String
}

struct ContentView: View {
    @State private var completedIDs: Set<String> = ["xcodegen"]

    private let steps: [ChecklistStep] = [
        ChecklistStep(
            id: "xcodegen",
            title: "Declarative XcodeGen",
            subtitle: "AI-safe project.yml with Swift 6 strict concurrency",
            symbol: "hammer.fill"
        ),
        ChecklistStep(
            id: "preflight",
            title: "Preflight Validation",
            subtitle: "Lint metadata limits, Guideline 2.3.7, and RGB assets",
            symbol: "checkmark.shield.fill"
        ),
        ChecklistStep(
            id: "screenshots",
            title: "Automated Screenshots",
            subtitle: "Clean 9:41 captures + native CoreGraphics framing",
            symbol: "camera.viewfinder"
        ),
        ChecklistStep(
            id: "ship",
            title: "Xcode Cloud & ASC API",
            subtitle: "Push to main, sync copy, and submit with confidence",
            symbol: "paperplane.fill"
        ),
    ]

    var body: some View {
        NavigationStack {
            List {
                Section {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Ready to Ship")
                            .font(.largeTitle.bold())
                        Text("Replace this starter screen with your app. Keep APP_STORE.md and AGENTS.md in sync as you build.")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                    .padding(.vertical, 6)
                }

                Section("Release Pipeline") {
                    ForEach(steps) { step in
                        Button {
                            toggle(step.id)
                        } label: {
                            HStack(spacing: 12) {
                                Image(systemName: step.symbol)
                                    .font(.title3)
                                    .foregroundStyle(completedIDs.contains(step.id) ? .green : .accentColor)
                                    .frame(width: 28)

                                VStack(alignment: .leading, spacing: 2) {
                                    Text(step.title)
                                        .font(.headline)
                                        .foregroundStyle(.primary)
                                    Text(step.subtitle)
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }

                                Spacer()

                                Image(systemName: completedIDs.contains(step.id) ? "checkmark.circle.fill" : "circle")
                                    .foregroundStyle(completedIDs.contains(step.id) ? .green : .secondary)
                            }
                            .padding(.vertical, 4)
                        }
                        .accessibilityIdentifier("step_\(step.id)")
                    }
                }
            }
            .navigationTitle("ShipKit")
        }
    }

    private func toggle(_ id: String) {
        if completedIDs.contains(id) {
            completedIDs.remove(id)
        } else {
            completedIDs.insert(id)
        }
    }
}

#Preview {
    ContentView()
}
