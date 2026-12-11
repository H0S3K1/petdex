import AppKit
import SwiftUI

private struct SpeechBubbleShape: Shape {
    let cornerRadius: CGFloat
    let tailWidth: CGFloat
    let tailHeight: CGFloat
    let tailOffsetX: CGFloat
    let showTail: Bool

    func path(in rect: CGRect) -> Path {
        let cardHeight = showTail ? max(cornerRadius * 2, rect.height - tailHeight) : rect.height
        let cardRect = CGRect(x: rect.minX, y: rect.minY, width: rect.width, height: cardHeight)
        guard showTail else {
            return Path(roundedRect: cardRect, cornerRadius: cornerRadius, style: .continuous)
        }

        let r = min(cornerRadius, min(cardRect.width, cardRect.height) * 0.5)
        let halfTail = tailWidth * 0.5
        let minCenter = cardRect.minX + r + halfTail + 4
        let maxCenter = cardRect.maxX - r - halfTail - 4
        let tailCenter = min(max(cardRect.midX + tailOffsetX, minCenter), maxCenter)

        var path = Path()
        path.move(to: CGPoint(x: cardRect.minX + r, y: cardRect.minY))
        path.addLine(to: CGPoint(x: cardRect.maxX - r, y: cardRect.minY))
        path.addArc(
            center: CGPoint(x: cardRect.maxX - r, y: cardRect.minY + r),
            radius: r,
            startAngle: .degrees(-90),
            endAngle: .degrees(0),
            clockwise: false
        )
        path.addLine(to: CGPoint(x: cardRect.maxX, y: cardRect.maxY - r))
        path.addArc(
            center: CGPoint(x: cardRect.maxX - r, y: cardRect.maxY - r),
            radius: r,
            startAngle: .degrees(0),
            endAngle: .degrees(90),
            clockwise: false
        )
        path.addLine(to: CGPoint(x: tailCenter + halfTail, y: cardRect.maxY))
        path.addQuadCurve(
            to: CGPoint(x: tailCenter, y: cardRect.maxY + tailHeight),
            control: CGPoint(x: tailCenter + tailWidth * 0.18, y: cardRect.maxY + tailHeight * 0.5 + 1)
        )
        path.addQuadCurve(
            to: CGPoint(x: tailCenter - halfTail, y: cardRect.maxY),
            control: CGPoint(x: tailCenter - tailWidth * 0.18, y: cardRect.maxY + tailHeight * 0.5 + 1)
        )
        path.addLine(to: CGPoint(x: cardRect.minX + r, y: cardRect.maxY))
        path.addArc(
            center: CGPoint(x: cardRect.minX + r, y: cardRect.maxY - r),
            radius: r,
            startAngle: .degrees(90),
            endAngle: .degrees(180),
            clockwise: false
        )
        path.addLine(to: CGPoint(x: cardRect.minX, y: cardRect.minY + r))
        path.addArc(
            center: CGPoint(x: cardRect.minX + r, y: cardRect.minY + r),
            radius: r,
            startAngle: .degrees(180),
            endAngle: .degrees(270),
            clockwise: false
        )
        path.closeSubpath()
        return path
    }
}

private struct BubbleTailShape: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.move(to: CGPoint(x: rect.minX, y: rect.minY))
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.minY))
        path.addQuadCurve(
            to: CGPoint(x: rect.midX, y: rect.maxY),
            control: CGPoint(x: rect.midX + rect.width * 0.18, y: rect.midY + 1)
        )
        path.addQuadCurve(
            to: CGPoint(x: rect.minX, y: rect.minY),
            control: CGPoint(x: rect.midX - rect.width * 0.18, y: rect.midY + 1)
        )
        path.closeSubpath()
        return path
    }
}

private enum AgentLogoLoader {
    private static var cache: [String: NSImage] = [:]

