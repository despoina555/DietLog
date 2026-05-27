import SwiftUI
import SwiftData

struct ExportView: View {
    @Environment(\.modelContext) private var context
    @Query private var dayLogs: [DayLog]
    @AppStorage("dailyCalorieGoal") private var goal: Double = 1500

    @State private var startDate: Date = Calendar.current.date(byAdding: .day, value: -6, to: .now) ?? .now
    @State private var endDate: Date = .now
    @State private var isGenerating = false
    @State private var exportURL: URL? = nil
    @State private var showShareSheet = false
    @State private var dateError: String? = nil

    var body: some View {
        NavigationStack {
            Form {
                Section("Date Range") {
                    DatePicker("From", selection: $startDate, displayedComponents: .date)
                    DatePicker("To", selection: $endDate, displayedComponents: .date)

                    if let error = dateError {
                        Text(error)
                            .foregroundStyle(.red)
                            .font(.caption)
                    }
                }

                Section {
                    let count = daysInRange
                    if count > 0 {
                        LabeledContent("Days in range", value: "\(count)")
                        LabeledContent("Days with entries", value: "\(logsInRange.count)")
                    }
                }

                Section {
                    Button {
                        export()
                    } label: {
                        HStack {
                            Spacer()
                            if isGenerating {
                                ProgressView()
                                    .padding(.trailing, 8)
                            }
                            Text(isGenerating ? "Generating..." : "Export PDF")
                                .fontWeight(.semibold)
                            Spacer()
                        }
                    }
                    .disabled(isGenerating || startDate > endDate)
                }
            }
            .navigationTitle("Export")
            .onChange(of: startDate) { _, _ in validateDates() }
            .onChange(of: endDate) { _, _ in validateDates() }
            .sheet(isPresented: $showShareSheet, onDismiss: { cleanupTempFile() }) {
                if let url = exportURL {
                    ShareSheet(items: [url])
                }
            }
        }
    }

    private var daysInRange: Int {
        let start = Calendar.current.startOfDay(for: startDate)
        let end = Calendar.current.startOfDay(for: endDate)
        return Calendar.current.dateComponents([.day], from: start, to: end).day.map { $0 + 1 } ?? 0
    }

    private var logsInRange: [DayLog] {
        dayLogs.filter {
            $0.date >= Calendar.current.startOfDay(for: startDate) &&
            $0.date <= Calendar.current.startOfDay(for: endDate)
        }
    }

    private func validateDates() {
        if startDate > endDate {
            dateError = "Start date must be before or equal to end date."
        } else {
            dateError = nil
        }
    }

    private func export() {
        guard startDate <= endDate else { return }
        isGenerating = true

        Task { @MainActor in
            let generator = PDFGenerator()
            let pdfData = generator.generate(
                dayLogs: logsInRange,
                from: startDate,
                to: endDate,
                goal: goal
            )

            // Write to temp file
            let filename = "DietLog_\(dateString(startDate))_\(dateString(endDate)).pdf"
            let url = FileManager.default.temporaryDirectory.appendingPathComponent(filename)
            try? pdfData.write(to: url)

            exportURL = url
            isGenerating = false
            showShareSheet = true
        }
    }

    private func cleanupTempFile() {
        if let url = exportURL {
            try? FileManager.default.removeItem(at: url)
            exportURL = nil
        }
    }

    private func dateString(_ date: Date) -> String {
        let f = DateFormatter()
        f.dateFormat = "yyyy-MM-dd"
        return f.string(from: date)
    }
}

// MARK: - Share sheet wrapper

struct ShareSheet: UIViewControllerRepresentable {
    let items: [Any]

    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: items, applicationActivities: nil)
    }

    func updateUIViewController(_ uvc: UIActivityViewController, context: Context) {}
}
