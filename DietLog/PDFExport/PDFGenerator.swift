import Foundation
import UIKit
import SwiftUI

@MainActor
final class PDFGenerator {
    private let pageWidth: CGFloat = 595    // A4 at 72dpi
    private let pageHeight: CGFloat = 842
    private let margin: CGFloat = 50
    private let chartHeight: CGFloat = 300
    private var contentWidth: CGFloat { pageWidth - margin * 2 }

    private struct Column {
        let title: String
        let x: CGFloat
        let width: CGFloat
        var alignment: NSTextAlignment = .left
    }

    // The columns span the content width, from x = 50 to x = 545.
    private let dateColumn = Column(title: "Date", x: 50, width: 75)
    private let mealsColumn = Column(title: "Meals", x: 135, width: 235)
    private let consumedColumn = Column(title: "Total consumed", x: 380, width: 85, alignment: .right)
    private let burnedColumn = Column(title: "Total burned", x: 470, width: 75, alignment: .right)

    // MARK: - Public API

    func generate(
        dayLogs: [DayLog],
        from startDate: Date,
        to endDate: Date,
        goal: Double,
        appName: String = "DietLog"
    ) -> Data {
        let loggedDays = dayLogs.filter(\.isLogged).sorted { $0.date < $1.date }
        let chartImage = makeChartImage(dayLogs: loggedDays, goal: goal)

        let renderer = UIGraphicsPDFRenderer(bounds: pageRect)
        return renderer.pdfData { ctx in
            ctx.beginPage()
            let y = drawTitle(appName: appName, from: startDate, to: endDate)
            guard !loggedDays.isEmpty else {
                draw(text: "No entries logged in this period.", at: CGPoint(x: margin, y: y),
                     font: .systemFont(ofSize: 12), color: .gray, maxWidth: contentWidth)
                return
            }
            drawTable(ctx, dayLogs: loggedDays, startingAt: y)
            drawChartPage(ctx, image: chartImage)
        }
    }

    // MARK: - Pages

    /// Draws the report title and date range, and returns the y position below them.
    private func drawTitle(appName: String, from: Date, to: Date) -> CGFloat {
        let y = draw(text: appName, at: CGPoint(x: margin, y: margin),
                     font: .systemFont(ofSize: 22, weight: .bold), maxWidth: contentWidth)
        return draw(text: "\(formatted(from)) – \(formatted(to))", at: CGPoint(x: margin, y: y + 4),
                    font: .systemFont(ofSize: 12), color: .gray, maxWidth: contentWidth) + 20
    }

    /// Draws one row per logged day. The header row is repeated on every page.
    private func drawTable(
        _ ctx: UIGraphicsPDFRendererContext,
        dayLogs: [DayLog],
        startingAt startY: CGFloat
    ) {
        let rowPadding: CGFloat = 8
        let lineSpacing: CGFloat = 3
        let bottom = pageHeight - margin
        let boldFont = UIFont.systemFont(ofSize: 11, weight: .semibold)
        var y = drawTableHeader(at: startY)

        for log in dayLogs {
            let mealLines = makeMealLines(for: log)
            let mealsHeight = mealLines.reduce(CGFloat(0)) {
                $0 + textHeight($1, width: mealsColumn.width) + lineSpacing
            }

            // Keep a row together when it fits on one page.
            if y + rowPadding * 2 + mealsHeight > bottom {
                ctx.beginPage()
                y = drawTableHeader(at: margin)
            }
            y += rowPadding

            draw(text: formatted(log.date), in: dateColumn, y: y)
            draw(text: caloriesText(log.totalCalories), in: consumedColumn, y: y, font: boldFont)
            draw(text: caloriesText(log.totalCaloriesBurned), in: burnedColumn, y: y, font: boldFont)

            for line in mealLines {
                // Only a row taller than a whole page gets here without enough space.
                if y + textHeight(line, width: mealsColumn.width) > bottom {
                    ctx.beginPage()
                    y = drawTableHeader(at: margin) + rowPadding
                }
                y = draw(line, at: CGPoint(x: mealsColumn.x, y: y), width: mealsColumn.width) + lineSpacing
            }

            y += rowPadding
            drawDivider(at: y)
        }
    }

    /// Draws the shaded header row and returns the y position below it.
    private func drawTableHeader(at y: CGFloat) -> CGFloat {
        let height: CGFloat = 24
        UIColor(white: 0.93, alpha: 1).setFill()
        UIRectFill(CGRect(x: margin, y: y, width: contentWidth, height: height))
        for column in [dateColumn, mealsColumn, consumedColumn, burnedColumn] {
            draw(text: column.title, in: column, y: y + 6, font: .systemFont(ofSize: 10, weight: .semibold))
        }
        return y + height
    }

