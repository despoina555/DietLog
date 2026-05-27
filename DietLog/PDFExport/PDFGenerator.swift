import Foundation
import PDFKit
import UIKit
import SwiftUI

@MainActor
final class PDFGenerator {
    private let pageWidth: CGFloat = 595    // A4 at 72dpi
    private let pageHeight: CGFloat = 842
    private let margin: CGFloat = 50
    private var contentWidth: CGFloat { pageWidth - margin * 2 }

    // MARK: - Public API

    func generate(
        dayLogs: [DayLog],
        from startDate: Date,
        to endDate: Date,
        goal: Double,
        appName: String = "DietLog"
    ) -> Data {
        let pdfDoc = PDFDocument()

        // Collect all days in range
        let days = daysInRange(from: startDate, to: endDate)

        // Page 1: Cover
        let coverPage = makeCoverPage(appName: appName, from: startDate, to: endDate, daysLogged: dayLogs.count)
        pdfDoc.insert(coverPage, at: pdfDoc.pageCount)

        // Pages 2+: Daily log
        for day in days {
            let log = dayLogs.first { Calendar.current.isDate($0.date, inSameDayAs: day) }
            let page = makeDayPage(date: day, log: log)
            pdfDoc.insert(page, at: pdfDoc.pageCount)
        }

        // Summary table page
        let summaryPage = makeSummaryPage(days: days, dayLogs: dayLogs, goal: goal)
        pdfDoc.insert(summaryPage, at: pdfDoc.pageCount)

        // Chart page
        let chartPage = makeChartPage(days: days, dayLogs: dayLogs, goal: goal)
        pdfDoc.insert(chartPage, at: pdfDoc.pageCount)

        return pdfDoc.dataRepresentation() ?? Data()
    }

    // MARK: - Pages

    private func makeCoverPage(appName: String, from: Date, to: Date, daysLogged: Int) -> PDFPage {
        let renderer = UIGraphicsPDFRenderer(bounds: pageRect)
        let data = renderer.pdfData { ctx in
            ctx.beginPage()
            let y = draw(text: appName, at: CGPoint(x: margin, y: 200),
                         font: .systemFont(ofSize: 32, weight: .bold), maxWidth: contentWidth)
            let dateRange = "\(formatted(from)) – \(formatted(to))"
            let _ = draw(text: dateRange, at: CGPoint(x: margin, y: y + 16),
                         font: .systemFont(ofSize: 16), maxWidth: contentWidth)
            let _ = draw(text: "\(daysLogged) days with entries", at: CGPoint(x: margin, y: y + 48),
                         font: .systemFont(ofSize: 14), color: .gray, maxWidth: contentWidth)
        }
        return PDFDocument(data: data)!.page(at: 0)!
    }

    private func makeDayPage(date: Date, log: DayLog?) -> PDFPage {
        let renderer = UIGraphicsPDFRenderer(bounds: pageRect)
        let data = renderer.pdfData { ctx in
            ctx.beginPage()
            var y: CGFloat = margin

            // Date header
            y = draw(text: formatted(date, style: .full), at: CGPoint(x: margin, y: y),
                     font: .systemFont(ofSize: 18, weight: .semibold), maxWidth: contentWidth)
            y += 12

            if let log, log.hasEntries {
                for slot in MealSlot.allCases {
                    let entries = log.entries(for: slot)
                    guard !entries.isEmpty else { continue }

                    // Slot header
                    y = draw(text: slot.displayName.uppercased(), at: CGPoint(x: margin, y: y),
                             font: .systemFont(ofSize: 10, weight: .semibold), color: .gray, maxWidth: contentWidth)
                    y += 4

                    for entry in entries {
                        let line = "\(entry.displayName)  \(Int(entry.caloriesSnapshot)) kcal"
                        y = draw(text: line, at: CGPoint(x: margin + 12, y: y),
                                 font: .systemFont(ofSize: 12), maxWidth: contentWidth - 12)
                        y += 2
                    }

                    y += 8
                }

                // Day total
                drawDivider(at: y)
                y += 8
                let total = "Total: \(Int(log.totalCalories)) kcal"
                y = draw(text: total, at: CGPoint(x: margin, y: y),
                         font: .systemFont(ofSize: 12, weight: .semibold), maxWidth: contentWidth)
            } else {
                y = draw(text: "No entries logged", at: CGPoint(x: margin, y: y),
                         font: .systemFont(ofSize: 12), color: .gray, maxWidth: contentWidth)
            }
        }
        return PDFDocument(data: data)!.page(at: 0)!
    }

