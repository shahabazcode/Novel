import SwiftUI
import UniformTypeIdentifiers

#if os(macOS)
import AppKit
#elseif os(iOS)
import UIKit
#endif

// MARK: - Platform Type Aliases

#if os(macOS)
typealias PlatformFont = NSFont
typealias PlatformColor = NSColor
typealias PlatformTextView = NSTextView
#elseif os(iOS)
typealias PlatformFont = UIFont
typealias PlatformColor = UIColor
typealias PlatformTextView = UITextView
#endif

// MARK: - Export Format

enum ExportFormat: String, CaseIterable, Identifiable {
    case plainText
    case richText
    case markdown

    var id: Self { self }

    var fileExtension: String {
        switch self {
        case .plainText: return "txt"
        case .richText: return "rtf"
        case .markdown: return "md"
        }
    }

    var label: String {
        switch self {
        case .plainText: return "Plain Text (.txt)"
        case .richText: return "Rich Text (.rtf)"
        case .markdown: return "Markdown (.md)"
        }
    }

    var contentType: UTType {
        switch self {
        case .plainText: return .plainText
        case .richText: return .rtf
        case .markdown: return UTType(tag: "md", tagClass: .filenameExtension, conformingTo: .plainText) ?? .plainText
        }
    }
}

// MARK: - Export Document

private struct ExportDocument: FileDocument {
    static var readableContentTypes: [UTType] { [.plainText, .rtf] }

    let data: Data

    func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper {
        FileWrapper(regularFileWithContents: data)
    }

    init(data: Data) {
        self.data = data
    }

    init(configuration: ReadConfiguration) throws {
        data = Data()
    }
}

// MARK: - Rich Text Editor (NSViewRepresentable)

#if os(macOS)

struct RichTextEditor: NSViewRepresentable {
    @Binding var attributedText: NSAttributedString
    var onSelectionChange: (NSTextView) -> Void
    var onTextViewCreated: (NSTextView) -> Void

    func makeCoordinator() -> Coordinator {
        Coordinator(parent: self)
    }

    func makeNSView(context: Context) -> NSScrollView {
        let scrollView = NSScrollView()
        scrollView.hasVerticalScroller = true
        scrollView.hasHorizontalScroller = false
        scrollView.autohidesScrollers = true
        scrollView.borderType = .noBorder
        scrollView.drawsBackground = false

        let textView = NSTextView()
        textView.delegate = context.coordinator
        textView.isRichText = true
        textView.allowsUndo = true
        textView.font = NSFont.systemFont(ofSize: NSFont.systemFontSize)

        textView.minSize = CGSize(width: 0, height: 0)
        textView.maxSize = CGSize(width: CGFloat.greatestFiniteMagnitude, height: CGFloat.greatestFiniteMagnitude)
        textView.isVerticallyResizable = true
        textView.isHorizontallyResizable = false
        textView.textContainer?.containerSize = CGSize(width: scrollView.contentSize.width, height: CGFloat.greatestFiniteMagnitude)
        textView.textContainer?.widthTracksTextView = true
        textView.textContainer?.heightTracksTextView = false
        textView.textStorage?.setAttributedString(attributedText)
        textView.drawsBackground = false
        textView.isContinuousSpellCheckingEnabled = false
        textView.isGrammarCheckingEnabled = false
        textView.isAutomaticSpellingCorrectionEnabled = false
        textView.isAutomaticQuoteSubstitutionEnabled = false
        textView.isAutomaticDashSubstitutionEnabled = false
        textView.isAutomaticTextCompletionEnabled = false

        scrollView.documentView = textView
        context.coordinator.textView = textView

        DispatchQueue.main.async {
            onTextViewCreated(textView)
        }

        return scrollView
    }

    func updateNSView(_ scrollView: NSScrollView, context: Context) {
        guard let textView = scrollView.documentView as? NSTextView else { return }
        if textView.attributedString() != attributedText {
            textView.textStorage?.setAttributedString(attributedText)
        }
    }

    class Coordinator: NSObject, NSTextViewDelegate {
        let parent: RichTextEditor
        weak var textView: NSTextView?

        init(parent: RichTextEditor) {
            self.parent = parent
        }

