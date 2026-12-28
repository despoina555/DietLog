import SwiftData
import SwiftUI
import Testing
import UIKit
@testable import DietLog

/// Shows a real view in a window, and lets a test read it, tap it and type into it.
///
/// Elements are found by accessibility label, the same way VoiceOver finds them. Every lookup waits for the
/// element to appear, so tests need no fixed delays.
@MainActor
final class Screen {
    struct NotFound: Error, CustomStringConvertible {
        let description: String
    }

    let container: ModelContainer
    /// Backs `@AppStorage`, so tests do not change the app's real settings.
    let defaults: UserDefaults
    private let window: UIWindow
    /// Closed screens can briefly stay in memory, and SwiftData crashes when a `@Query` outlives its container.
    /// The app never closes its container, so keep them all here for the same effect.
    private static var openContainers: [ModelContainer] = []

    var context: ModelContext { container.mainContext }

    init(_ container: ModelContainer, @ViewBuilder content: () -> some View) throws {
        Self.enableAccessibility()
        Self.openContainers.append(container)
        self.container = container
        let suiteName = "ScreenTests-\(UUID().uuidString)"
        defaults = try #require(UserDefaults(suiteName: suiteName))
        defaults.removePersistentDomain(forName: suiteName)

        let catalog = ActivityCatalog()
        catalog.loadIfNeeded()

        let scene = try #require(UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first)
        window = UIWindow(windowScene: scene)
        // Taller than a phone, because lists only create the rows that are visible.
        window.frame = CGRect(x: 0, y: 0, width: 402, height: 2000)
        UIView.setAnimationsEnabled(false)
        window.rootViewController = UIHostingController(
            rootView: content()
                .modelContainer(container)
                .environment(catalog)
                .defaultAppStorage(defaults)
        )
        window.makeKeyAndVisible()
    }

    /// Removes the window. Call it at the end of a test.
    func close() {
        window.rootViewController?.dismiss(animated: false)
        window.isHidden = true
        window.rootViewController = nil
    }

    // MARK: - Reading

    /// Labels of everything on the front-most screen or sheet.
    var labels: [String] { elements().compactMap(\.accessibilityLabel) }

    func shows(_ text: String) -> Bool {
        labels.contains { $0.contains(text) } || fields().contains { $0.text == text }
    }

    func waitFor(_ text: String, sourceLocation: SourceLocation = #_sourceLocation) async throws {
        try await wait("\"\(text)\" to appear", sourceLocation) { self.shows(text) ? true : nil }
    }

    func waitUntilGone(_ text: String, sourceLocation: SourceLocation = #_sourceLocation) async throws {
        try await wait("\"\(text)\" to disappear", sourceLocation) { self.shows(text) ? nil : true }
    }

    func waitUntil(
        _ what: String,
        sourceLocation: SourceLocation = #_sourceLocation,
        _ condition: @escaping () throws -> Bool
    ) async throws {
        try await wait(what, sourceLocation) { try condition() ? true : nil }
    }

