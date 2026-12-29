import AppKit
import ApplicationServices
import Carbon.HIToolbox

/// Opt-in helper that finds and focuses the most likely text input field in the
/// frontmost application before a gesture captures focus, so dictation lands in the
/// right place without the user clicking the field first.
///
/// Pure macOS Accessibility API: no screen recording, no text values, no clipboard.
/// Only roles and geometry are read, and only to rank candidate fields. The frontmost
/// application is never changed — focus is set on a field inside it, so the existing
/// `Focus` stability checks still hold. Apps that expose no editable element (fully
/// custom-drawn surfaces) are left untouched.
enum InputFocus {
    private static let editableRoles: Set<String> = ["AXTextField", "AXTextArea", "AXComboBox", "AXSearchField"]
    private static let maxDepth = 32
    private static let maxNodes = 6000

    static func focusBestInput() {
        guard Focus.allowed, !IsSecureEventInputEnabled(),
              let app = NSWorkspace.shared.frontmostApplication,
              app.processIdentifier != getpid(), !app.isTerminated
        else { return }
        let root = AXUIElementCreateApplication(app.processIdentifier)
        AXUIElementSetMessagingTimeout(root, 0.05)
        enableEnhancedAccessibility(root)
        let candidates = collectEditable(root)
        guard let best = candidates.max(by: { score($0) < score($1) }) else { return }
        _ = focus(best)
    }

    // MARK: - Candidate collection

    private static func collectEditable(_ root: AXUIElement) -> [AXUIElement] {
        var result: [AXUIElement] = []
        var visited = 0
        var queue: [(AXUIElement, Int)] = windows(root).map { ($0, 0) }
        if queue.isEmpty { queue = [(root, 0)] }
        while !queue.isEmpty {
            let (element, depth) = queue.removeFirst()
            visited += 1
            if visited > maxNodes { break }
            if let role = role(element), editableRoles.contains(role), isVisible(element), isEnabled(element) {
                result.append(element)
            }
            guard depth < maxDepth else { continue }
            for child in children(element) { queue.append((child, depth + 1)) }
        }
        return result
    }

    /// Deterministic ranking: multiline text areas (chat/compose) over single-line
    /// fields over search boxes; visible, enabled, larger fields in standard windows
    /// preferred. No model, no heuristics that read content.
    private static func score(_ element: AXUIElement) -> Double {
        var value = 0.0
        switch role(element) {
        case "AXTextArea": value += 100
        case "AXTextField": value += 80
        case "AXComboBox": value += 60
        case "AXSearchField": value += 35
        default: value += 50
        }
        if isFocused(element) { value += 1000 }
        if isEnabled(element) { value += 20 }
        if let rect = frame(element) {
            value += min(Double(rect.width * rect.height) / 50_000.0, 40.0)
        }
        if let window = owningWindow(element), subrole(window) == "AXStandardWindow" {
            value += 30
        }
        return value
    }

    // MARK: - AX helpers

    private static func focus(_ element: AXUIElement) -> Bool {
        if AXUIElementSetAttributeValue(element, kAXFocusedAttribute as CFString, kCFBooleanTrue) == .success {
            return true
        }
        return AXUIElementPerformAction(element, kAXPressAction as CFString) == .success
    }

    private static func attribute(_ element: AXUIElement, _ name: String) -> CFTypeRef? {
        var value: CFTypeRef?
        return AXUIElementCopyAttributeValue(element, name as CFString, &value) == .success ? value : nil
    }

    private static func role(_ element: AXUIElement) -> String? { attribute(element, kAXRoleAttribute as String) as? String }
    private static func subrole(_ element: AXUIElement) -> String? { attribute(element, kAXSubroleAttribute as String) as? String }
    private static func children(_ element: AXUIElement) -> [AXUIElement] {
        (attribute(element, kAXChildrenAttribute as String) as? [AXUIElement]) ?? []
    }
    private static func windows(_ element: AXUIElement) -> [AXUIElement] {
        (attribute(element, kAXWindowsAttribute as String) as? [AXUIElement]) ?? []
    }
    private static func isEnabled(_ element: AXUIElement) -> Bool {
        (attribute(element, kAXEnabledAttribute as String) as? Bool) ?? true
    }
    private static func isFocused(_ element: AXUIElement) -> Bool {
        (attribute(element, kAXFocusedAttribute as String) as? Bool) ?? false
    }
    private static func frame(_ element: AXUIElement) -> CGRect? {
        guard let pos = attribute(element, kAXPositionAttribute as String),
              let sizeValue = attribute(element, kAXSizeAttribute as String) else { return nil }
        var point = CGPoint.zero
        var size = CGSize.zero
        guard AXValueGetValue(pos as! AXValue, .cgPoint, &point),
              AXValueGetValue(sizeValue as! AXValue, .cgSize, &size) else { return nil }
        return CGRect(origin: point, size: size)
    }
    private static func isVisible(_ element: AXUIElement) -> Bool {
        guard let rect = frame(element) else { return false }
        return rect.width > 1 && rect.height > 1
    }
    private static func owningWindow(_ element: AXUIElement) -> AXUIElement? {
        attribute(element, kAXWindowAttribute as String) as! AXUIElement?
    }

    /// Chromium/Electron only expose their web accessibility tree when an assistive
    /// client requests it; setting these makes contenteditable inputs (AXTextArea)
    /// visible. Idempotent and cheap.
    private static func enableEnhancedAccessibility(_ root: AXUIElement) {
        AXUIElementSetAttributeValue(root, "AXEnhancedUserInterface" as CFString, kCFBooleanTrue)
        AXUIElementSetAttributeValue(root, "AXManualAccessibility" as CFString, kCFBooleanTrue)
    }
}