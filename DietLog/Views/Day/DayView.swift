import SwiftUI
import SwiftData

struct DayView: View {
    let date: Date
    @Environment(\.modelContext) private var context
    @Query private var allDayLogs: [DayLog]

    @State private var activeSlot: MealSlot? = nil
    @State private var editingEntry: MealEntry? = nil

    @AppStorage("dailyCalorieGoal") private var goal: Double = 1500

    private var dayLog: DayLog? {
        allDayLogs.first { Calendar.current.isDate($0.date, inSameDayAs: date) }
    }

    private func ensureDayLog() -> DayLog {
        if let existing = dayLog { return existing }
        let newLog = DayLog(date: date)
        context.insert(newLog)
        return newLog
    }

    var body: some View {
        List {
            // Calorie summary at top
            Section {
                DailyCalorieSummaryView(
                    total: dayLog?.totalCalories ?? 0,
                    goal: goal
                )
            }

            // One section per meal slot
            ForEach(MealSlot.allCases, id: \.self) { slot in
                Section {
                    let entries = dayLog?.entries(for: slot) ?? []
                    if entries.isEmpty {
                        Text("No entries")
                            .foregroundStyle(.secondary)
                            .font(.subheadline)
                    } else {
                        ForEach(entries) { entry in
                            MealEntryRow(entry: entry)
                                .swipeActions(edge: .trailing) {
                                    Button(role: .destructive) {
                                        deleteEntry(entry)
                                    } label: {
                                        Label("Delete", systemImage: "trash")
                                    }
                                }
                                .swipeActions(edge: .leading) {
                                    Button {
                                        editingEntry = entry
                                    } label: {
                                        Label("Edit", systemImage: "pencil")
                                    }
                                    .tint(.blue)
                                }
                        }
                    }

                    Button {
                        activeSlot = slot
                    } label: {
                        Label("Add", systemImage: "plus.circle.fill")
                            .font(.subheadline)
                    }
                } header: {
                    SlotHeader(slot: slot, calories: dayLog?.totalCalories(for: slot) ?? 0)
                }
            }
        }
        .navigationTitle(date.formatted(.dateTime.weekday(.wide).day().month()))
        .navigationBarTitleDisplayMode(.inline)
        .sheet(item: $activeSlot) { slot in
            AddEntrySheetView(slot: slot) { name, calories, kind in
                let log = ensureDayLog()
                let entry = MealEntry(
                    slot: slot,
                    kind: kind,
                    displayName: name,
                    caloriesSnapshot: calories
                )
                entry.dayLog = log
                context.insert(entry)
            }
        }
        .sheet(item: $editingEntry) { entry in
            EditEntryView(entry: entry)
        }
    }

    private func deleteEntry(_ entry: MealEntry) {
        context.delete(entry)
    }
}

// MARK: - Supporting views

private struct SlotHeader: View {
    let slot: MealSlot
    let calories: Double

    var body: some View {
        HStack {
            Label(slot.displayName, systemImage: slot.icon)
            Spacer()
            if calories > 0 {
                Text("\(Int(calories)) kcal")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
    }
}

struct MealEntryRow: View {
    let entry: MealEntry

    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text(entry.displayName)
                    .font(.body)
                if entry.kind == .template {
                    Text("Template")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
            }
            Spacer()
            Text("\(Int(entry.caloriesSnapshot)) kcal")
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
    }
}

// MealSlot needs to be Identifiable for .sheet(item:)
extension MealSlot: Identifiable {
    public var id: String { rawValue }
}