    func isEnabled(_ label: String) async throws -> Bool {
        let button = try await button(label, index: 0, #_sourceLocation)
        return !button.accessibilityTraits.contains(.notEnabled)
    }

    func fieldText(_ placeholder: String) async throws -> String {
        try await field(placeholder, #_sourceLocation).text ?? ""
    }

    // MARK: - Acting

    /// Taps a button. An exact label match wins over a partial one.
    func tap(_ label: String, index: Int = 0, sourceLocation: SourceLocation = #_sourceLocation) async throws {
        let button = try await button(label, index: index, sourceLocation)
        #expect(!button.accessibilityTraits.contains(.notEnabled), "\(label) is disabled", sourceLocation: sourceLocation)
        _ = button.accessibilityActivate()
        await settle()
    }

    /// Replaces the text of the field that has this placeholder.
    func type(
        _ text: String, into placeholder: String, sourceLocation: SourceLocation = #_sourceLocation
    ) async throws {
        let field = try await field(placeholder, sourceLocation)
        field.becomeFirstResponder()
        field.selectAll(nil)
        if text.isEmpty { field.deleteBackward() } else { field.insertText(text) }
        await settle()
        // Number fields only update their value when editing ends. Search has to stay active.
        if !(field is UISearchTextField) {
            field.resignFirstResponder()
            await settle()
        }
    }

    /// Runs a swipe action, such as "Delete", on the row whose label contains `row`.
    func swipe(_ action: String, on row: String, sourceLocation: SourceLocation = #_sourceLocation) async throws {
        let match = try await wait("swipe action \"\(action)\" on \"\(row)\"", sourceLocation) {
            self.rowActions(row).first { $0.name == action }
        }
        if let handler = match.actionHandler {
            _ = handler(match)
        } else {
            _ = (match.target as? NSObject)?.perform(match.selector, with: match)
        }
        await settle()
    }

    func swipeActions(on row: String) -> [String] { rowActions(row).map(\.name) }

    private func rowActions(_ row: String) -> [UIAccessibilityCustomAction] {
        elements()
            .filter { $0.accessibilityLabel?.contains(row) == true }
            .flatMap { $0.accessibilityCustomActions ?? [] }
    }

    func selectSegment(_ title: String, sourceLocation: SourceLocation = #_sourceLocation) async throws {
        let (control, index) = try await wait("segment \"\(title)\"", sourceLocation) {
            for case let control as UISegmentedControl in self.views() {
                for index in 0..<control.numberOfSegments where control.titleForSegment(at: index) == title {
                    return (control, index)
                }
            }
            return nil
        }
        control.selectedSegmentIndex = index
        control.sendActions(for: .valueChanged)
        await settle()
    }

    func setDate(_ date: Date, picker index: Int, sourceLocation: SourceLocation = #_sourceLocation) async throws {
        let picker = try await wait("date picker \(index)", sourceLocation) { () -> UIDatePicker? in
            let pickers = self.views().compactMap { $0 as? UIDatePicker }
            return pickers.indices.contains(index) ? pickers[index] : nil
        }
        picker.date = date
        picker.sendActions(for: .valueChanged)
        await settle()
    }

    // MARK: - Finding

    private var frontView: UIView? {
        var controller = window.rootViewController
        while let presented = controller?.presentedViewController, !presented.isBeingDismissed {
            controller = presented
        }
        return controller?.view
    }

    private func elements() -> [NSObject] {
        var seen = Set<ObjectIdentifier>()
        var found: [NSObject] = []
        func visit(_ object: NSObject) {
            guard seen.insert(ObjectIdentifier(object)).inserted else { return }
            // Lists keep removed rows around as hidden cells, ready for reuse.
            if let view = object as? UIView, view.isHidden || view.alpha == 0 { return }
            if object.isAccessibilityElement { found.append(object) }
            (object.accessibilityElements as? [NSObject])?.forEach(visit)
            (object as? UIView)?.subviews.forEach(visit)
        }
        if let frontView { visit(frontView) }
        return found
    }

    private func views() -> [UIView] {
        func all(_ view: UIView) -> [UIView] { [view] + view.subviews.flatMap(all) }
        return frontView.map(all) ?? []
    }

    private func fields() -> [UITextField] { views().compactMap { $0 as? UITextField } }

    private func button(_ label: String, index: Int, _ location: SourceLocation) async throws -> NSObject {
        try await wait("button \"\(label)\"", location) {
            let buttons = self.elements().filter { $0.accessibilityTraits.contains(.button) }
            let exact = buttons.filter { $0.accessibilityLabel == label }
            let matches = exact.isEmpty
                ? buttons.filter { $0.accessibilityLabel?.contains(label) == true }
                : exact
            return matches.indices.contains(index) ? matches[index] : nil
        }
    }

    private func field(_ placeholder: String, _ location: SourceLocation) async throws -> UITextField {
        try await wait("text field \"\(placeholder)\"", location) {
            self.fields().first { $0.placeholder == placeholder }
        }
    }

    @discardableResult
    private func wait<T>(
        _ what: String, _ location: SourceLocation, _ find: () throws -> T?
    ) async throws -> T {
        let deadline = ContinuousClock.now + .seconds(5)
        while true {
            if let result = try find() { return result }
            guard ContinuousClock.now < deadline else {
                let error = NotFound(description: "Timed out waiting for \(what). On screen: \(labels)")
                Issue.record(error, sourceLocation: location)
                throw error
            }
            try await Task.sleep(for: .milliseconds(20))
        }
    }

    /// Lets SwiftUI process the last action.
    private func settle() async {
        try? await Task.sleep(for: .milliseconds(80))
    }

    /// SwiftUI only builds accessibility elements while an assistive tool is running. This private call turns
    /// that on. It is used by the tests only, and never ships in the app.
    private static func enableAccessibility() {
        guard let library = dlopen("/usr/lib/libAccessibility.dylib", RTLD_NOW),
              let symbol = dlsym(library, "_AXSSetAutomationEnabled")
        else { return }
        unsafeBitCast(symbol, to: (@convention(c) (Int32) -> Void).self)(1)
    }
}

extension Trait where Self == ConditionTrait {
    /// Before iOS 27, SwiftUI does not expose a row's swipe actions in a way these tests can reach.
    static var needsSwipeActions: Self {
        .enabled("Swipe actions can only be tested on iOS 27 or later") {
            if #available(iOS 27, *) { true } else { false }
        }
    }
}

/// Parent of all suites that show views. They share one screen, so they run one at a time.
@MainActor
@Suite(.serialized)
struct ViewTests {}
