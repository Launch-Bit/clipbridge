import AppKit

// The custom rows of the menu bar menu: a status header and settings with toggles.
let menuWidth = 300.0

private func label(_ text: String, _ size: Double, _ weight: NSFont.Weight, _ color: NSColor) -> NSTextField {
    let field = NSTextField(labelWithString: text)
    field.font = .systemFont(ofSize: size, weight: weight)
    field.textColor = color
    field.lineBreakMode = .byTruncatingTail
    return field
}

private func circle(_ rect: NSRect, _ color: NSColor) {
    color.setFill()
    NSBezierPath(ovalIn: rect).fill()
}

private func symbol(_ name: String, _ size: Double, _ color: NSColor, in rect: NSRect) {
    let config = NSImage.SymbolConfiguration(pointSize: size, weight: .medium)
        .applying(.init(paletteColors: [color]))
    guard let image = NSImage(systemSymbolName: name, accessibilityDescription: nil)?
        .withSymbolConfiguration(config) else { return }
    let s = image.size
    image.draw(in: NSRect(x: rect.midX - s.width / 2, y: rect.midY - s.height / 2,
                          width: s.width, height: s.height))
}

/// App name with a coloured dot and the connection state under it.
final class HeaderView: NSView {
    private let detail = label("Starting", 11, .regular, .secondaryLabelColor)
    private var dot = NSColor.systemGray

    init() {
        super.init(frame: NSRect(x: 0, y: 0, width: menuWidth, height: 54))
        let title = label("ClipBridge", 14, .semibold, .labelColor)
        title.frame = NSRect(x: 58, y: 27, width: menuWidth - 72, height: 19)
        detail.frame = NSRect(x: 70, y: 9, width: menuWidth - 84, height: 15)
        addSubview(title)
        addSubview(detail)
    }
    required init?(coder: NSCoder) { nil }

    func show(_ text: String, _ color: NSColor) {
        detail.stringValue = text
        detail.toolTip = text
        dot = color
        needsDisplay = true
    }

    override func draw(_ dirtyRect: NSRect) {
        let badge = NSRect(x: 14, y: 10, width: 34, height: 34)
        NSGradient(starting: NSColor(srgbRed: 0.20, green: 0.83, blue: 0.60, alpha: 1),
                   ending: NSColor(srgbRed: 0.15, green: 0.39, blue: 0.92, alpha: 1))!
            .draw(in: NSBezierPath(roundedRect: badge, xRadius: 9, yRadius: 9), angle: -45)
        symbol("arrow.left.arrow.right", 15, .white, in: badge)
        circle(NSRect(x: 59, y: 13, width: 7, height: 7), dot)
    }
}

/// Icon, title, one line of help and a toggle. Clicking anywhere on the row flips it.
final class ToggleRow: NSView {
    var isOn: Bool { didSet { needsDisplay = true; setAccessibilityValue(isOn) } }
    private let icon: String
    private let changed: () -> Void
    private var hovering = false { didSet { needsDisplay = true } }

    init(icon: String, title: String, help: String, isOn: Bool, changed: @escaping () -> Void) {
        self.icon = icon
        self.isOn = isOn
        self.changed = changed
        super.init(frame: NSRect(x: 0, y: 0, width: menuWidth, height: 46))
        let name = label(title, 13, .medium, .labelColor)
        name.frame = NSRect(x: 52, y: 23, width: 190, height: 17)
        let note = label(help, 11, .regular, .secondaryLabelColor)
        note.frame = NSRect(x: 52, y: 7, width: 194, height: 14)
        addSubview(name)
        addSubview(note)
        addTrackingArea(NSTrackingArea(rect: bounds, options: [.mouseEnteredAndExited, .activeAlways],
                                       owner: self))
        setAccessibilityElement(true)
        setAccessibilityRole(.checkBox)
        setAccessibilityLabel(title)
        setAccessibilityValue(isOn)
    }
    required init?(coder: NSCoder) { nil }

    // Labels must not swallow the click.
    override func hitTest(_ point: NSPoint) -> NSView? { super.hitTest(point) == nil ? nil : self }
    override func mouseEntered(with event: NSEvent) { hovering = true }
    override func mouseExited(with event: NSEvent) { hovering = false }
    override func mouseUp(with event: NSEvent) {
        if bounds.contains(convert(event.locationInWindow, from: nil)) { changed() }
    }
    override func accessibilityPerformPress() -> Bool { changed(); return true }

    override func draw(_ dirtyRect: NSRect) {
        if hovering {
            NSColor.labelColor.withAlphaComponent(0.07).setFill()
            NSBezierPath(roundedRect: bounds.insetBy(dx: 6, dy: 1), xRadius: 8, yRadius: 8).fill()
        }
        let badge = NSRect(x: 14, y: 8, width: 30, height: 30)
        circle(badge, isOn ? .systemBlue : NSColor.labelColor.withAlphaComponent(0.12))
        symbol(icon, 13, isOn ? .white : .labelColor, in: badge)

        // Drawn here because NSSwitch looks greyed out inside a menu.
        let track = NSRect(x: menuWidth - 52, y: 13, width: 38, height: 21)
        (isOn ? NSColor.systemGreen : NSColor.labelColor.withAlphaComponent(0.18)).setFill()
        NSBezierPath(roundedRect: track, xRadius: 10.5, yRadius: 10.5).fill()
        let knob = NSRect(x: isOn ? track.maxX - 19 : track.minX + 2, y: track.minY + 2,
                          width: 17, height: 17)
        NSGraphicsContext.saveGraphicsState()
        let shadow = NSShadow()
        shadow.shadowBlurRadius = 2
        shadow.shadowOffset = NSSize(width: 0, height: -1)
        shadow.shadowColor = NSColor.black.withAlphaComponent(0.3)
        shadow.set()
        circle(knob, .white)
        NSGraphicsContext.restoreGraphicsState()
    }
}
