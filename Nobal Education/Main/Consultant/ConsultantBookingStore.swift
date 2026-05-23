import Foundation
import SwiftUI

@MainActor
final class ConsultantBookingStore: ObservableObject {
    @Published private(set) var slots: [SlotOut] = []
    /// All slots from API (including booked) — for resolving existing appointments.
    @Published private(set) var slotCatalog: [SlotOut] = []
    @Published private(set) var myAppointments: [AppointmentOut] = []
    @Published private(set) var isLoading = false
    @Published private(set) var isBooking = false
    @Published private(set) var isCancelling = false
    @Published private(set) var errorMessage: String?
    private let api: AppointmentsAPI

    init(api: AppointmentsAPI = AppointmentsAPI()) {
        self.api = api
    }

    var nextSlotLabel: String? {
        guard let slot = slots.filter(\.isAvailable).sorted(by: { $0.startTime < $1.startTime }).first,
              let date = CalendarEventDateParser.parse(slot.startTime) else { return nil }
        let day = CalendarFormatters.weekdayLongDate.string(from: date)
        let time = CalendarFormatters.time.string(from: date)
        return "Ближайшее окно: \(day), \(time)"
    }

    func load(accessToken: String) async {
        isLoading = true
        errorMessage = nil
        defer { isLoading = false }

        if AppConfig.isAPIBaseURLPlaceholder {
            slots = []
            slotCatalog = []
            myAppointments = []
            errorMessage = "API_BASE_URL не настроен. Укажите URL сервера в Info.plist."
            return
        }

        do {
            async let slotsResp = api.listSlots(accessToken: accessToken)
            async let mineResp = api.myAppointments(accessToken: accessToken)
            let slotsResult = try await slotsResp
            let mineResult = try await mineResp
            slotCatalog = slotsResult.data
            slots = slotsResult.data.filter(\.isAvailable)
            myAppointments = mineResult.data.filter { ($0.status ?? "").lowercased() != "cancelled" }
        } catch {
            slots = []
            slotCatalog = []
            myAppointments = []
            errorMessage = (error as? LocalizedError)?.errorDescription ?? "Не удалось загрузить слоты."
        }
    }

    var upcomingAppointmentLabel: String? {
        guard let appt = myAppointments.first,
              let slotId = appt.slotId,
              let slot = slotCatalog.first(where: { $0.id == slotId }),
              let date = CalendarEventDateParser.parse(slot.startTime) else {
            return myAppointments.isEmpty ? nil : "У вас есть активная запись"
        }
        let day = CalendarFormatters.weekdayLongDate.string(from: date)
        let time = CalendarFormatters.time.string(from: date)
        return "Ваша запись: \(day), \(time)"
    }

    func cancel(accessToken: String, appointmentId: String) async -> Bool {
        isCancelling = true
        errorMessage = nil
        defer { isCancelling = false }

        do {
            try await api.cancel(accessToken: accessToken, appointmentId: appointmentId)
            await load(accessToken: accessToken)
            return true
        } catch {
            errorMessage = (error as? LocalizedError)?.errorDescription ?? "Не удалось отменить запись."
            return false
        }
    }

    func slots(on day: Date) -> [SlotOut] {
        let cal = AppCalendar.ru
        return slots.filter { slot in
            guard let start = CalendarEventDateParser.parse(slot.startTime) else { return false }
            return cal.isDate(start, inSameDayAs: day)
        }
        .sorted { $0.startTime < $1.startTime }
    }

    func daysWithSlots(in month: Date) -> [Date] {
        let cal = AppCalendar.ru
        guard let range = cal.range(of: .day, in: .month, for: month),
              let monthStart = cal.date(from: cal.dateComponents([.year, .month], from: month)) else {
            return []
        }
        return range.compactMap { day -> Date? in
            guard let date = cal.date(byAdding: .day, value: day - 1, to: monthStart) else { return nil }
            return slots(on: date).isEmpty ? nil : date
        }
    }

    func book(accessToken: String, slotId: String, notes: String?) async -> Bool {
        isBooking = true
        errorMessage = nil
        defer { isBooking = false }

        do {
            let resp = try await api.book(
                accessToken: accessToken,
                body: BookAppointmentBody(slotId: slotId, notes: notes)
            )
            guard resp.success, resp.data != nil else {
                errorMessage = "Не удалось записаться."
                return false
            }
            await load(accessToken: accessToken)
            return true
        } catch {
            errorMessage = (error as? LocalizedError)?.errorDescription ?? "Не удалось записаться."
            return false
        }
    }
}