    /// One line per meal slot, for example "Breakfast: Oats (300), Coffee (5)".
    private func makeMealLines(for log: DayLog) -> [NSAttributedString] {
        let lines = MealSlot.allCases.compactMap { slot -> NSAttributedString? in
            let entries = log.entries(for: slot)
            guard !entries.isEmpty else { return nil }

            let meals = entries
                .map { "\($0.displayName) (\(Int($0.caloriesSnapshot)))" }
                .joined(separator: ", ")
            let line = NSMutableAttributedString(attributedString: attributedText(
                "\(slot.displayName): ", font: .systemFont(ofSize: 11, weight: .semibold)
            ))
            line.append(attributedText(meals, font: .systemFont(ofSize: 11)))
            return line
        }
        return lines.isEmpty ? [attributedText("—", font: .systemFont(ofSize: 11))] : lines
    }

    private func caloriesText(_ calories: Double) -> String {
        calories > 0 ? "\(Int(calories)) kcal" : "—"
    }

    private func drawChartPage(_ ctx: UIGraphicsPDFRendererContext, image: UIImage?) {
        ctx.beginPage()
        var y: CGFloat = margin
        y = draw(text: "Calorie Chart", at: CGPoint(x: margin, y: y),
                 font: .systemFont(ofSize: 20, weight: .bold), maxWidth: contentWidth)
        y += 16
        if let image {
            image.draw(in: CGRect(x: margin, y: y, width: contentWidth, height: chartHeight))
        } else {
            draw(text: "The chart could not be drawn.", at: CGPoint(x: margin, y: y),
                 font: .systemFont(ofSize: 12), color: .gray, maxWidth: contentWidth)
        }
    }

    private func makeChartImage(dayLogs: [DayLog], goal: Double) -> UIImage? {
        let chartData = dayLogs.map {
            DayCalorieData(date: $0.date, label: shortLabel($0.date), calories: $0.totalCalories)
        }

        let chartView = CalorieChartView(data: chartData, goal: goal)
            .padding()
            .frame(width: contentWidth, height: chartHeight)
            .environment(\.colorScheme, .light)

        let renderer = ImageRenderer(content: chartView)
        renderer.scale = 3
        return renderer.uiImage
    }

    // MARK: - Drawing helpers

    private var pageRect: CGRect { CGRect(x: 0, y: 0, width: pageWidth, height: pageHeight) }

    private let textOptions: NSStringDrawingOptions = [.usesLineFragmentOrigin, .usesFontLeading]

    /// Black by default, not `.label`: in dark mode that is white text on a white page.
    private func attributedText(
        _ text: String,
        font: UIFont,
        color: UIColor = .black,
        alignment: NSTextAlignment = .left
    ) -> NSAttributedString {
        let paragraph = NSMutableParagraphStyle()
        paragraph.alignment = alignment
        return NSAttributedString(string: text, attributes: [
            .font: font,
            .foregroundColor: color,
            .paragraphStyle: paragraph
        ])
    }

    private func textHeight(_ text: NSAttributedString, width: CGFloat) -> CGFloat {
        let bounds = text.boundingRect(
            with: CGSize(width: width, height: .greatestFiniteMagnitude),
            options: textOptions,
            context: nil
        )
        return ceil(bounds.height)
    }

    /// Draws the text and returns the y position below it.
    @discardableResult
    private func draw(_ text: NSAttributedString, at point: CGPoint, width: CGFloat) -> CGFloat {
        let height = textHeight(text, width: width)
        text.draw(
            with: CGRect(x: point.x, y: point.y, width: width, height: height),
            options: textOptions,
            context: nil
        )
        return point.y + height
    }

    @discardableResult
    private func draw(
        text: String,
        at point: CGPoint,
        font: UIFont,
        color: UIColor = .black,
        maxWidth: CGFloat
    ) -> CGFloat {
        draw(attributedText(text, font: font, color: color), at: point, width: maxWidth)
    }

    private func draw(
        text: String,
        in column: Column,
        y: CGFloat,
        font: UIFont = .systemFont(ofSize: 11)
    ) {
        draw(
            attributedText(text, font: font, alignment: column.alignment),
            at: CGPoint(x: column.x, y: y),
            width: column.width
        )
    }

    private func drawDivider(at y: CGFloat) {
        let path = UIBezierPath()
        path.move(to: CGPoint(x: margin, y: y))
        path.addLine(to: CGPoint(x: pageWidth - margin, y: y))
        UIColor.lightGray.setStroke()
        path.lineWidth = 0.5
        path.stroke()
    }

    private func formatted(_ date: Date) -> String {
        let f = DateFormatter()
        f.dateStyle = .medium
        f.timeStyle = .none
        return f.string(from: date)
    }

    private func shortLabel(_ date: Date) -> String {
        let f = DateFormatter()
        f.dateFormat = "d/M"
        return f.string(from: date)
    }
}