    static func image(for agent: String) -> NSImage? {
        let key = normalizedResourceName(for: agent)
        if let cached = cache[key] {
            return cached
        }
        if let url = Bundle.module.url(forResource: key, withExtension: "png", subdirectory: "agents"),
           let img = NSImage(contentsOf: url)
        {
            cache[key] = img
            return img
        }
        if let fallbackUrl = Bundle.module.url(forResource: "fallback", withExtension: "png", subdirectory: "agents"),
           let img = NSImage(contentsOf: fallbackUrl)
        {
            cache[key] = img
            return img
        }
        return nil
    }

    private static func normalizedResourceName(for agent: String) -> String {
        switch agent.lowercased() {
        case "claude-code", "claude_code": return "claude-code"
        case "codex": return "codex"
        case "gemini", "gemini-cli": return "gemini"
        case "opencode": return "opencode-light"
        case "qoder": return "qoder"
        case "kimi-code", "kimi_code": return "kimi-code"
        case "codebuddy": return "codebuddy"
        case "omp": return "omp"
        case "hermes": return "hermes"
        case "herdr": return "herdr"
        case "antigravity": return "antigravity"
        default: return "fallback"
        }
    }
}

private func bubbleCardHeight(textSize: Double, maxLines: Int) -> CGFloat {
    let clampedLines = max(1, min(maxLines, 5))
    let clampedSize = max(10.0, min(textSize, 16.0))
    let baseline: CGFloat = 66
    if clampedLines > 2 || clampedSize > 13.0 {
        let computed = ceil(36.0 + CGFloat(clampedLines) * CGFloat(clampedSize) * 1.42)
        return max(baseline, computed)
    }
    return baseline
}

private func bubblePanelHeight(
    bubbleCount: Int,
    showAllSessions: Bool,
    isExpanded: Bool,
    textSize: Double,
    maxLines: Int,
    maxVisibleExpanded: Int = 4
) -> CGFloat {
    guard bubbleCount > 0 else { return 0 }

    let cardHeight = bubbleCardHeight(textSize: textSize, maxLines: maxLines)
    let cardStep = cardHeight + 10
    let verticalPadding: CGFloat = 40
    let expanded = isExpanded && showAllSessions && bubbleCount > 1

    if expanded {
        let visibleCount = min(bubbleCount, maxVisibleExpanded)
        let hasHiddenPill = bubbleCount > maxVisibleExpanded
        let contentHeight = hasHiddenPill
            ? CGFloat(visibleCount) * cardStep + 32
            : CGFloat(visibleCount) * cardStep - 4
        return contentHeight + verticalPadding
    }

    let collapsedRise: CGFloat
    if !showAllSessions || bubbleCount == 1 {
        collapsedRise = 7
    } else if bubbleCount == 2 {
        collapsedRise = 17
    } else {
        collapsedRise = 26
    }
    return cardHeight + collapsedRise + verticalPadding
}

private final class BubblePanelModel: ObservableObject {
    @Published var bubbles: [ActiveBubble] = []
    @Published var showAllSessions: Bool = true
    @Published var isExpanded: Bool = false
    @Published var textSize: Double = 12.2
    @Published var maxLines: Int = 2
    @Published var bubbleTheme: BubbleTheme = .light
    @Published var tailOffsetX: CGFloat = 0
}

private struct PetdexBubbleCardView: View {
    let bubble: ActiveBubble
    let showTail: Bool
    let extraCount: Int
    let isBackCard: Bool
    let textSize: Double
    let maxLines: Int
    let theme: BubbleTheme
    let tailOffsetX: CGFloat
    let onSelect: () -> Void
    let onDismiss: () -> Void

    private let whiteTop = Color.white
    private let pearlBottom = Color(red: 0.961, green: 0.973, blue: 1.0)
    private let lipTint = Color(red: 0.835, green: 0.867, blue: 0.961)
    private let darkTop = Color(red: 0.133, green: 0.153, blue: 0.220)
    private let darkBottom = Color(red: 0.082, green: 0.098, blue: 0.153)
    private let darkLipTint = Color(red: 0.039, green: 0.047, blue: 0.086)
    private let cobaltRim = Color(red: 0.231, green: 0.349, blue: 0.949)
    private let navyInk = Color(red: 0.082, green: 0.118, blue: 0.278)
    private let navyMuted = Color(red: 0.329, green: 0.388, blue: 0.569)
    private let voltYellow = Color(red: 1.0, green: 0.898, blue: 0.420)