    private func makeSummaryPage(days: [Date], dayLogs: [DayLog], goal: Double) -> PDFPage {
        let renderer = UIGraphicsPDFRenderer(bounds: pageRect)
        let data = renderer.pdfData { ctx in
            ctx.beginPage()
            var y: CGFloat = margin

            y = draw(text: "Summary", at: CGPoint(x: margin, y: y),
                     font: .systemFont(ofSize: 20, weight: .bold), maxWidth: contentWidth)
            y += 16

            // Column headers
            let col1: CGFloat = margin
            let col2: CGFloat = margin + 200
            let col3: CGFloat = margin + 310
            let col4: CGFloat = margin + 420

            y = draw(text: "Date", at: CGPoint(x: col1, y: y),
                     font: .systemFont(ofSize: 10, weight: .semibold), color: .gray, maxWidth: 180)
            y -= lineHeight(font: .systemFont(ofSize: 10))
            _ = draw(text: "Calories", at: CGPoint(x: col2, y: y),
                     font: .systemFont(ofSize: 10, weight: .semibold), color: .gray, maxWidth: 100)
            _ = draw(text: "vs Goal", at: CGPoint(x: col3, y: y),
                     font: .systemFont(ofSize: 10, weight: .semibold), color: .gray, maxWidth: 100)
            _ = draw(text: "Status", at: CGPoint(x: col4, y: y),
                     font: .systemFont(ofSize: 10, weight: .semibold), color: .gray, maxWidth: 100)
            y += 4
            drawDivider(at: y)
            y += 8

            for day in days {
                let log = dayLogs.first { Calendar.current.isDate($0.date, inSameDayAs: day) }
                let calories = log?.totalCalories ?? 0
                let diff = calories - goal
                let diffText = diff == 0 ? "on goal" : (diff > 0 ? "+\(Int(diff))" : "\(Int(diff))")
                let status = calories == 0 ? "—" : (diff > 0 ? "Over" : "Under")

                _ = draw(text: formatted(day), at: CGPoint(x: col1, y: y),
                         font: .systemFont(ofSize: 11), maxWidth: 180)
                _ = draw(text: calories == 0 ? "—" : "\(Int(calories))", at: CGPoint(x: col2, y: y),
                         font: .systemFont(ofSize: 11), maxWidth: 100)
                _ = draw(text: calories == 0 ? "—" : diffText, at: CGPoint(x: col3, y: y),
                         font: .systemFont(ofSize: 11),
                         color: diff > 0 ? .red : diff < 0 ? .systemGreen : .label,
                         maxWidth: 100)
                _ = draw(text: status, at: CGPoint(x: col4, y: y),
                         font: .systemFont(ofSize: 11), maxWidth: 100)
                y += lineHeight(font: .systemFont(ofSize: 11)) + 4

                // New page if needed
                if y > pageHeight - margin {
                    ctx.beginPage()
                    y = margin
                }
            }
        }
        return PDFDocument(data: data)!.page(at: 0)!
    }

    private func makeChartPage(days: [Date], dayLogs: [DayLog], goal: Double) -> PDFPage {
        // Build chart data
        let chartData = days.map { day -> DayCalorieData in
            let log = dayLogs.first { Calendar.current.isDate($0.date, inSameDayAs: day) }
            return DayCalorieData(
                date: day,
                label: shortLabel(day),
                calories: log?.totalCalories ?? 0
            )
        }

        // Render chart to image using ImageRenderer
        let chartView = CalorieChartView(data: chartData, goal: goal)
            .frame(width: contentWidth, height: 300)
            .padding()

        let renderer = ImageRenderer(content: chartView)
        renderer.scale = UIScreen.main.scale
        let chartImage = renderer.uiImage ?? UIImage()

        // Embed in PDF
        let pdfRenderer = UIGraphicsPDFRenderer(bounds: pageRect)
        let data = pdfRenderer.pdfData { ctx in
            ctx.beginPage()
            var y: CGFloat = margin
            y = draw(text: "Calorie Chart", at: CGPoint(x: margin, y: y),
                     font: .systemFont(ofSize: 20, weight: .bold), maxWidth: contentWidth)
            y += 16
            chartImage.draw(in: CGRect(x: margin, y: y, width: contentWidth, height: 300))
        }
        return PDFDocument(data: data)!.page(at: 0)!
    }

    // MARK: - Drawing helpers

    private var pageRect: CGRect { CGRect(x: 0, y: 0, width: pageWidth, height: pageHeight) }

    @discardableResult
    private func draw(
        text: String,
        at point: CGPoint,
        font: UIFont,
        color: UIColor = .label,
        maxWidth: CGFloat
    ) -> CGFloat {
        let attrs: [NSAttributedString.Key: Any] = [
            .font: font,
            .foregroundColor: color
        ]
        let str = NSAttributedString(string: text, attributes: attrs)
        let size = str.boundingRect(
            with: CGSize(width: maxWidth, height: .greatestFiniteMagnitude),
            options: [.usesLineFragmentOrigin],
            context: nil
        ).size
        str.draw(in: CGRect(origin: point, size: size))
        return point.y + size.height
    }

    private func drawDivider(at y: CGFloat) {
        let path = UIBezierPath()
        path.move(to: CGPoint(x: margin, y: y))
        path.addLine(to: CGPoint(x: pageWidth - margin, y: y))
        UIColor.separator.setStroke()
        path.lineWidth = 0.5
        path.stroke()
    }

    private func lineHeight(font: UIFont) -> CGFloat { font.lineHeight }

    private func formatted(_ date: Date, style: DateFormatter.Style = .medium) -> String {
        let f = DateFormatter()
        f.dateStyle = style
        f.timeStyle = .none
        return f.string(from: date)
    }

    private func shortLabel(_ date: Date) -> String {
        let f = DateFormatter()
        f.dateFormat = "d/M"
        return f.string(from: date)
    }

    private func daysInRange(from start: Date, to end: Date) -> [Date] {
        var days: [Date] = []
        var current = Calendar.current.startOfDay(for: start)
        let last = Calendar.current.startOfDay(for: end)
        while current <= last {
            days.append(current)
            current = Calendar.current.date(byAdding: .day, value: 1, to: current) ?? current
        }
        return days
    }
}