        func textDidChange(_ notification: Notification) {
            guard let tv = textView else { return }
            parent.attributedText = tv.attributedString()
        }

        func textViewDidChangeSelection(_ notification: Notification) {
            guard let tv = textView else { return }
            parent.onSelectionChange(tv)
        }
    }
}

#elseif os(iOS)

// MARK: - Rich Text Editor (UIViewRepresentable)

struct RichTextEditor: UIViewRepresentable {
    @Binding var attributedText: NSAttributedString
    var onSelectionChange: (UITextView) -> Void
    var onTextViewCreated: (UITextView) -> Void

    func makeCoordinator() -> Coordinator {
        Coordinator(parent: self)
    }

    func makeUIView(context: Context) -> UITextView {
        let textView = UITextView()
        textView.delegate = context.coordinator
        textView.isEditable = true
        textView.isSelectable = true
        textView.isScrollEnabled = true
        textView.alwaysBounceVertical = true
        textView.font = UIFont.systemFont(ofSize: UIFont.systemFontSize)
        textView.backgroundColor = .clear
        textView.textContainerInset = .zero
        textView.contentInset = .zero
        textView.attributedText = attributedText

        context.coordinator.textView = textView

        DispatchQueue.main.async {
            onTextViewCreated(textView)
        }

        return textView
    }

    func updateUIView(_ textView: UITextView, context: Context) {
        if textView.attributedText != attributedText {
            textView.attributedText = attributedText
        }
    }

    class Coordinator: NSObject, UITextViewDelegate {
        let parent: RichTextEditor
        weak var textView: UITextView?

        init(parent: RichTextEditor) {
            self.parent = parent
        }

        func textViewDidChange(_ textView: UITextView) {
            parent.attributedText = textView.attributedText
        }

        func textViewDidChangeSelection(_ textView: UITextView) {
            parent.onSelectionChange(textView)
        }
    }
}

#endif

// MARK: - Notebook Lines Background

struct NotebookLinesView: View {
    var body: some View {
        GeometryReader { _ in
            Canvas { context, size in
                let lineSpacing: CGFloat = 24
                var y: CGFloat = 20

                while y < size.height {
                    var path = Path()
                    path.move(to: CGPoint(x: 0, y: y))
                    path.addLine(to: CGPoint(x: size.width, y: y))
                    context.stroke(path, with: .color(.blue.opacity(0.12)), lineWidth: 0.5)
                    y += lineSpacing
                }

                var marginPath = Path()
                marginPath.move(to: CGPoint(x: 32, y: 0))
                marginPath.addLine(to: CGPoint(x: 32, y: size.height))
                context.stroke(marginPath, with: .color(.red.opacity(0.08)), lineWidth: 1)
            }
        }
        .allowsHitTesting(false)
    }
}

// MARK: - Content View

struct ContentView: View {
    // MARK: - State

    @State private var attributedText = NSAttributedString(string: "")
    @State private var textViewRef: PlatformTextView?
    @State private var showWritingLines = true
    @State private var textColor = Color.primary
    @State private var isDarkMode = true
    @State private var exportFormat: ExportFormat = .plainText
    @State private var isBold = false
    @State private var isItalic = false
    @State private var isUnderline = false
    @State private var isStrikethrough = false
    @State private var isShowingSettings = false
    @State private var showExporter = false
    @State private var exportDoc: ExportDocument?

