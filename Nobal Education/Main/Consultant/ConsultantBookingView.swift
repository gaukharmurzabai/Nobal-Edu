import SwiftUI

struct ConsultantBookingView: View {
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var auth: AuthStore
    @StateObject private var store = ConsultantBookingStore()

    let consultant: Consultant

    @State private var selectedDay: Date = Calendar.current.startOfDay(for: Date())
    @State private var selectedSlotId: String?
    @State private var consultationFormat: ConsultationFormat = .video
    @State private var bookingNotes = ""
    @State private var showBookedAlert = false

    private let calendar = Calendar.current

    private var monthDays: [Date] {
        let start = calendar.date(from: calendar.dateComponents([.year, .month], from: selectedDay))!
        let range = calendar.range(of: .day, in: .month, for: start)!
        return range.compactMap { day -> Date? in
            calendar.date(byAdding: .day, value: day - 1, to: start)
        }
    }

    private var slotsForSelectedDay: [SlotOut] {
        store.slots(on: selectedDay)
    }

    private var monthTitle: String {
        let f = DateFormatter()
        f.locale = Locale(identifier: "ru_RU")
        f.dateFormat = "LLLL yyyy"
        return f.string(from: selectedDay).capitalized
    }

    private var sessionSummary: String {
        let dayF = DateFormatter()
        dayF.locale = Locale(identifier: "ru_RU")
        dayF.dateFormat = "d MMMM"
        let dayStr = dayF.string(from: selectedDay)
        if let slot = slotsForSelectedDay.first(where: { $0.id == selectedSlotId }),
           let date = CalendarEventDateParser.parse(slot.startTime) {
            return "\(dayStr) • \(CalendarFormatters.time.string(from: date))"
        }
        return dayStr
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 28) {
                consultantHeader
                if let err = store.errorMessage, !err.isEmpty {
                    APIStateViews.error(err) {
                        Task {
                            guard let token = auth.tokens?.accessToken else { return }
                            await store.load(accessToken: token)
                        }
                    }
                }
                if let upcoming = store.upcomingAppointmentLabel {
                    VStack(alignment: .leading, spacing: 10) {
                        Text(upcoming)
                            .font(.system(size: 14, weight: .medium))
                            .foregroundStyle(DS.ColorToken.textPrimary)
                        if let appt = store.myAppointments.first {
                            Button(store.isCancelling ? "Отмена…" : "Отменить запись") {
                                Task {
                                    guard let token = auth.tokens?.accessToken else { return }
                                    if await store.cancel(accessToken: token, appointmentId: appt.id) {
                                        selectedSlotId = nil
                                    }
                                }
                            }
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundStyle(.red)
                            .disabled(store.isCancelling)
                        }
                    }
                    .padding(14)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(DS.ColorToken.primaryBlue.opacity(0.08))
                    .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                }
                dateSection
                timeSection
                formatSection
                sessionDetailsCard
            }
            .padding(.horizontal, 20)
            .padding(.top, 8)
            .padding(.bottom, 32)
        }
        .scrollIndicators(.hidden)
        .background(DS.ColorToken.surface)
        .navigationBarHidden(true)
        .safeAreaInset(edge: .top, spacing: 0) {
            bookingTopBar
        }
        .safeAreaInset(edge: .bottom, spacing: 0) {
            confirmButton
        }
        .overlay {
            if store.isLoading, store.slots.isEmpty, store.errorMessage == nil {
                APIStateViews.loading("Загружаем расписание…")
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .background(DS.ColorToken.surface.opacity(0.92))
            }
        }
        .refreshable {
            guard let token = auth.tokens?.accessToken else { return }
            await store.load(accessToken: token)
        }
        .task {
            guard let token = auth.tokens?.accessToken else { return }
            await store.load(accessToken: token)
            if let first = store.daysWithSlots(in: selectedDay).first {
                selectedDay = first
                selectedSlotId = store.slots(on: first).first?.id
            }
        }
        .onChange(of: selectedDay) { _, _ in
            selectedSlotId = slotsForSelectedDay.first?.id
        }
        .alert("Запись подтверждена", isPresented: $showBookedAlert) {
            Button("ОК") { dismiss() }
        } message: {
            Text("Консультант получил уведомление о встрече.")
        }
    }

    private var bookingTopBar: some View {
        HStack {
            NavGlassBackButton()

            Text("Запись")
                .font(.system(size: 18, weight: .semibold))
                .foregroundStyle(DS.ColorToken.textPrimary)
                .frame(maxWidth: .infinity)

            Color.clear.frame(width: 28, height: 28)
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 10)
        .background(DS.ColorToken.surface)
    }

    private var consultantHeader: some View {
        HStack(spacing: 14) {
            ConsultantPortrait(consultant: consultant, contentMode: .fill)
                .frame(width: 52, height: 52)
                .clipShape(Circle())

            VStack(alignment: .leading, spacing: 4) {
                Text(consultant.name)
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(DS.ColorToken.textPrimary)
                Text(consultant.title)
                    .font(.system(size: 13, weight: .regular))
                    .foregroundStyle(DS.ColorToken.textSecondary)
            }

            Spacer()
        }
        .padding(14)
        .background(DS.ColorToken.fieldBG)
        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
    }

    private var dateSection: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text(monthTitle)
                .font(.system(size: 17, weight: .semibold))
                .foregroundStyle(DS.ColorToken.textPrimary)

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 10) {
                    ForEach(monthDays, id: \.self) { day in
                        dayChip(day)
                    }
                }
            }
        }
    }

    private func dayChip(_ day: Date) -> some View {
        let isSelected = calendar.isDate(day, inSameDayAs: selectedDay)
        let hasSlots = !store.slots(on: day).isEmpty
        let weekday = shortWeekday(day)
        let num = calendar.component(.day, from: day)

        return Button {
            guard hasSlots else { return }
            selectedDay = day
        } label: {
            VStack(spacing: 6) {
                Text(weekday)
                    .font(.system(size: 12, weight: .medium))
                Text("\(num)")
                    .font(.system(size: 18, weight: .semibold))
            }
            .foregroundStyle(isSelected ? Color.white : (hasSlots ? DS.ColorToken.textPrimary : DS.ColorToken.textSecondary.opacity(0.4)))
            .frame(width: 56, height: 72)
            .background(isSelected ? DS.ColorToken.primaryBlue : DS.ColorToken.fieldBG)
            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
            .opacity(hasSlots ? 1 : 0.55)
        }
        .buttonStyle(.plain)
        .disabled(!hasSlots)
    }

    private var timeSection: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Доступное время")
                .font(.system(size: 17, weight: .semibold))
                .foregroundStyle(DS.ColorToken.textPrimary)

            if slotsForSelectedDay.isEmpty {
                Text("На этот день нет свободных слотов.")
                    .font(.system(size: 14))
                    .foregroundStyle(DS.ColorToken.textSecondary)
            } else {
                LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
                    ForEach(slotsForSelectedDay) { slot in
                        timeChip(slot)
                    }
                }
            }
        }
    }

    private func timeChip(_ slot: SlotOut) -> some View {
        let isSelected = selectedSlotId == slot.id
        let label: String = {
            guard let date = CalendarEventDateParser.parse(slot.startTime) else { return "—" }
            return CalendarFormatters.time.string(from: date)
        }()
        return Button {
            selectedSlotId = slot.id
        } label: {
            Text(label)
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(isSelected ? DS.ColorToken.primaryBlue : DS.ColorToken.textPrimary)
                .frame(maxWidth: .infinity, minHeight: 48)
                .background(DS.ColorToken.cardBackground)
                .overlay(
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .stroke(isSelected ? DS.ColorToken.primaryBlue : DS.ColorToken.separator, lineWidth: isSelected ? 2 : 1)
                )
                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
        }
        .buttonStyle(.plain)
    }

    private var formatSection: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Тип консультации")
                .font(.system(size: 17, weight: .semibold))
                .foregroundStyle(DS.ColorToken.textPrimary)

            VStack(spacing: 0) {
                ForEach(Array(ConsultationFormat.allCases.enumerated()), id: \.element.id) { index, format in
                    Button {
                        consultationFormat = format
                    } label: {
                        HStack(spacing: 14) {
                            Image(systemName: format.icon)
                                .font(.system(size: 18, weight: .medium))
                                .foregroundStyle(DS.ColorToken.primaryBlue)
                                .frame(width: 28)

                            Text(format.title)
                                .font(.system(size: 16, weight: .medium))
                                .foregroundStyle(DS.ColorToken.textPrimary)

                            Spacer()

                            Image(systemName: consultationFormat == format ? "largecircle.fill.circle" : "circle")
                                .font(.system(size: 22, weight: .regular))
                                .foregroundStyle(consultationFormat == format ? DS.ColorToken.primaryBlue : DS.ColorToken.separator)
                        }
                        .padding(.vertical, 16)
                    }
                    .buttonStyle(.plain)

                    if index < ConsultationFormat.allCases.count - 1 {
                        Divider()
                    }
                }
            }
            .padding(.horizontal, 16)
            .background(DS.ColorToken.cardBackground)
            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .stroke(DS.ColorToken.separator, lineWidth: 1)
            )
        }
    }

    private var sessionDetailsCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Детали сессии")
                .font(.system(size: 13, weight: .medium))
                .foregroundStyle(DS.ColorToken.textSecondary)
            Text(sessionSummary)
                .font(.system(size: 17, weight: .semibold))
                .foregroundStyle(DS.ColorToken.textPrimary)
            Text(consultationFormat.title)
                .font(.system(size: 14))
                .foregroundStyle(DS.ColorToken.textSecondary)
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(DS.ColorToken.cardBackground)
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .stroke(DS.ColorToken.separator, lineWidth: 1)
        )
    }

    private var confirmButton: some View {
        Button(action: confirmBooking) {
            if store.isBooking {
                ProgressView()
                    .tint(.white)
                    .frame(maxWidth: .infinity, minHeight: 22)
            } else {
                Text("Подтвердить запись")
            }
        }
        .buttonStyle(PrimaryButtonStyle())
        .disabled(selectedSlotId == nil || store.isBooking)
        .padding(.horizontal, 20)
        .padding(.top, 12)
        .padding(.bottom, 8)
        .background(DS.ColorToken.surface)
    }

    private func confirmBooking() {
        guard let token = auth.tokens?.accessToken,
              let slotId = selectedSlotId else { return }

        let note = "Формат: \(consultationFormat.title). \(bookingNotes)".trimmingCharacters(in: .whitespacesAndNewlines)

        Task {
            let ok = await store.book(
                accessToken: token,
                slotId: slotId,
                notes: note.isEmpty ? nil : note
            )
            if ok { showBookedAlert = true }
        }
    }

    private func shortWeekday(_ date: Date) -> String {
        let f = DateFormatter()
        f.locale = Locale(identifier: "ru_RU")
        f.dateFormat = "EE"
        return f.string(from: date).prefix(2).capitalized
    }
}

#Preview {
    NavigationStack {
        ConsultantBookingView(consultant: .nazken)
            .environmentObject(AuthStore())
    }
}