    private var isNeedsInput: Bool {
        let normalized = bubble.status.lowercased()
        return normalized == "needs_input" || normalized == "needs-input"
    }

    private var primaryTextColor: Color {
        switch theme {
        case .light:
            return navyInk
        case .dark, .transparent:
            return Color(red: 0.965, green: 0.973, blue: 1.0)
        }
    }

    private var mutedIconColor: Color {
        switch theme {
        case .light:
            return navyMuted
        case .dark:
            return Color(red: 0.67, green: 0.72, blue: 0.85)
        case .transparent:
            return Color.white.opacity(0.84)
        }
    }

    private var dismissButtonFill: Color {
        switch theme {
        case .light:
            return cobaltRim.opacity(0.08)
        case .dark:
            return Color.white.opacity(0.10)
        case .transparent:
            return Color.white.opacity(0.16)
        }
    }

    private var clampedTailOffsetX: CGFloat {
        min(max(tailOffsetX, -104.0), 104.0)
    }

    private var cardHeight: CGFloat {
        bubbleCardHeight(textSize: textSize, maxLines: maxLines)
    }

    var body: some View {
        let bubbleShape = SpeechBubbleShape(
            cornerRadius: 18,
            tailWidth: 14,
            tailHeight: 7,
            tailOffsetX: clampedTailOffsetX,
            showTail: showTail
        )

        ZStack(alignment: .top) {
            if theme == .transparent {
                bubbleShape
                    .fill(
                        LinearGradient(
                            colors: [
                                Color(red: 0.055, green: 0.075, blue: 0.125).opacity(isBackCard ? 0.36 : 0.48),
                                Color(red: 0.035, green: 0.050, blue: 0.095).opacity(isBackCard ? 0.32 : 0.42),
                            ],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )
                    .shadow(
                        color: Color.black.opacity(isBackCard ? 0.12 : 0.24),
                        radius: isBackCard ? 5 : 9,
                        x: 0,
                        y: isBackCard ? 2 : 4
                    )

                bubbleShape
                    .stroke(
                        LinearGradient(
                            colors: [
                                Color.white.opacity(0.32),
                                Color.white.opacity(0.12),
                            ],
                            startPoint: .top,
                            endPoint: .bottom
                        ),
                        lineWidth: 1.15
                    )
            }

            VStack(spacing: 0) {
                VStack(alignment: .leading, spacing: 5) {
                    HStack(spacing: 6) {
                        if let logo = AgentLogoLoader.image(for: bubble.agent) {
                            Image(nsImage: logo)
                                .resizable()
                                .interpolation(.high)
                                .aspectRatio(contentMode: .fit)
                                .frame(width: 15, height: 15)
                                .clipShape(RoundedRectangle(cornerRadius: 3.5, style: .continuous))
                        } else {
                            Circle()
                                .fill(bubble.statusColor)
                                .frame(width: 8, height: 8)
                        }

                        Text(bubble.agentDisplayName)
                            .font(.system(size: 10.5, weight: .bold, design: .rounded))
                            .foregroundColor(primaryTextColor)

                        Circle()
                            .fill(bubble.statusColor)
                            .frame(width: 6.5, height: 6.5)

                        if isNeedsInput {
                            Text("INPUT")
                                .font(.system(size: 8.5, weight: .bold, design: .monospaced))
                                .foregroundColor(navyInk)
                                .padding(.horizontal, 5)
                                .padding(.vertical, 1.5)
                                .background(Capsule().fill(voltYellow))
                        }

                        if extraCount > 0 {
                            Text("+\(extraCount)")
                                .font(.system(size: 8.5, weight: .bold, design: .monospaced))
                                .foregroundColor(.white)
                                .padding(.horizontal, 5.5)
                                .padding(.vertical, 1.5)
                                .background(Capsule().fill(cobaltRim))
                        }

                        Spacer(minLength: 4)

                        Button(action: onDismiss) {
                            Image(systemName: "xmark")
                                .font(.system(size: 8.5, weight: .bold))
                                .foregroundColor(mutedIconColor)
                                .frame(width: 18, height: 18)
                                .background(
                                    Circle()
                                        .fill(dismissButtonFill)
                                )
                        }
                        .buttonStyle(.plain)
                        .help("Dismiss bubble")
                    }

                    Text(bubble.summary.isEmpty ? bubble.statusDisplayName : bubble.summary)
                        .font(.system(size: textSize, weight: .medium, design: .rounded))
                        .foregroundColor(primaryTextColor)
                        .lineLimit(maxLines)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
                .shadow(
                    color: theme == .transparent ? Color.black.opacity(0.45) : .clear,
                    radius: 1.5,
                    x: 0,
                    y: 1
                )
                .padding(.horizontal, 13)
                .padding(.vertical, 9.5)
                .frame(width: 264, height: cardHeight, alignment: .topLeading)
                .background {
                    if theme != .transparent {
                        let topFill = theme == .dark ? darkTop : whiteTop
                        let bottomFill = theme == .dark ? darkBottom : pearlBottom
                        let lip = theme == .dark ? darkLipTint : lipTint
                        let topStroke = theme == .dark ? Color.white.opacity(0.16) : Color.white.opacity(0.95)
                        let bottomStroke = theme == .dark ? cobaltRim.opacity(0.36) : cobaltRim.opacity(0.18)
                        let shadowColor = theme == .dark ? Color.black : navyInk

                        ZStack {
                            RoundedRectangle(cornerRadius: 18, style: .continuous)
                                .fill(lip)
                                .offset(y: 2)
                                .shadow(
                                    color: shadowColor.opacity(isBackCard ? 0.14 : (theme == .dark ? 0.34 : 0.14)),
                                    radius: isBackCard ? 5 : 9,
                                    x: 0,
                                    y: isBackCard ? 2 : 4
                                )

                            RoundedRectangle(cornerRadius: 18, style: .continuous)
                                .fill(
                                    LinearGradient(
                                        colors: [topFill, bottomFill],
                                        startPoint: .top,
                                        endPoint: .bottom
                                    )
                                )

                            RoundedRectangle(cornerRadius: 18, style: .continuous)
                                .strokeBorder(
                                    LinearGradient(
                                        colors: [topStroke, bottomStroke],
                                        startPoint: .top,
                                        endPoint: .bottom
                                    ),
                                    lineWidth: 1.2
                                )
                        }
                    }
                }
                .contentShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                .onTapGesture {
                    onSelect()
                }

                if showTail {
                    if theme == .transparent {
                        Color.clear
                            .frame(width: 14, height: 7)
                    } else {
                        let tailFill = theme == .dark ? darkBottom : pearlBottom
                        let tailLip = theme == .dark ? darkLipTint : lipTint

                        ZStack {
                            BubbleTailShape()
                                .fill(tailLip)
                                .frame(width: 14, height: 7)
                                .offset(y: 1.5)

                            BubbleTailShape()
                                .fill(tailFill)
                                .frame(width: 14, height: 7)
                        }
                        .offset(x: clampedTailOffsetX, y: -1)
                    }
                }
            }
        }
        .frame(width: 264, height: showTail ? cardHeight + (theme == .transparent ? 7 : 6) : cardHeight, alignment: .top)
    }
}

private struct PetdexBubbleDeckView: View {
    @ObservedObject var model: BubblePanelModel
    let onHoverChanged: (Bool) -> Void
    let onSelectBubble: (ActiveBubble) -> Void
    let onDismiss: (ActiveBubble) -> Void

    private let cobaltRim = Color(red: 0.231, green: 0.349, blue: 0.949)
    private let maxVisibleExpanded = 4

    private var cardHeight: CGFloat {
        bubbleCardHeight(textSize: model.textSize, maxLines: model.maxLines)
    }

    private var cardStep: CGFloat {
        cardHeight + 10
    }

    private var deckHeight: CGFloat {
        bubblePanelHeight(
            bubbleCount: model.bubbles.count,
            showAllSessions: model.showAllSessions,
            isExpanded: model.isExpanded,
            textSize: model.textSize,
            maxLines: model.maxLines,
            maxVisibleExpanded: maxVisibleExpanded
        )
    }

    private var visibleBubbles: [ActiveBubble] {
        Array(model.bubbles.prefix(maxVisibleExpanded))
    }

    private var hiddenCount: Int {
        max(0, model.bubbles.count - maxVisibleExpanded)
    }

    private var expanded: Bool {
        model.isExpanded && model.showAllSessions && model.bubbles.count > 1
    }

    var body: some View {
        ZStack(alignment: .bottom) {
            if expanded && hiddenCount > 0 {
                Text("+\(hiddenCount) MORE SESSIONS")
                    .font(.system(size: 8.5, weight: .bold, design: .monospaced))
                    .foregroundColor(.white)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 3)
                    .background(Capsule().fill(cobaltRim))
                    .offset(y: -CGFloat(visibleBubbles.count) * cardStep - 12)
                    .transition(.opacity.combined(with: .scale(scale: 0.9)))
            }

            ForEach(Array(visibleBubbles.enumerated()), id: \.element.sessionId) { index, bubble in
                let isFront = index == 0
                let collapsedOffsetY: CGFloat = {
                    if !model.showAllSessions { return 0 }
                    if index == 0 { return 0 }
                    if index == 1 { return -11 }
                    if index == 2 { return -20 }
                    return -26
                }()
                let collapsedScale: CGFloat = {
                    if !model.showAllSessions { return 1.0 }
                    if index == 0 { return 1.0 }
                    if index == 1 { return 0.94 }
                    if index == 2 { return 0.88 }
                    return 0.82
                }()
                let collapsedOpacity: Double = {
                    if !model.showAllSessions { return isFront ? 1.0 : 0.0 }
                    if index == 0 { return 1.0 }
                    if index == 1 { return 0.90 }
                    if index == 2 { return 0.74 }
                    return 0.0
                }()

                let tailLift: CGFloat = isFront ? 0 : -6
                let yOffset = (expanded ? -CGFloat(index) * cardStep : collapsedOffsetY) + tailLift
                let scale = expanded ? 1.0 : collapsedScale
                let opacity = expanded ? 1.0 : collapsedOpacity

                PetdexBubbleCardView(
                    bubble: bubble,
                    showTail: isFront,
                    extraCount: (!expanded && isFront && model.bubbles.count > 1) ? model.bubbles.count - 1 : 0,
                    isBackCard: !expanded && !isFront,
                    textSize: model.textSize,
                    maxLines: model.maxLines,
                    theme: model.bubbleTheme,
                    tailOffsetX: model.tailOffsetX,
                    onSelect: {
                        onSelectBubble(bubble)
                    },
                    onDismiss: {
                        onDismiss(bubble)
                    }
                )
                .scaleEffect(scale, anchor: .top)
                .offset(y: yOffset)
                .opacity(opacity)
                .zIndex(Double(maxVisibleExpanded - index))
                .allowsHitTesting(expanded || isFront)
            }
        }
        .padding(.horizontal, 22)
        .padding(.bottom, 16)
        .padding(.top, 24)
        .frame(width: 312, height: deckHeight, alignment: .bottom)
        .animation(.spring(response: 0.36, dampingFraction: 0.74), value: expanded)
        .animation(.spring(response: 0.32, dampingFraction: 0.78), value: model.bubbles)
        .onHover { hovering in
            onHoverChanged(hovering)
        }
    }
}

final class PetdexBubblePanel: NSPanel {
    private let model = BubblePanelModel()
    private var hostingView: NSHostingView<PetdexBubbleDeckView>?
    private weak var anchorWindow: NSWindow?
    private var resizeObserver: NSObjectProtocol?
    private var moveObserver: NSObjectProtocol?
    private var collapseWorkItem: DispatchWorkItem?
    private var shrinkWorkItem: DispatchWorkItem?
    private var bubblesEnabled = true
    var onSelectBubble: ((ActiveBubble) -> Void)?
    var onDismiss: ((ActiveBubble) -> Void)?

