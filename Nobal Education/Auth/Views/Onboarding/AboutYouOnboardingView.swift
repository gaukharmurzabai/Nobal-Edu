import SwiftUI

struct AboutYouOnboardingView: View {
    @EnvironmentObject private var auth: AuthStore

    let step: Int
    let totalSteps: Int
    let onBack: () -> Void
    let onFinish: () -> Void

    @State private var firstName = ""
    @State private var lastName = ""
    @State private var dateOfBirth = Date()
    @State private var showDatePicker = false
    @State private var gpaText = ""
    @State private var testScoresText = ""
    @State private var isSubmitting = false

    private let dobFormatter: DateFormatter = {
        let f = DateFormatter()
        f.calendar = Calendar(identifier: .gregorian)
        f.locale = Locale(identifier: "ru_RU")
        f.dateFormat = "d MMMM yyyy"
        return f
    }()

    var body: some View {
        VStack(spacing: 0) {
            ProgressHeader(step: step, totalSteps: totalSteps, onBack: onBack)

            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    Text("Расскажите немного о себе")
                        .font(.system(size: 26, weight: .semibold))
                        .foregroundColor(DS.ColorToken.textPrimary)
                        .padding(.top, 20)

                    Text("Нужны ещё несколько данных, чтобы персонализировать ваш путь поступления.")
                        .font(.system(size: 14, weight: .regular))
                        .foregroundColor(DS.ColorToken.textSecondary)
                        .padding(.top, 10)

                    VStack(spacing: 18) {
                        AuthField(title: "Имя", text: $firstName)
                        AuthField(title: "Фамилия", text: $lastName)

                        dateOfBirthField

                        AuthField(title: "Средний балл (GPA)", text: $gpaText)
                            .keyboardType(.decimalPad)

                        AuthField(title: "Баллы SAT / IELTS", text: $testScoresText)
                    }
                    .padding(.top, 28)

                    HStack(spacing: 8) {
                        Image(systemName: "lock")
                            .font(.system(size: 12))
                            .foregroundColor(.black.opacity(0.4))
                        Text("Ваши данные защищены шифрованием.")
                            .font(.system(size: 12, weight: .regular))
                            .foregroundColor(.black.opacity(0.45))
                    }
                    .padding(.top, 24)

                    Button {
                        Task { await submit() }
                    } label: {
                        Group {
                            if isSubmitting {
                                ProgressView()
                                    .tint(.white)
                            } else {
                                Text("Отправить")
                            }
                        }
                    }
                    .buttonStyle(PrimaryButtonStyle())
                    .disabled(isSubmitting || !isFormValid)
                    .opacity((isSubmitting || !isFormValid) ? 0.6 : 1)
                    .padding(.top, 20)
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 28)
            }
        }
        .background(DS.ColorToken.surface)
        .navigationBarHidden(true)
    }

    private var dateOfBirthField: some View {
        VStack(spacing: 6) {
            Button {
                showDatePicker.toggle()
            } label: {
                HStack {
                    if firstName.isEmpty && lastName.isEmpty && !showDatePicker {
                        Text("Дата рождения")
                            .foregroundColor(DS.ColorToken.textSecondary)
                    }
                    Text(dobFormatter.string(from: dateOfBirth))
                        .foregroundColor(DS.ColorToken.textPrimary)
                    Spacer()
                }
                .padding(.horizontal, 2)
                .padding(.vertical, 10)
            }
            .buttonStyle(.plain)

            if showDatePicker {
                DatePicker(
                    "",
                    selection: $dateOfBirth,
                    displayedComponents: .date
                )
                .datePickerStyle(.wheel)
                .labelsHidden()
            }

            Rectangle()
                .fill(DS.ColorToken.separator)
                .frame(height: 1)
        }
    }

    private var isFormValid: Bool {
        !firstName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            && !lastName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    private func submit() async {
        guard !isSubmitting else { return }
        isSubmitting = true
        defer { isSubmitting = false }

        let (sat, ielts) = parseTestScores(testScoresText)
        let gpa = Double(gpaText.replacingOccurrences(of: ",", with: "."))

        let ok: Bool
        if auth.hasPendingRegistration {
            ok = await auth.completeRegistration(
                firstName: firstName,
                lastName: lastName,
                gpa: gpa,
                satScore: sat,
                ieltsScore: ielts
            )
        } else {
            ok = await auth.saveOnboardingProfile(
                firstName: firstName,
                lastName: lastName,
                gpa: gpa,
                satScore: sat,
                ieltsScore: ielts
            )
        }
        if ok { onFinish() }
    }

    private func parseTestScores(_ raw: String) -> (sat: Int?, ielts: Double?) {
        let parts = raw.split(separator: "/").map {
            $0.trimmingCharacters(in: .whitespacesAndNewlines)
        }
        guard !parts.isEmpty else { return (nil, nil) }
        let sat = parts.count > 0 ? Int(parts[0]) : nil
        let ielts = parts.count > 1 ? Double(parts[1].replacingOccurrences(of: ",", with: ".")) : nil
        return (sat, ielts)
    }
}

#Preview {
    AboutYouOnboardingView(step: 4, totalSteps: 4, onBack: {}, onFinish: {})
        .environmentObject(AuthStore())
}
