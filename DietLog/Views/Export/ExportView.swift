import SwiftUI
import SwiftData

struct ExportView: View {
    @Environment(\.modelContext) private var context
    @Query private var dayLogs: [DayLog]
    @AppStorage("dailyCalorieGoal") private var goal: Double = 1500

    @State private var startDate: Date = Calendar.current.date(byAdding: .day, value: -6, to: .now) ?? .now
    @State private var endDate: Date = .now
    @State private var isGenerating = false
    @State private var exportedPDF: ExportedPDF? = nil
    @State private var exportError: String? = nil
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
                        LabeledContent("Days with entries", value: "\(logsInRange.filter(\.isLogged).count)")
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
                    .disabled(isGenerating || !isRangeValid)

                    if let exportError {
                        Text(exportError)
                            .foregroundStyle(.red)
                            .font(.caption)
                    }
                }
            }
            .navigationTitle("Export")
            .onChange(of: startDate) { _, _ in validateDates() }
            .onChange(of: endDate) { _, _ in validateDates() }
            .sheet(item: $exportedPDF) { pdf in
                ShareSheet(items: [pdf.url])
            }
        }
    }

    /// Compares whole days, so choosing the same day twice is a valid range.
    private var isRangeValid: Bool {
        Calendar.current.startOfDay(for: startDate) <= Calendar.current.startOfDay(for: endDate)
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
        dateError = isRangeValid ? nil : "Start date must be before or equal to end date."
    }

    private func export() {
        guard isRangeValid else { return }
        isGenerating = true
        exportError = nil

        Task { @MainActor in
            defer { isGenerating = false }

            let pdfData = PDFGenerator().generate(
                dayLogs: logsInRange,
                from: startDate,
                to: endDate,
                goal: goal
            )

            do {
                exportedPDF = ExportedPDF(url: try save(pdfData))
            } catch {
                exportError = "Could not create the PDF: \(error.localizedDescription)"
            }
        }
    }

    /// Writes the PDF to a temporary folder and returns its URL. Old exports are removed here, not when
    /// the share sheet closes, because the app receiving the file may still be copying it then.
    private func save(_ pdfData: Data) throws -> URL {
        let fileManager = FileManager.default
        let folder = fileManager.temporaryDirectory.appendingPathComponent("Exports", isDirectory: true)
        try? fileManager.removeItem(at: folder)
        try fileManager.createDirectory(at: folder, withIntermediateDirectories: true)

        let filename = "DietLog_\(dateString(startDate))_\(dateString(endDate)).pdf"
        let url = folder.appendingPathComponent(filename)
        try pdfData.write(to: url, options: .atomic)
        return url
    }

    private func dateString(_ date: Date) -> String {
        let f = DateFormatter()
        f.dateFormat = "yyyy-MM-dd"
        return f.string(from: date)
    }
}

private struct ExportedPDF: Identifiable {
    let id = UUID()
    let url: URL
}

// MARK: - Share sheet wrapper

struct ShareSheet: UIViewControllerRepresentable {
    let items: [Any]

    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: items, applicationActivities: nil)
    }

    func updateUIViewController(_ uvc: UIActivityViewController, context: Context) {}
}