    var body: some View {
        NavigationStack {
            editorArea
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                #if os(iOS)
                .background {
                    Color.black.opacity(0.001)
                        .onTapGesture { dismissKeyboard() }
                }
                #endif
                #if os(iOS)
                .safeAreaInset(edge: .top) {
                    HStack(spacing: 16) {
                        toolbarButton(systemName: "bold", isActive: isBold, action: toggleBold)
                        toolbarButton(systemName: "italic", isActive: isItalic, action: toggleItalic)
                        toolbarButton(systemName: "underline", isActive: isUnderline, action: toggleUnderline)
                        toolbarButton(systemName: "strikethrough", isActive: isStrikethrough, action: toggleStrikethrough)

                        ColorPicker(selection: $textColor, supportsOpacity: false) {
                            Image(systemName: "paintpalette")
                        }
                        .labelsHidden()
                        .onChange(of: textColor) { _, _ in applyTextColor() }

                        Button(action: { exportDocument() }) {
                            Image(systemName: "square.and.arrow.down")
                        }

                        Button(action: { isShowingSettings = true }) {
                            Image(systemName: "gearshape")
                        }
                    }
                    .buttonStyle(.borderless)
                    .padding(.horizontal)
                    .padding(.vertical, 6)
                    .frame(maxWidth: .infinity, alignment: .trailing)
                    .background(.regularMaterial)
                }
                #else
                .toolbar {
                    ToolbarItemGroup(placement: .primaryAction) {
                        toolbarButton(systemName: "bold", isActive: isBold, action: toggleBold)
                        toolbarButton(systemName: "italic", isActive: isItalic, action: toggleItalic)
                        toolbarButton(systemName: "underline", isActive: isUnderline, action: toggleUnderline)
                        toolbarButton(systemName: "strikethrough", isActive: isStrikethrough, action: toggleStrikethrough)

                        ColorPicker(selection: $textColor, supportsOpacity: false) {
                            Image(systemName: "paintpalette")
                        }
                        .labelsHidden()
                        .onChange(of: textColor) { _, _ in applyTextColor() }

                        Button(action: { exportDocument() }) {
                            Image(systemName: "square.and.arrow.down")
                        }

                        Button(action: { isShowingSettings = true }) {
                            Image(systemName: "gearshape")
                        }
                    }
                }
                #endif
        }
        .preferredColorScheme(isDarkMode ? .dark : .light)
        .fileExporter(
            isPresented: $showExporter,
            document: exportDoc,
            contentType: exportFormat.contentType,
            defaultFilename: "Untitled.\(exportFormat.fileExtension)"
        ) { result in
            if case .failure(let error) = result {
                print("Export error: \(error.localizedDescription)")
            }
        }
        .sheet(isPresented: $isShowingSettings) {
            settingsSheet
        }
    }

    // MARK: - Toolbar Button Builder

