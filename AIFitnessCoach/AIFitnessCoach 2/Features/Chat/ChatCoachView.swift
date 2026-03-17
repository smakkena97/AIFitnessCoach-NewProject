import SwiftUI
import SwiftData

struct ChatCoachView: View {
    let profile: UserProfile
    @Environment(\.modelContext) private var modelContext

    @State private var userInput: String = ""
    @State private var messages: [String] = [
        "Coach: Hi \(Date().formatted(date: .omitted, time: .shortened))! Tell me any workout or meal changes you want.",
        "Coach policy: \(ChatPolicy.systemInstruction)"
    ]

    var body: some View {
        NavigationStack {
            VStack {
                List(messages, id: \.self) { message in
                    Text(message)
                }

                HStack {
                    TextField("Ask about meals, workouts, restrictions...", text: $userInput)
                        .textFieldStyle(.roundedBorder)
                    Button("Send") {
                        send()
                    }
                    .buttonStyle(.borderedProminent)
                    .disabled(userInput.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
                .padding()
            }
            .navigationTitle("AI Coach")
        }
    }

    private func send() {
        let trimmed = userInput.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }

        messages.append("You: \(trimmed)")
        userInput = ""

        if trimmed.lowercased().contains("no meat") &&
            (trimmed.lowercased().contains("thursday") || trimmed.lowercased().contains("friday")) {
            let rule = UserConstraint(
                type: .religious,
                title: "No meat days",
                details: "No meat on Thursday and Friday",
                weekdays: [.thursday, .friday],
                isHardConstraint: true
            )
            modelContext.insert(rule)
            try? modelContext.save()
            messages.append("Coach: Added a hard meal rule: no meat on Thursday and Friday. I will apply this in meal planning.")
            return
        }

        messages.append("Coach: I can update your meal/workout plan. Tell me allergies, religious restrictions, dislikes, or time limits and I will apply them.")
    }
}