    private let panelWidth: CGFloat = 312

    init() {
        super.init(
            contentRect: NSRect(origin: .zero, size: NSSize(width: 312, height: 376)),
            styleMask: [.borderless, .nonactivatingPanel],
            backing: .buffered,
            defer: false
        )
        level = NSWindow.Level(rawValue: NSWindow.Level.screenSaver.rawValue + 1)
        collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .stationary, .ignoresCycle]
        isFloatingPanel = true
        worksWhenModal = true
        isOpaque = false
        backgroundColor = .clear
        hasShadow = false
        hidesOnDeactivate = false
        ignoresMouseEvents = false
        becomesKeyOnlyIfNeeded = true
        acceptsMouseMovedEvents = true
    }

    deinit {
        detachAnchorObservers()
    }

    override var canBecomeKey: Bool { false }
    override var canBecomeMain: Bool { false }

    func attach(to window: NSWindow) {
        detachAnchorObservers()
        anchorWindow = window

        resizeObserver = NotificationCenter.default.addObserver(
            forName: NSWindow.didResizeNotification,
            object: window,
            queue: .main
        ) { [weak self] _ in
            self?.reposition()
        }
        moveObserver = NotificationCenter.default.addObserver(
            forName: NSWindow.didMoveNotification,
            object: window,
            queue: .main
        ) { [weak self] _ in
            self?.reposition()
        }
    }

