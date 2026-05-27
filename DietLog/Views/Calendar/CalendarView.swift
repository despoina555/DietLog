import SwiftUI
import SwiftData

struct CalendarView: View {
    @Query private var dayLogs: [DayLog]
    @State private var selectedDate: Date = .now
    @State private var displayMonth: Date = .now
    @State private var navigateToDay = false

    private let calendar = Calendar.current
    private let columns = Array(repeating: GridItem(.flexible()), count: 7)

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                // Month header
                HStack {
                    Button {
                        displayMonth = calendar.date(byAdding: .month, value: -1, to: displayMonth) ?? displayMonth
                    } label: {
                        Image(systemName: "chevron.left")
                    }

                    Spacer()

                    Text(displayMonth, format: .dateTime.month(.wide).year())
                        .font(.headline)

                    Spacer()

                    Button {
                        displayMonth = calendar.date(byAdding: .month, value: 1, to: displayMonth) ?? displayMonth
                    } label: {
                        Image(systemName: "chevron.right")
                    }
                }
                .padding()

                // Day-of-week headers
                LazyVGrid(columns: columns, spacing: 8) {
                    ForEach(["M", "T", "W", "T", "F", "S", "S"], id: \.self) { label in
                        Text(label)
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                            .frame(maxWidth: .infinity)
                    }
                }
                .padding(.horizontal)

                // Calendar grid
                LazyVGrid(columns: columns, spacing: 8) {
                    ForEach(daysInMonth(), id: \.self) { date in
                        if let date {
                            DayCell(
                                date: date,
                                isSelected: calendar.isDate(date, inSameDayAs: selectedDate),
                                isToday: calendar.isDateInToday(date),
                                dayLog: dayLog(for: date)
                            ) {
                                selectedDate = date
                                navigateToDay = true
                            }
                        } else {
                            Color.clear
                                .frame(height: 44)
                        }
                    }
                }
                .padding(.horizontal)
                .padding(.bottom)

                Divider()
                Spacer()
            }
            .navigationTitle("Log")
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    Button("Today") {
                        displayMonth = .now
                        selectedDate = .now
                        navigateToDay = true
                    }
                }
            }
            .navigationDestination(isPresented: $navigateToDay) {
                DayView(date: selectedDate)
            }
        }
    }

    private func dayLog(for date: Date) -> DayLog? {
        dayLogs.first { calendar.isDate($0.date, inSameDayAs: date) }
    }

    private func daysInMonth() -> [Date?] {
        guard let monthStart = calendar.date(from: calendar.dateComponents([.year, .month], from: displayMonth)),
              let range = calendar.range(of: .day, in: .month, for: monthStart)
        else { return [] }

        // Monday-first weekday offset (1=Mon ... 7=Sun)
        let weekday = calendar.component(.weekday, from: monthStart)
        let offset = (weekday + 5) % 7  // convert Sun=1 to Mon=0

        var days: [Date?] = Array(repeating: nil, count: offset)
        for day in range {
            if let date = calendar.date(byAdding: .day, value: day - 1, to: monthStart) {
                days.append(date)
            }
        }
        return days
    }
}

private struct DayCell: View {
    let date: Date
    let isSelected: Bool
    let isToday: Bool
    let dayLog: DayLog?
    let onTap: () -> Void

    var body: some View {
        Button(action: onTap) {
            VStack(spacing: 2) {
                Text(date, format: .dateTime.day())
                    .font(.system(size: 14, weight: isToday ? .bold : .regular))
                    .foregroundStyle(isSelected ? .white : isToday ? .accentColor : .primary)
                    .frame(width: 32, height: 32)
                    .background(isSelected ? Color.accentColor : .clear, in: Circle())

                if let log = dayLog, log.hasEntries {
                    Text("\(Int(log.totalCalories))")
                        .font(.system(size: 9))
                        .foregroundStyle(isSelected ? .white.opacity(0.8) : .secondary)
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                } else {
                    Text(" ")
                        .font(.system(size: 9))
                }
            }
        }
        .buttonStyle(.plain)
        .frame(height: 44)
    }
}