    private func toolbarButton(systemName: String, isActive: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: systemName)
                .font(.body)
                .frame(width: 28, height: 28)
        }
        .buttonStyle(.borderless)
        .background(isActive ? Color.accentColor.opacity(0.2) : Color.clear)
        .cornerRadius(4)
    }

    // MARK: - Settings Sheet

    private var settingsSheet: some View {
        NavigationStack {
            Form {
                Section("Writing Aids") {
                    Toggle("Show Writing Lines", isOn: $showWritingLines)
                        .toggleStyle(.switch)
                }

                Section("Appearance") {
                    Toggle("Dark Mode", isOn: $isDarkMode)
                        .toggleStyle(.switch)
                }

                Section("Export") {
                    Picker("Format", selection: $exportFormat) {
                        ForEach(ExportFormat.allCases) { format in
                            Text(format.label).tag(format)
                        }
                    }

                    Button("Export File") {
                        isShowingSettings = false
                        exportDocument()
                    }
                    .buttonStyle(.borderedProminent)
                    .controlSize(.large)
                    .frame(maxWidth: .infinity)
                }
            }
            .formStyle(.grouped)
            #if os(macOS)
            .frame(width: 320)
            .frame(minHeight: 280)
            #endif
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { isShowingSettings = false }
                }
            }
        }
    }

    // MARK: - Editor Area

    private var editorArea: some View {
        ZStack(alignment: .top) {
            if showWritingLines {
                NotebookLinesView()
                    .padding(.horizontal, 2)
            }

            RichTextEditor(
                attributedText: $attributedText,
                onSelectionChange: { tv in updateFormattingState(from: tv) },
                onTextViewCreated: { tv in
                    textViewRef = tv
                    applyTextColor()
                }
            )
            .padding(.horizontal, showWritingLines ? 8 : 4)
            .padding(.vertical, 6)
        }
        .background(editorBackground)
        .clipShape(RoundedRectangle(cornerRadius: 4))
        .padding(4)
    }

    private var editorBackground: Color {
        if isDarkMode {
            #if os(macOS)
            return Color(.textBackgroundColor).opacity(0.85)
            #elseif os(iOS)
            return Color(.systemBackground).opacity(0.85)
            #endif
        }
        #if os(macOS)
        return Color(.textBackgroundColor)
        #elseif os(iOS)
        return Color(.systemBackground)
        #endif
    }

    // MARK: - Formatting Actions

    private func toggleBold() {
        guard let tv = textViewRef else { return }
        let range = tvSelectedRange
        guard range.location != NSNotFound else { return }

        if range.length > 0 {
            #if os(macOS)
            let currentFont = tv.textStorage?.attribute(.font, at: range.location, effectiveRange: nil) as? NSFont ?? NSFont.systemFont(ofSize: NSFont.systemFontSize)
            tv.textStorage?.addAttribute(.font, value: currentFont.togglingBold(), range: range)
            #elseif os(iOS)
            let currentFont = tv.attributedText?.attribute(.font, at: range.location, effectiveRange: nil) as? UIFont ?? UIFont.systemFont(ofSize: UIFont.systemFontSize)
            let mutable = NSMutableAttributedString(attributedString: tv.attributedText ?? NSAttributedString())
            mutable.addAttribute(.font, value: currentFont.togglingBold(), range: range)
            tv.attributedText = mutable
            #endif
            syncAttributedText()
        } else {
            #if os(macOS)
            let current = tv.typingAttributes[.font] as? NSFont ?? NSFont.systemFont(ofSize: NSFont.systemFontSize)
            tv.typingAttributes[.font] = current.togglingBold()
            #elseif os(iOS)
            let current = tv.typingAttributes[.font] as? UIFont ?? UIFont.systemFont(ofSize: UIFont.systemFontSize)
            tv.typingAttributes[.font] = current.togglingBold()
            #endif
        }

        updateFormattingState(from: tv)
    }

    private func toggleItalic() {
        guard let tv = textViewRef else { return }
        let range = tvSelectedRange
        guard range.location != NSNotFound else { return }

        if range.length > 0 {
            #if os(macOS)
            let currentFont = tv.textStorage?.attribute(.font, at: range.location, effectiveRange: nil) as? NSFont ?? NSFont.systemFont(ofSize: NSFont.systemFontSize)
            tv.textStorage?.addAttribute(.font, value: currentFont.togglingItalic(), range: range)
            #elseif os(iOS)
            let currentFont = tv.attributedText?.attribute(.font, at: range.location, effectiveRange: nil) as? UIFont ?? UIFont.systemFont(ofSize: UIFont.systemFontSize)
            let mutable = NSMutableAttributedString(attributedString: tv.attributedText ?? NSAttributedString())
            mutable.addAttribute(.font, value: currentFont.togglingItalic(), range: range)
            tv.attributedText = mutable
            #endif
            syncAttributedText()
        } else {
            #if os(macOS)
            let current = tv.typingAttributes[.font] as? NSFont ?? NSFont.systemFont(ofSize: NSFont.systemFontSize)
            tv.typingAttributes[.font] = current.togglingItalic()
            #elseif os(iOS)
            let current = tv.typingAttributes[.font] as? UIFont ?? UIFont.systemFont(ofSize: UIFont.systemFontSize)
            tv.typingAttributes[.font] = current.togglingItalic()
            #endif
        }

        updateFormattingState(from: tv)
    }

    private func toggleUnderline() {
        guard let tv = textViewRef else { return }
        let range = tvSelectedRange
        guard range.location != NSNotFound else { return }

        if range.length > 0 {
            #if os(macOS)
            let current = tv.textStorage?.attribute(.underlineStyle, at: range.location, effectiveRange: nil) as? Int ?? 0
            tv.textStorage?.addAttribute(.underlineStyle, value: current == 0 ? 1 : 0, range: range)
            #elseif os(iOS)
            let current = tv.attributedText?.attribute(.underlineStyle, at: range.location, effectiveRange: nil) as? Int ?? 0
            let mutable = NSMutableAttributedString(attributedString: tv.attributedText ?? NSAttributedString())
            mutable.addAttribute(.underlineStyle, value: current == 0 ? 1 : 0, range: range)
            tv.attributedText = mutable
            #endif
            syncAttributedText()
        } else {
            let current = tv.typingAttributes[.underlineStyle] as? Int ?? 0
            tv.typingAttributes[.underlineStyle] = current == 0 ? 1 : 0
        }

        updateFormattingState(from: tv)
    }

    private func toggleStrikethrough() {
        guard let tv = textViewRef else { return }
        let range = tvSelectedRange
        guard range.location != NSNotFound else { return }

        if range.length > 0 {
            #if os(macOS)
            let current = tv.textStorage?.attribute(.strikethroughStyle, at: range.location, effectiveRange: nil) as? Int ?? 0
            tv.textStorage?.addAttribute(.strikethroughStyle, value: current == 0 ? 1 : 0, range: range)
            #elseif os(iOS)
            let current = tv.attributedText?.attribute(.strikethroughStyle, at: range.location, effectiveRange: nil) as? Int ?? 0
            let mutable = NSMutableAttributedString(attributedString: tv.attributedText ?? NSAttributedString())
            mutable.addAttribute(.strikethroughStyle, value: current == 0 ? 1 : 0, range: range)
            tv.attributedText = mutable
            #endif
            syncAttributedText()
        } else {
            let current = tv.typingAttributes[.strikethroughStyle] as? Int ?? 0
            tv.typingAttributes[.strikethroughStyle] = current == 0 ? 1 : 0
        }

        updateFormattingState(from: tv)
    }

    private func applyTextColor() {
        guard let tv = textViewRef else { return }
        guard let color = textColor.platformColor else { return }
        let range = tvSelectedRange
        guard range.location != NSNotFound else { return }

        if range.length > 0 {
            #if os(macOS)
            tv.textStorage?.addAttribute(.foregroundColor, value: color, range: range)
            #elseif os(iOS)
            let mutable = NSMutableAttributedString(attributedString: tv.attributedText ?? NSAttributedString())
            mutable.addAttribute(.foregroundColor, value: color, range: range)
            tv.attributedText = mutable
            #endif
            syncAttributedText()
        }

        tv.typingAttributes[.foregroundColor] = color
    }

    // MARK: - Platform Helpers

    private var tvSelectedRange: NSRange {
        #if os(macOS)
        textViewRef?.selectedRange() ?? NSRange(location: NSNotFound, length: 0)
        #elseif os(iOS)
        textViewRef?.selectedRange ?? NSRange(location: NSNotFound, length: 0)
        #endif
    }

    private var tvContentLength: Int {
        #if os(macOS)
        textViewRef?.textStorage?.length ?? 0
        #elseif os(iOS)
        textViewRef?.attributedText?.length ?? 0
        #endif
    }

    private func tvAttrs(at location: Int) -> [NSAttributedString.Key: Any]? {
        #if os(macOS)
        textViewRef?.textStorage?.attributes(at: location, effectiveRange: nil)
        #elseif os(iOS)
        textViewRef?.attributedText?.attributes(at: location, effectiveRange: nil)
        #endif
    }

    private func syncAttributedText() {
        #if os(macOS)
        guard let tv = textViewRef, let storage = tv.textStorage else { return }
        attributedText = NSAttributedString(attributedString: storage)
        #elseif os(iOS)
        guard let tv = textViewRef, let text = tv.attributedText else { return }
        attributedText = text
        #endif
    }

    // MARK: - State Updates

    private func updateFormattingState(from tv: PlatformTextView) {
        let length = tvContentLength
        let range = tvSelectedRange
        let evalLocation: Int

        if length > 0 {
            evalLocation = min(range.location, length - 1)
        } else {
            #if os(macOS)
            let font = tv.typingAttributes[.font] as? PlatformFont ?? PlatformFont.systemFont(ofSize: PlatformFont.systemFontSize)
            isBold = font.traitsContainBold
            isItalic = font.traitsContainItalic
            #elseif os(iOS)
            let font = tv.typingAttributes[.font] as? PlatformFont ?? PlatformFont.systemFont(ofSize: PlatformFont.systemFontSize)
            isBold = font.traitsContainBold
            isItalic = font.traitsContainItalic
            #endif
            isUnderline = (tv.typingAttributes[.underlineStyle] as? Int ?? 0) != 0
            isStrikethrough = (tv.typingAttributes[.strikethroughStyle] as? Int ?? 0) != 0
            if let color = tv.typingAttributes[.foregroundColor] as? PlatformColor {
                textColor = Color(color)
            }
            return
        }

        guard let attrs = tvAttrs(at: evalLocation) else { return }

        if let font = attrs[.font] as? PlatformFont {
            isBold = font.traitsContainBold
            isItalic = font.traitsContainItalic
        }
        isUnderline = (attrs[.underlineStyle] as? Int ?? 0) != 0
        isStrikethrough = (attrs[.strikethroughStyle] as? Int ?? 0) != 0
        if let color = attrs[.foregroundColor] as? PlatformColor {
            textColor = Color(color)
        }
    }

    // MARK: - Keyboard Dismiss

    private func dismissKeyboard() {
        #if os(iOS)
        UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
        #endif
    }

    // MARK: - Export

    private func exportDocument() {
        guard let tv = textViewRef else { return }
        #if os(macOS)
        let content = tv.attributedString()
        #elseif os(iOS)
        let content = tv.attributedText ?? NSAttributedString(string: "")
        #endif

        let data: Data
        switch exportFormat {
        case .plainText, .markdown:
            data = content.string.data(using: .utf8) ?? Data()
        case .richText:
            data = (try? content.data(
                from: NSRange(location: 0, length: content.length),
                documentAttributes: [.documentType: NSAttributedString.DocumentType.rtf]
            )) ?? Data()
        }

        exportDoc = ExportDocument(data: data)
        showExporter = true
    }
}