    func setAlwaysOnTop(_ enabled: Bool) {
        level = enabled
            ? NSWindow.Level(rawValue: NSWindow.Level.screenSaver.rawValue + 1)
            : .normal
    }

    func update(
        bubbles: [ActiveBubble],
        showAllSessions: Bool,
        enabled: Bool,
        interactive: Bool = true,
        anchorVisible: Bool,
        textSize: Double = 12.2,
        maxLines: Int = 2,
        theme: BubbleTheme = .light
    ) {
        bubblesEnabled = enabled
        ignoresMouseEvents = !interactive
        acceptsMouseMovedEvents = interactive

        guard enabled, anchorVisible, !bubbles.isEmpty else {
            collapseWorkItem?.cancel()
            collapseWorkItem = nil
            shrinkWorkItem?.cancel()
            shrinkWorkItem = nil
            model.bubbles = []
            model.isExpanded = false
            if let anchorWindow {
                anchorWindow.removeChildWindow(self)
            }
            orderOut(nil)
            return
        }

        ensureHostingView()

        let clampedTextSize = PetdexSettingsStore.clampBubbleTextSize(textSize)
        let clampedMaxLines = PetdexSettingsStore.clampBubbleMaxLines(maxLines)

        if model.bubbles != bubbles {
            model.bubbles = bubbles
        }
        if model.showAllSessions != showAllSessions {
            model.showAllSessions = showAllSessions
        }
        if model.textSize != clampedTextSize {
            model.textSize = clampedTextSize
        }
        if model.maxLines != clampedMaxLines {
            model.maxLines = clampedMaxLines
        }
        if model.bubbleTheme != theme {
            model.bubbleTheme = theme
        }
        if (!interactive || bubbles.count <= 1) && model.isExpanded {
            collapseWorkItem?.cancel()
            collapseWorkItem = nil
            model.isExpanded = false
        }

        syncPanelSize(deferShrink: false)
        if let anchorWindow, parent !== anchorWindow {
            anchorWindow.addChildWindow(self, ordered: .above)
        }
        if !isVisible {
            orderFrontRegardless()
        }
    }

