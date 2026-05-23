import SwiftData
import SwiftUI

/// Форма «Создать задание» по макету.
struct CreateCalendarTaskView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @EnvironmentObject private var auth: AuthStore
    @EnvironmentObject private var mainDashboard: MainDashboardStore

    let date: Date

    @State private var kind: CalendarTaskKind = .deadline
    @State private var isSubmitting = false
    @State private var submitError: String?
    @State private var importance: CalendarTaskImportance = .high
    @State private var reminderEnabled = true
    @State private var reminderMinutesBefore = 15
    @State private var scheduledDate: Date
    @State private var startTime: Date
    @State private var endTime: Date
    @State private var location = ""
    @State private var notes = ""

    init(date: Date) {
        self.date = date
        let day = AppCalendar.startOfDay(date)
        _scheduledDate = State(initialValue: day)
        var start = day
        if let at1030 = AppCalendar.ru.date(bySettingHour: 10, minute: 30, second: 0, of: day) {
            start = at1030
        }
        _startTime = State(initialValue: start)
        _endTime = State(initialValue: AppCalendar.ru.date(byAdding: .hour, value: 1, to: start) ?? start)
    }

    private var trimmedLocation: String {
        location.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 22) {
                kindSection
                importanceReminderRow
                dateTimeSection
                locationSection
                notesSection

                if let submitError {
                    Text(submitError)
                        .font(.system(size: 13, weight: .medium))
                        .foregroundStyle(Color.orange)
                }

                Button(action: createTask) {
                    Text(isSubmitting ? "Сохранение…" : (kind == .deadline ? "Создать дедлайн" : "Создать задание"))
                }
                .buttonStyle(PrimaryButtonStyle())
                .disabled(isSubmitting)
                .opacity(isSubmitting ? 0.7 : 1)
                .padding(.top, 8)
            }
            .padding(.horizontal, 20)
            .padding(.top, 12)
            .padding(.bottom, 32)
        }
        .scrollIndicators(.hidden)
        .background(DS.ColorToken.groupedCanvas.ignoresSafeArea())
        .navigationTitle("Новое")
        .navigationBarTitleDisplayMode(.inline)
        .navigationIconOnlyBack()
    }

    // MARK: - Sections

    private var kindSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            sectionCaption("ТИП ЗАДАЧИ")
            HStack(spacing: 10) {
                ForEach(CalendarTaskKind.allCases, id: \.self) { item in
                    kindChip(item)
                }
            }
        }
    }

    private func kindChip(_ item: CalendarTaskKind) -> some View {
        let selected = kind == item
        return Button {
            kind = item
        } label: {
            HStack(spacing: 8) {
                Image(systemName: item.icon)
                    .font(.system(size: 16, weight: .medium))
                Text(item.title)
                    .font(.system(size: 15, weight: .semibold))
            }
            .foregroundStyle(selected ? DS.ColorToken.primaryBlue : DS.ColorToken.textSecondary)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 14)
            .background(selected ? DS.ColorToken.primaryBlue.opacity(0.12) : DS.ColorToken.cardBackground)
            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .stroke(selected ? DS.ColorToken.primaryBlue.opacity(0.35) : Color.black.opacity(0.08), lineWidth: 1)
            )
        }
        .buttonStyle(.plain)
    }

    private var importanceReminderRow: some View {
        HStack(alignment: .top, spacing: 12) {
            importanceCard
                .frame(maxWidth: .infinity)
            reminderCard
                .frame(maxWidth: .infinity)
        }
    }

    private var importanceCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            sectionCaption("ВАЖНОСТЬ")
            ForEach(CalendarTaskImportance.allCases, id: \.self) { level in
                Button {
                    importance = level
                } label: {
                    HStack(spacing: 10) {
                        Circle()
                            .fill(level == .high ? Color.red : Color.yellow)
                            .frame(width: 10, height: 10)
                        Text(level.title)
                            .font(.system(size: 15, weight: .medium))
                            .foregroundStyle(DS.ColorToken.textPrimary)
                        Spacer()
                        if importance == level {
                            Image(systemName: "checkmark")
                                .font(.system(size: 12, weight: .bold))
                                .foregroundStyle(DS.ColorToken.primaryBlue)
                        }
                    }
                }
                .buttonStyle(.plain)
            }
        }
        .padding(14)
        .background(DS.ColorToken.cardBackground)
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
    }

    private var reminderCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                sectionCaption("НАПОМНИТЬ")
                Spacer()
                Toggle("", isOn: $reminderEnabled)
                    .labelsHidden()
                    .tint(Color.green)
            }
            Text(reminderEnabled ? CalendarCopy.reminderMinutes(reminderMinutesBefore) : "Выкл.")
                .font(.system(size: 22, weight: .semibold))
                .foregroundStyle(reminderEnabled ? DS.ColorToken.primaryBlue : DS.ColorToken.textSecondary)
        }
        .padding(14)
        .background(DS.ColorToken.cardBackground)
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
    }

    private var dateTimeSection: some View {
        VStack(spacing: 0) {
            pickerRow(icon: "calendar", title: "ДАТА") {
                DatePicker(
                    "",
                    selection: $scheduledDate,
                    displayedComponents: .date
                )
                .labelsHidden()
                .datePickerStyle(.compact)
                .tint(DS.ColorToken.primaryBlue)
            }
            Divider().padding(.leading, 52)
            pickerRow(icon: "clock", title: "ВРЕМЯ") {
                HStack(spacing: 8) {
                    DatePicker("", selection: $startTime, displayedComponents: .hourAndMinute)
                        .labelsHidden()
                    Text("—")
                        .foregroundStyle(DS.ColorToken.textSecondary)
                    DatePicker("", selection: $endTime, displayedComponents: .hourAndMinute)
                        .labelsHidden()
                }
                .tint(DS.ColorToken.primaryBlue)
            }
        }
        .background(DS.ColorToken.cardBackground)
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
    }

    private func pickerRow<Content: View>(icon: String, title: String, @ViewBuilder value: () -> Content) -> some View {
        HStack(alignment: .center, spacing: 12) {
            Image(systemName: icon)
                .font(.system(size: 18, weight: .medium))
                .foregroundStyle(DS.ColorToken.primaryBlue)
                .frame(width: 28)

            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(DS.ColorToken.textSecondary)
                value()
            }
            Spacer(minLength: 0)
            Image(systemName: "chevron.right")
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(DS.ColorToken.textSecondary.opacity(0.45))
        }
        .padding(14)
    }

    private var locationSection: some View {
        HStack(spacing: 12) {
            Image(systemName: "mappin.circle.fill")
                .font(.system(size: 22))
                .foregroundStyle(DS.ColorToken.primaryBlue)
            TextField("Место", text: $location)
                .font(.system(size: 16))
        }
        .padding(14)
        .background(DS.ColorToken.cardBackground)
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
    }

    private var notesSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 8) {
                Image(systemName: "line.3.horizontal")
                    .foregroundStyle(DS.ColorToken.textSecondary)
                Text("ЗАМЕТКИ")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(DS.ColorToken.textSecondary)
            }
            TextField("Введите дополнительные детали...", text: $notes, axis: .vertical)
                .font(.system(size: 15))
                .lineLimit(4...8)
        }
        .padding(14)
        .background(DS.ColorToken.cardBackground)
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
    }

    private func sectionCaption(_ text: String) -> some View {
        Text(text)
            .font(.system(size: 11, weight: .semibold))
            .foregroundStyle(DS.ColorToken.textSecondary)
    }

    private func createTask() {
        guard !isSubmitting else { return }
        let day = AppCalendar.startOfDay(scheduledDate)
        let title: String
        if !notes.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            title = String(notes.prefix(80))
        } else if !trimmedLocation.isEmpty {
            title = trimmedLocation
        } else {
            title = kind.title
        }

        let start = merge(day: day, time: startTime)
        let end = merge(day: day, time: endTime)
        let endResolved = end > start ? end : AppCalendar.ru.date(byAdding: .hour, value: 1, to: start) ?? start
        var description = notes.trimmingCharacters(in: .whitespacesAndNewlines)
        if !trimmedLocation.isEmpty {
            let locLine = "Место: \(trimmedLocation)"
            description = description.isEmpty ? locLine : "\(description)\n\(locLine)"
        }

        isSubmitting = true
        submitError = nil

        Task {
            defer { isSubmitting = false }

            if auth.tokens?.accessToken != nil {
                do {
                    if kind == .deadline {
                        try await mainDashboard.createCalendarEvent(
                            auth: auth,
                            title: title,
                            description: description.isEmpty ? nil : description,
                            eventType: "deadline",
                            start: start,
                            end: endResolved
                        )
                    } else {
                        try await mainDashboard.createPersonalTask(
                            auth: auth,
                            title: title,
                            description: description.isEmpty ? nil : description,
                            deadline: start,
                            priority: importance.rawValue,
                            reminderEnabled: reminderEnabled,
                            reminderMinutesBefore: reminderEnabled ? reminderMinutesBefore : nil,
                            location: trimmedLocation.isEmpty ? nil : trimmedLocation,
                            taskType: "assignment"
                        )
                    }
                } catch {
                    submitError = (error as? LocalizedError)?.errorDescription ?? "Не удалось сохранить на сервере."
                }
            }

            if reminderEnabled {
                CalendarTaskNotificationScheduler.schedule(
                    title: title,
                    fireDate: start.addingTimeInterval(TimeInterval(-reminderMinutesBefore * 60))
                )
            }

            let task = CalendarTask(
                title: title,
                kind: kind,
                importance: importance,
                reminderEnabled: reminderEnabled,
                reminderMinutesBefore: reminderMinutesBefore,
                scheduledDay: day,
                startTime: start,
                endTime: endResolved,
                location: trimmedLocation,
                notes: description
            )
            modelContext.insert(task)
            await mainDashboard.refreshIfPossible(auth: auth)
            if submitError == nil { dismiss() }
        }
    }

    private func merge(day: Date, time: Date) -> Date {
        let c = AppCalendar.ru
        var comp = c.dateComponents([.year, .month, .day], from: day)
        let t = c.dateComponents([.hour, .minute, .second], from: time)
        comp.hour = t.hour
        comp.minute = t.minute
        comp.second = 0
        return c.date(from: comp) ?? day
    }
}

#Preview {
    NavigationStack {
        CreateCalendarTaskView(date: .now)
    }
    .modelContainer(for: CalendarTask.self, inMemory: true)
}