// MARK: - Platform Font Extensions

#if os(macOS)

private extension NSFont {
    func togglingBold() -> NSFont {
        let isBold = fontDescriptor.symbolicTraits.contains(.bold)
        let manager = NSFontManager.shared
        return isBold ? manager.convert(self, toNotHaveTrait: .boldFontMask) : manager.convert(self, toHaveTrait: .boldFontMask)
    }

    func togglingItalic() -> NSFont {
        let isItalic = fontDescriptor.symbolicTraits.contains(.italic)
        let manager = NSFontManager.shared
        return isItalic ? manager.convert(self, toNotHaveTrait: .italicFontMask) : manager.convert(self, toHaveTrait: .italicFontMask)
    }

    var traitsContainBold: Bool {
        fontDescriptor.symbolicTraits.contains(.bold)
    }

    var traitsContainItalic: Bool {
        fontDescriptor.symbolicTraits.contains(.italic)
    }
}

#elseif os(iOS)

private extension UIFont {
    func togglingBold() -> UIFont {
        let isBold = fontDescriptor.symbolicTraits.contains(.traitBold)
        let sym = fontDescriptor.symbolicTraits
        let newSym: UIFontDescriptor.SymbolicTraits = isBold ? sym.subtracting([.traitBold]) : sym.union([.traitBold])
        guard let desc = fontDescriptor.withSymbolicTraits(newSym) else { return self }
        return UIFont(descriptor: desc, size: pointSize)
    }

    func togglingItalic() -> UIFont {
        let isItalic = fontDescriptor.symbolicTraits.contains(.traitItalic)
        let sym = fontDescriptor.symbolicTraits
        let newSym: UIFontDescriptor.SymbolicTraits = isItalic ? sym.subtracting([.traitItalic]) : sym.union([.traitItalic])
        guard let desc = fontDescriptor.withSymbolicTraits(newSym) else { return self }
        return UIFont(descriptor: desc, size: pointSize)
    }

    var traitsContainBold: Bool {
        fontDescriptor.symbolicTraits.contains(.traitBold)
    }

    var traitsContainItalic: Bool {
        fontDescriptor.symbolicTraits.contains(.traitItalic)
    }
}

#endif

// MARK: - Color to Platform Color

private extension Color {
    var platformColor: PlatformColor? {
        guard let cgColor = cgColor else { return nil }
        #if os(macOS)
        return NSColor(cgColor: cgColor)
        #elseif os(iOS)
        return UIColor(cgColor: cgColor)
        #endif
    }
}