    private func targetPanelSize() -> NSSize {
        NSSize(
            width: panelWidth,
            height: max(
                1,
                bubblePanelHeight(
                    bubbleCount: model.bubbles.count,
                    showAllSessions: model.showAllSessions,
                    isExpanded: model.isExpanded,
                    textSize: model.textSize,
                    maxLines: model.maxLines
                )
            )
        )
    }

    private func syncPanelSize(deferShrink: Bool) {
        let targetSize = targetPanelSize()
        shrinkWorkItem?.cancel()
        shrinkWorkItem = nil

        if targetSize.height < frame.height, deferShrink {
            let item = DispatchWorkItem { [weak self] in
                guard let self, !self.model.bubbles.isEmpty else { return }
                let latestSize = self.targetPanelSize()
                self.reposition(targetSize: latestSize)
            }
            shrinkWorkItem = item
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.34, execute: item)
        } else {
            reposition(targetSize: targetSize)
        }
    }

    private func ensureHostingView() {
        guard hostingView == nil else { return }
        let deck = PetdexBubbleDeckView(
            model: model,
            onHoverChanged: { [weak self] hovering in
                self?.handleHoverChange(hovering)
            },
            onSelectBubble: { [weak self] bubble in
                self?.onSelectBubble?(bubble)
            },
            onDismiss: { [weak self] bubble in
                self?.onDismiss?(bubble)
            }
        )
        let view = NSHostingView(rootView: deck)
        view.wantsLayer = true
        view.layer?.backgroundColor = NSColor.clear.cgColor
        contentView = view
        hostingView = view
    }

    private func handleHoverChange(_ hovering: Bool) {
        collapseWorkItem?.cancel()
        collapseWorkItem = nil

        guard !ignoresMouseEvents, model.bubbles.count > 1, model.showAllSessions else { return }

        if hovering {
            if !model.isExpanded {
                withAnimation(.spring(response: 0.36, dampingFraction: 0.74)) {
                    model.isExpanded = true
                }
                syncPanelSize(deferShrink: false)
            }
        } else if model.isExpanded {
            let item = DispatchWorkItem { [weak self] in
                guard let self, self.model.isExpanded else { return }
                withAnimation(.spring(response: 0.34, dampingFraction: 0.78)) {
                    self.model.isExpanded = false
                }
                self.syncPanelSize(deferShrink: true)
            }
            collapseWorkItem = item
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.30, execute: item)
        }
    }

    func reposition(targetSize: NSSize? = nil) {
        guard let anchorWindow, !model.bubbles.isEmpty, bubblesEnabled, anchorWindow.isVisible else {
            return
        }

        let petFrame = anchorWindow.frame
        let bubbleSize = targetSize ?? frame.size
        var originX = round(petFrame.midX - bubbleSize.width * 0.5)
        let headOverlap = min(10.0, max(6.0, round(petFrame.height * 0.04)))
        var originY = round(petFrame.maxY - headOverlap)

        if let screenFrame = (anchorWindow.screen ?? NSScreen.main)?.visibleFrame {
            originX = min(max(originX, screenFrame.minX + 4.0), screenFrame.maxX - bubbleSize.width - 4.0)
            let visibleCardHeight: CGFloat = 112.0
            originY = min(originY, screenFrame.maxY - visibleCardHeight - 4.0)
        }

        let nextFrame = NSRect(origin: NSPoint(x: originX, y: originY), size: bubbleSize)
        if frame != nextFrame {
            setFrame(nextFrame, display: true)
        }

        let bubbleCenterX = originX + bubbleSize.width * 0.5
        let rawTailOffset = petFrame.midX - bubbleCenterX
        let maxTailOffset: CGFloat = 104.0
        let clampedTailOffset = min(max(rawTailOffset, -maxTailOffset), maxTailOffset)
        if abs(model.tailOffsetX - clampedTailOffset) > 0.25 {
            model.tailOffsetX = clampedTailOffset
        }
    }

    private func detachAnchorObservers() {
        collapseWorkItem?.cancel()
        collapseWorkItem = nil
        shrinkWorkItem?.cancel()
        shrinkWorkItem = nil
        if let resizeObserver {
            NotificationCenter.default.removeObserver(resizeObserver)
            self.resizeObserver = nil
        }
        if let moveObserver {
            NotificationCenter.default.removeObserver(moveObserver)
            self.moveObserver = nil
        }
        if let anchorWindow {
            anchorWindow.removeChildWindow(self)
        }
    }
}
