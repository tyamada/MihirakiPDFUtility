import CoreGraphics
import Foundation
import PDFKit
import Testing
@testable import MihirakiPDFUtility

@Suite("PDF editor model")
struct PDFEditorModelTests {
    @Test("Tip product identifiers match the StoreKit configuration")
    @MainActor
    func tipProductIdentifiers() {
        #expect(TipManager.productIDs == [
            "supporter_icon_bronze_ut",
            "supporter_icon_silver_ut",
            "supporter_icon_gold_ut"
        ])
        #expect(TipManager.SupporterIcon.bronze.assetName == "TipBronze")
        #expect(TipManager.SupporterIcon.silver.assetName == "TipSilver")
        #expect(TipManager.SupporterIcon.gold.assetName == "TipGold")
    }

    @Test("Tip purchase outcomes compare by value")
    @MainActor
    func tipPurchaseOutcomes() {
        #expect(TipManager.PurchaseOutcome.success == .success)
        #expect(TipManager.PurchaseOutcome.pending != .cancelled)
        #expect(TipManager.RestoreOutcome.restored == .restored)
        #expect(TipManager.RestoreOutcome.noPurchases != .restored)
    }

    @Test("App version information is read from bundle metadata")
    func appVersionInformation() {
        let info = AppVersionInfo(infoDictionary: [
            "CFBundleDisplayName": "Test PDF App",
            "CFBundleName": "Fallback Name",
            "CFBundleShortVersionString": "1.2.3",
            "CFBundleVersion": "45",
            "NSHumanReadableCopyright": "Copyright © Test"
        ])

        #expect(info.appName == "Test PDF App")
        #expect(info.versionNumber == "1.2.3")
        #expect(info.buildNumber == "45")
        #expect(info.copyright == "Copyright © Test")
        #expect(info.license == "MIT License")
    }

    @Test("App version information has safe fallbacks")
    func appVersionInformationFallbacks() {
        let info = AppVersionInfo(infoDictionary: [
            "CFBundleName": "Fallback Name",
            "CFBundleShortVersionString": " ",
            "CFBundleVersion": 7
        ])

        #expect(info.appName == "Fallback Name")
        #expect(info.versionNumber == "-")
        #expect(info.buildNumber == "-")
        #expect(info.copyright == "-")
    }

    @Test("Privacy policy URL resolves correctly per language and falls back to default")
    func privacyPolicyURLs() {
        // Japanese
        #expect(
            AppVersionInfo.privacyPolicyURL(preferredLanguages: ["ja-JP"]) ==
            URL(string: "https://tyamada.github.io/MihirakiPDFUtility/privacy_ja.html")!
        )
        #expect(
            AppVersionInfo.privacyPolicyURL(preferredLanguages: ["ja"]) ==
            URL(string: "https://tyamada.github.io/MihirakiPDFUtility/privacy_ja.html")!
        )

        // Simplified Chinese
        #expect(
            AppVersionInfo.privacyPolicyURL(preferredLanguages: ["zh-Hans"]) ==
            URL(string: "https://tyamada.github.io/MihirakiPDFUtility/privacy_zh_hans.html")!
        )
        #expect(
            AppVersionInfo.privacyPolicyURL(preferredLanguages: ["zh-Hans-CN"]) ==
            URL(string: "https://tyamada.github.io/MihirakiPDFUtility/privacy_zh_hans.html")!
        )
        #expect(
            AppVersionInfo.privacyPolicyURL(preferredLanguages: ["zh-CN"]) ==
            URL(string: "https://tyamada.github.io/MihirakiPDFUtility/privacy_zh_hans.html")!
        )
        #expect(
            AppVersionInfo.privacyPolicyURL(preferredLanguages: ["zh-SG"]) ==
            URL(string: "https://tyamada.github.io/MihirakiPDFUtility/privacy_zh_hans.html")!
        )
        #expect(
            AppVersionInfo.privacyPolicyURL(preferredLanguages: ["zh"]) ==
            URL(string: "https://tyamada.github.io/MihirakiPDFUtility/privacy_zh_hans.html")!
        )

        // Traditional Chinese
        #expect(
            AppVersionInfo.privacyPolicyURL(preferredLanguages: ["zh-Hant"]) ==
            URL(string: "https://tyamada.github.io/MihirakiPDFUtility/privacy_zh_hant.html")!
        )
        #expect(
            AppVersionInfo.privacyPolicyURL(preferredLanguages: ["zh-Hant-TW"]) ==
            URL(string: "https://tyamada.github.io/MihirakiPDFUtility/privacy_zh_hant.html")!
        )
        #expect(
            AppVersionInfo.privacyPolicyURL(preferredLanguages: ["zh-TW"]) ==
            URL(string: "https://tyamada.github.io/MihirakiPDFUtility/privacy_zh_hant.html")!
        )
        #expect(
            AppVersionInfo.privacyPolicyURL(preferredLanguages: ["zh-HK"]) ==
            URL(string: "https://tyamada.github.io/MihirakiPDFUtility/privacy_zh_hant.html")!
        )
        #expect(
            AppVersionInfo.privacyPolicyURL(preferredLanguages: ["zh-MO"]) ==
            URL(string: "https://tyamada.github.io/MihirakiPDFUtility/privacy_zh_hant.html")!
        )

        // Other verified languages
        #expect(
            AppVersionInfo.privacyPolicyURL(preferredLanguages: ["de-DE"]) ==
            URL(string: "https://tyamada.github.io/MihirakiPDFUtility/privacy_de.html")!
        )
        #expect(
            AppVersionInfo.privacyPolicyURL(preferredLanguages: ["fr-FR"]) ==
            URL(string: "https://tyamada.github.io/MihirakiPDFUtility/privacy_fr.html")!
        )

        // English (default)
        #expect(
            AppVersionInfo.privacyPolicyURL(preferredLanguages: ["en-US"]) ==
            URL(string: "https://tyamada.github.io/MihirakiPDFUtility/privacy.html")!
        )

        // Dedicated Italian page
        #expect(
            AppVersionInfo.privacyPolicyURL(preferredLanguages: ["it-IT"]) ==
            URL(string: "https://tyamada.github.io/MihirakiPDFUtility/privacy_it.html")!
        )
        #expect(
            AppVersionInfo.privacyPolicyURL(preferredLanguages: ["it"]) ==
            URL(string: "https://tyamada.github.io/MihirakiPDFUtility/privacy_it.html")!
        )

        // Dedicated Thai page
        #expect(
            AppVersionInfo.privacyPolicyURL(preferredLanguages: ["th-TH"]) ==
            URL(string: "https://tyamada.github.io/MihirakiPDFUtility/privacy_th.html")!
        )
        #expect(
            AppVersionInfo.privacyPolicyURL(preferredLanguages: ["th"]) ==
            URL(string: "https://tyamada.github.io/MihirakiPDFUtility/privacy_th.html")!
        )

        // Fallback for languages without dedicated pages
        #expect(
            AppVersionInfo.privacyPolicyURL(preferredLanguages: ["nl-NL"]) ==
            URL(string: "https://tyamada.github.io/MihirakiPDFUtility/privacy.html")!
        )

        // Instance property resolves without crash
        let info = AppVersionInfo()
        #expect(!info.privacyPolicyURL.absoluteString.isEmpty)
    }

    @Test("Editing without an open document is safely rejected")
    @MainActor
    func operationsWithoutDocument() throws {
        let appendedURL = try makePDF(sizes: [CGSize(width: 100, height: 200)])
        defer { try? FileManager.default.removeItem(at: appendedURL) }

        let model = PDFEditorModel()
        #expect(model.pages.isEmpty)
        #expect(!model.canEdit)
        #expect(!model.canDelete)
        #expect(!model.canMoveEarlier)
        #expect(!model.canMoveLater)
        #expect(!model.canReverseSelection)

        model.rotateSelection(by: 90)
        model.duplicateSelection()
        model.insertBlankPagesBeforeSelection()
        model.insertBlankPagesAfterSelection()
        model.deleteSelection()
        model.moveSelectionToBeginning()
        model.moveSelectionEarlier()
        model.moveSelectionLater()
        model.moveSelectionToEnd()
        model.reverseSelectionOrder()
        model.setViewingPassword("secret")

        #expect(!model.isModified)
        #expect(!model.hasViewingPassword)
        #expect(model.append(appendedURL) == .failed)
        #expect(model.errorMessage != nil)
        #expect(throws: PDFEditorError.self) {
            try model.exportDocument()
        }
        #expect(throws: PDFEditorError.self) {
            try model.exportSelectionDocument()
        }
    }

    @Test("Undo and redo restore document content and selection")
    @MainActor
    func undoAndRedo() throws {
        let url = try makePDF(sizes: [
            CGSize(width: 100, height: 500),
            CGSize(width: 200, height: 500),
            CGSize(width: 300, height: 500)
        ])
        defer { try? FileManager.default.removeItem(at: url) }

        let model = PDFEditorModel()
        model.open(url)
        model.selection = [model.pages[1].id]

        model.moveSelectionEarlier()

        #expect(pageWidths(in: model) == [200, 100, 300])
        #expect(model.canUndo)
        #expect(!model.canRedo)

        model.undo()

        #expect(pageWidths(in: model) == [100, 200, 300])
        #expect(model.selection == [model.pages[1].id])
        #expect(!model.isModified)
        #expect(model.canRedo)

        model.redo()

        #expect(pageWidths(in: model) == [200, 100, 300])
        #expect(model.selection == [model.pages[0].id])
        #expect(model.isModified)
        #expect(model.canUndo)
    }

    @Test("Moving selected pages to either end preserves their relative order")
    @MainActor
    func moveSelectedPagesToEnds() throws {
        let url = try makePDF(sizes: [
            CGSize(width: 100, height: 500),
            CGSize(width: 200, height: 500),
            CGSize(width: 300, height: 500),
            CGSize(width: 400, height: 500)
        ])
        defer { try? FileManager.default.removeItem(at: url) }

        let model = PDFEditorModel()
        model.open(url)
        let selectedIDs = [model.pages[1].id, model.pages[3].id]
        model.selection = Set(selectedIDs)

        model.moveSelectionToBeginning()

        #expect(pageWidths(in: model) == [200, 400, 100, 300])
        #expect(model.pages.prefix(2).map(\.id) == selectedIDs)
        #expect(model.selection == Set(selectedIDs))
        #expect(model.isModified)

        model.moveSelectionToEnd()

        #expect(pageWidths(in: model) == [100, 300, 200, 400])
        #expect(model.pages.suffix(2).map(\.id) == selectedIDs)
        #expect(model.selection == Set(selectedIDs))
    }

    @Test("Reversing selected pages keeps unselected pages in place")
    @MainActor
    func reverseSelectedPages() throws {
        let url = try makePDF(sizes: [
            CGSize(width: 100, height: 500),
            CGSize(width: 200, height: 500),
            CGSize(width: 300, height: 500),
            CGSize(width: 400, height: 500)
        ])
        defer { try? FileManager.default.removeItem(at: url) }

        let model = PDFEditorModel()
        model.open(url)
        model.selection = [model.pages[0].id, model.pages[2].id, model.pages[3].id]

        #expect(model.canReverseSelection)
        model.reverseSelectionOrder()

        #expect(pageWidths(in: model) == [400, 200, 300, 100])
        #expect(model.selection == [model.pages[0].id, model.pages[2].id, model.pages[3].id])
        #expect(model.isModified)
    }

    @Test("Reversing fewer than two pages is not a modification")
    @MainActor
    func reverseSinglePage() throws {
        let url = try makePDF(sizes: [
            CGSize(width: 100, height: 500),
            CGSize(width: 200, height: 500)
        ])
        defer { try? FileManager.default.removeItem(at: url) }

        let model = PDFEditorModel()
        model.open(url)
        model.selection = [model.pages[0].id]

        #expect(!model.canReverseSelection)
        model.reverseSelectionOrder()

        #expect(pageWidths(in: model) == [100, 200])
        #expect(!model.isModified)
    }

    @Test("Exporting a selection includes only selected pages in document order")
    @MainActor
    func exportSelection() throws {
        let url = try makePDF(sizes: [
            CGSize(width: 100, height: 500),
            CGSize(width: 200, height: 500),
            CGSize(width: 300, height: 500)
        ])
        defer { try? FileManager.default.removeItem(at: url) }

        let model = PDFEditorModel()
        model.open(url)
        model.selection = [model.pages[2].id, model.pages[0].id]

        let exported = try model.exportSelectionDocument()
        let reopened = try #require(PDFDocument(data: exported.data))
        let widths = (0..<reopened.pageCount).compactMap {
            reopened.page(at: $0)?.bounds(for: .cropBox).width
        }

        #expect(widths == [100, 300])
        #expect(!model.isModified)
        #expect(model.sourceURL == url)
    }

    @Test("Exporting without a page selection is rejected")
    @MainActor
    func exportEmptySelection() throws {
        let url = try makePDF(sizes: [CGSize(width: 100, height: 500)])
        defer { try? FileManager.default.removeItem(at: url) }

        let model = PDFEditorModel()
        model.open(url)

        #expect(throws: PDFEditorError.self) {
            try model.exportSelectionDocument()
        }
        #expect(!model.isModified)
    }

    @Test("Rotation is normalized to a positive full-circle value", arguments: [
        (input: -90, expected: 270),
        (input: 0, expected: 0),
        (input: 450, expected: 90),
        (input: -450, expected: 270)
    ])
    @MainActor
    func normalizedRotation(input: Int, expected: Int) {
        #expect(PDFEditorModel.normalizedRotation(input) == expected)
    }

    @Test("Rotating pages changes only the selection")
    @MainActor
    func rotateSelectedPages() throws {
        let url = try makePDF(sizes: [
            CGSize(width: 100, height: 200),
            CGSize(width: 200, height: 300),
            CGSize(width: 300, height: 400)
        ])
        defer { try? FileManager.default.removeItem(at: url) }

        let model = PDFEditorModel()
        model.open(url)
        model.selection = [model.pages[0].id, model.pages[2].id]

        model.rotateSelection(by: -90)

        #expect(model.pages.map(\.page.rotation) == [270, 0, 270])
        #expect(model.isModified)
    }

    @Test("A no-op rotation does not modify the document")
    @MainActor
    func noOpRotation() throws {
        let url = try makePDF(sizes: [CGSize(width: 100, height: 200)])
        defer { try? FileManager.default.removeItem(at: url) }

        let model = PDFEditorModel()
        model.open(url)

        model.rotateSelection(by: 90)
        #expect(!model.isModified)

        model.selection = [model.pages[0].id]
        model.rotateSelection(by: 360)
        #expect(model.pages[0].page.rotation == 0)
        #expect(!model.isModified)
    }

    @Test("A successful export clears the modified state until the next edit")
    @MainActor
    func exportStateTransitions() throws {
        let url = try makePDF(sizes: [CGSize(width: 100, height: 200)])
        defer { try? FileManager.default.removeItem(at: url) }

        let model = PDFEditorModel()
        model.open(url)
        model.selection = [model.pages[0].id]
        model.rotateSelection(by: 90)
        #expect(model.isModified)

        _ = try model.exportDocument()
        #expect(model.isModified)

        let exportedURL = FileManager.default.temporaryDirectory
            .appending(path: "Renamed Document")
            .appendingPathExtension("pdf")
        model.didExport(to: exportedURL)
        #expect(!model.isModified)
        #expect(model.sourceURL == exportedURL)
        #expect(model.displayName == "Renamed Document")

        model.rotateSelection(by: 90)
        #expect(model.isModified)
    }

    @Test("Appending a PDF adds all of its pages")
    @MainActor
    func appendPDF() throws {
        let originalURL = try makePDF(sizes: [CGSize(width: 20, height: 20)])
        let appendedURL = try makePDF(sizes: [
            CGSize(width: 20, height: 20),
            CGSize(width: 30, height: 20)
        ])
        defer {
            try? FileManager.default.removeItem(at: originalURL)
            try? FileManager.default.removeItem(at: appendedURL)
        }

        let model = PDFEditorModel()
        model.open(originalURL)
        model.append(appendedURL)

        #expect(model.pages.count == 3)
        #expect(model.isModified)
        #expect(model.errorMessage == nil)
    }

    @Test("Opening an invalid PDF preserves the current document")
    @MainActor
    func invalidPDFPreservesCurrentDocument() throws {
        let originalURL = try makePDF(sizes: [
            CGSize(width: 100, height: 200),
            CGSize(width: 300, height: 400)
        ])
        let invalidURL = FileManager.default.temporaryDirectory
            .appending(path: UUID().uuidString)
            .appendingPathExtension("pdf")
        try Data("Not a PDF".utf8).write(to: invalidURL)
        defer {
            try? FileManager.default.removeItem(at: originalURL)
            try? FileManager.default.removeItem(at: invalidURL)
        }

        let model = PDFEditorModel()
        #expect(model.open(originalURL) == .opened)
        let originalPageIDs = model.pages.map(\.id)

        #expect(model.open(invalidURL) == .failed)
        #expect(model.sourceURL == originalURL)
        #expect(model.pages.map(\.id) == originalPageIDs)
        #expect(pageWidths(in: model) == [100, 300])
        #expect(model.errorMessage != nil)
    }

    @Test("Opening an empty PDF preserves the current document")
    @MainActor
    func emptyPDFPreservesCurrentDocument() throws {
        let originalURL = try makePDF(sizes: [CGSize(width: 100, height: 200)])
        let emptyURL = try makeEmptyPDF()
        defer {
            try? FileManager.default.removeItem(at: originalURL)
            try? FileManager.default.removeItem(at: emptyURL)
        }

        let model = PDFEditorModel()
        model.open(originalURL)
        let originalPageID = model.pages[0].id

        #expect(model.open(emptyURL) == .failed)
        #expect(model.sourceURL == originalURL)
        #expect(model.pages.map(\.id) == [originalPageID])
        #expect(model.errorMessage != nil)
    }

    @Test("Appending an invalid PDF preserves the current document")
    @MainActor
    func invalidPDFAppendPreservesCurrentDocument() throws {
        let originalURL = try makePDF(sizes: [
            CGSize(width: 100, height: 200),
            CGSize(width: 300, height: 400)
        ])
        let invalidURL = FileManager.default.temporaryDirectory
            .appending(path: UUID().uuidString)
            .appendingPathExtension("pdf")
        try Data("Not a PDF".utf8).write(to: invalidURL)
        defer {
            try? FileManager.default.removeItem(at: originalURL)
            try? FileManager.default.removeItem(at: invalidURL)
        }

        let model = PDFEditorModel()
        model.open(originalURL)
        let selectedID = model.pages[1].id
        model.selection = [selectedID]

        #expect(model.append(invalidURL) == .failed)
        #expect(model.sourceURL == originalURL)
        #expect(pageWidths(in: model) == [100, 300])
        #expect(model.selection == [selectedID])
        #expect(!model.isModified)
        #expect(model.errorMessage != nil)
    }

    @Test("A successful append clears an earlier append error")
    @MainActor
    func successfulAppendClearsError() throws {
        let originalURL = try makePDF(sizes: [CGSize(width: 100, height: 200)])
        let appendedURL = try makePDF(sizes: [CGSize(width: 300, height: 400)])
        let invalidURL = FileManager.default.temporaryDirectory
            .appending(path: UUID().uuidString)
            .appendingPathExtension("pdf")
        try Data("Not a PDF".utf8).write(to: invalidURL)
        defer {
            try? FileManager.default.removeItem(at: originalURL)
            try? FileManager.default.removeItem(at: appendedURL)
            try? FileManager.default.removeItem(at: invalidURL)
        }

        let model = PDFEditorModel()
        model.open(originalURL)
        #expect(model.append(invalidURL) == .failed)
        #expect(model.errorMessage != nil)

        #expect(model.append(appendedURL) == .opened)
        #expect(model.errorMessage == nil)
        #expect(pageWidths(in: model) == [100, 300])
    }

    @Test("Requesting a password clears an earlier file error")
    @MainActor
    func passwordRequestClearsError() throws {
        let originalURL = try makePDF(sizes: [CGSize(width: 100, height: 200)])
        let protectedURL = try makeProtectedPDF(
            sizes: [CGSize(width: 300, height: 400)],
            password: "secret"
        )
        let invalidURL = FileManager.default.temporaryDirectory
            .appending(path: UUID().uuidString)
            .appendingPathExtension("pdf")
        try Data("Not a PDF".utf8).write(to: invalidURL)
        defer {
            try? FileManager.default.removeItem(at: originalURL)
            try? FileManager.default.removeItem(at: protectedURL)
            try? FileManager.default.removeItem(at: invalidURL)
        }

        let model = PDFEditorModel()
        model.open(originalURL)
        #expect(model.append(invalidURL) == .failed)
        #expect(model.errorMessage != nil)

        #expect(model.append(protectedURL) == .passwordRequired)
        #expect(model.errorMessage == nil)
        #expect(model.unlockPendingDocument(with: "secret"))
        #expect(pageWidths(in: model) == [100, 300])
    }

    @Test("Opening another PDF resets document-specific state")
    @MainActor
    func openingAnotherPDFResetsState() throws {
        let firstURL = try makePDF(sizes: [
            CGSize(width: 100, height: 200),
            CGSize(width: 200, height: 300)
        ])
        let secondURL = try makePDF(sizes: [CGSize(width: 400, height: 500)])
        defer {
            try? FileManager.default.removeItem(at: firstURL)
            try? FileManager.default.removeItem(at: secondURL)
        }

        let model = PDFEditorModel()
        model.open(firstURL)
        model.selection = [model.pages[0].id]
        model.setViewingPassword("secret")
        model.errorMessage = "Previous error"
        #expect(model.isModified)

        #expect(model.open(secondURL) == .opened)

        #expect(model.sourceURL == secondURL)
        #expect(pageWidths(in: model) == [400])
        #expect(model.selection.isEmpty)
        #expect(!model.hasViewingPassword)
        #expect(!model.isModified)
        #expect(model.errorMessage == nil)
    }

    @Test("Duplicated pages follow their originals and become selected")
    @MainActor
    func duplicatePages() throws {
        let url = try makePDF(sizes: [
            CGSize(width: 200, height: 300),
            CGSize(width: 400, height: 250),
            CGSize(width: 612, height: 792)
        ])
        defer { try? FileManager.default.removeItem(at: url) }

        let model = PDFEditorModel()
        model.open(url)
        model.pages[0].page.rotation = 90
        model.pages[2].page.rotation = 270
        model.selection = [model.pages[0].id, model.pages[2].id]

        model.duplicateSelection()

        #expect(pageWidths(in: model) == [200, 200, 400, 612, 612])
        #expect(model.selection == [model.pages[1].id, model.pages[4].id])
        #expect(model.pages[1].page.rotation == 90)
        #expect(model.pages[4].page.rotation == 270)
        #expect(model.isModified)
    }

    @Test("Blank pages can be inserted before each selected page")
    @MainActor
    func insertBlankPagesBeforeSelection() throws {
        let url = try makePDF(sizes: [
            CGSize(width: 200, height: 300),
            CGSize(width: 400, height: 250),
            CGSize(width: 612, height: 792)
        ])
        defer { try? FileManager.default.removeItem(at: url) }

        let model = PDFEditorModel()
        model.open(url)
        model.pages[0].page.rotation = 90
        model.pages[2].page.rotation = 270
        model.selection = [model.pages[0].id, model.pages[2].id]

        model.insertBlankPagesBeforeSelection()

        #expect(model.pages.count == 5)
        #expect(model.selection == [model.pages[0].id, model.pages[3].id])
        #expect(model.pages[0].page.bounds(for: .cropBox).size == model.pages[1].page.bounds(for: .cropBox).size)
        #expect(model.pages[3].page.bounds(for: .cropBox).size == model.pages[4].page.bounds(for: .cropBox).size)
        #expect(model.pages[0].page.rotation == 90)
        #expect(model.pages[3].page.rotation == 270)
        #expect(model.isModified)
    }

    @Test("Blank pages match each selected page and become selected")
    @MainActor
    func insertBlankPages() throws {
        let url = try makePDF(sizes: [
            CGSize(width: 200, height: 300),
            CGSize(width: 400, height: 250),
            CGSize(width: 612, height: 792)
        ])
        defer { try? FileManager.default.removeItem(at: url) }

        let model = PDFEditorModel()
        model.open(url)
        model.pages[0].page.rotation = 90
        model.pages[2].page.rotation = 270
        model.selection = [model.pages[0].id, model.pages[2].id]
        model.insertBlankPagesAfterSelection()

        #expect(model.pages.count == 5)
        #expect(model.selection.count == 2)
        #expect(model.selection == [model.pages[1].id, model.pages[4].id])
        #expect(model.pages[1].page.bounds(for: .cropBox).size == model.pages[0].page.bounds(for: .cropBox).size)
        #expect(model.pages[4].page.bounds(for: .cropBox).size == model.pages[3].page.bounds(for: .cropBox).size)
        #expect(model.pages[1].page.rotation == 90)
        #expect(model.pages[4].page.rotation == 270)
        #expect(model.isModified)
    }

    @Test("Blank page insertion falls back to the media box")
    @MainActor
    func insertBlankPageWithEmptyCropBox() throws {
        let url = try makePDF(sizes: [CGSize(width: 200, height: 300)])
        defer { try? FileManager.default.removeItem(at: url) }

        let model = PDFEditorModel()
        model.open(url)
        model.pages[0].page.setBounds(.zero, for: .cropBox)
        model.selection = [model.pages[0].id]

        model.insertBlankPagesAfterSelection()

        #expect(model.pages.count == 2)
        #expect(model.pages[1].page.bounds(for: .cropBox).size == CGSize(width: 200, height: 300))
        #expect(model.isModified)
    }

    @Test("Deleting pages selects the nearest remaining page")
    @MainActor
    func deletePagesSelectsNearestPage() throws {
        let url = try makePDF(sizes: [
            CGSize(width: 100, height: 500),
            CGSize(width: 200, height: 500),
            CGSize(width: 300, height: 500),
            CGSize(width: 400, height: 500)
        ])
        defer { try? FileManager.default.removeItem(at: url) }

        let model = PDFEditorModel()
        model.open(url)
        model.selection = [model.pages[1].id, model.pages[3].id]
        model.deleteSelection()

        #expect(model.pages.count == 2)
        #expect(model.selection == [model.pages[1].id])
        #expect(model.pages[0].page.bounds(for: .cropBox).width == 100)
        #expect(model.pages[1].page.bounds(for: .cropBox).width == 300)
        #expect(model.isModified)
    }

    @Test("Deleting every page is prevented")
    @MainActor
    func preventDeletingEveryPage() throws {
        let url = try makePDF(sizes: [
            CGSize(width: 100, height: 200),
            CGSize(width: 300, height: 400)
        ])
        defer { try? FileManager.default.removeItem(at: url) }

        let model = PDFEditorModel()
        model.open(url)
        model.selectAllPages()

        #expect(!model.canDelete)
        model.deleteSelection()

        #expect(pageWidths(in: model) == [100, 300])
        #expect(model.selection == Set(model.pages.map(\.id)))
        #expect(!model.isModified)
    }

    @Test("Moving multiple pages preserves their relative order")
    @MainActor
    func moveSelectedPages() throws {
        let url = try makePDF(sizes: [
            CGSize(width: 100, height: 500),
            CGSize(width: 200, height: 500),
            CGSize(width: 300, height: 500),
            CGSize(width: 400, height: 500)
        ])
        defer { try? FileManager.default.removeItem(at: url) }

        let model = PDFEditorModel()
        model.open(url)
        model.selection = [model.pages[1].id, model.pages[3].id]

        #expect(model.canMoveEarlier)
        #expect(model.canMoveLater)
        model.moveSelectionEarlier()
        #expect(pageWidths(in: model) == [200, 100, 400, 300])
        #expect(model.canMoveEarlier)
        #expect(model.canMoveLater)

        model.moveSelectionLater()
        #expect(pageWidths(in: model) == [100, 200, 300, 400])
        #expect(model.isModified)

        model.selection = [model.pages[0].id, model.pages[1].id]
        #expect(!model.canMoveEarlier)
        model.selection = [model.pages[2].id, model.pages[3].id]
        #expect(!model.canMoveLater)
    }

    @Test("Dragging pages preserves their selection and updates the document order")
    @MainActor
    func dragPages() throws {
        let url = try makePDF(sizes: [
            CGSize(width: 100, height: 500),
            CGSize(width: 200, height: 500),
            CGSize(width: 300, height: 500),
            CGSize(width: 400, height: 500)
        ])
        defer { try? FileManager.default.removeItem(at: url) }

        let model = PDFEditorModel()
        model.open(url)
        let movedIDs = Set([model.pages[1].id, model.pages[2].id])
        model.selection = movedIDs

        model.movePages(fromOffsets: IndexSet(integersIn: 1...2), toOffset: 4)

        #expect(pageWidths(in: model) == [100, 400, 200, 300])
        #expect(model.selection == movedIDs)
        #expect(model.isModified)

        let exported = try model.exportDocument()
        let reopened = try #require(PDFDocument(data: exported.data))
        let exportedWidths = (0..<reopened.pageCount).compactMap {
            reopened.page(at: $0)?.bounds(for: .cropBox).width
        }
        #expect(exportedWidths == [100, 400, 200, 300])
    }

    @Test("Dragging a selected thumbnail moves the entire selection")
    @MainActor
    func dragSelectedThumbnails() throws {
        let url = try makePDF(sizes: [
            CGSize(width: 100, height: 500),
            CGSize(width: 200, height: 500),
            CGSize(width: 300, height: 500),
            CGSize(width: 400, height: 500)
        ])
        defer { try? FileManager.default.removeItem(at: url) }

        let model = PDFEditorModel()
        model.open(url)
        let selectedIDs = Set([model.pages[1].id, model.pages[3].id])
        model.selection = selectedIDs

        model.movePages(
            withIDs: [model.pages[1].id],
            before: model.pages[0].id
        )

        #expect(pageWidths(in: model) == [200, 400, 100, 300])
        #expect(model.selection == selectedIDs)
        #expect(model.canUndo)

        model.undo()

        #expect(pageWidths(in: model) == [100, 200, 300, 400])
        #expect(model.selection == [model.pages[1].id, model.pages[3].id])
    }

    @Test("Dragging an unselected thumbnail moves only that page")
    @MainActor
    func dragUnselectedThumbnail() throws {
        let url = try makePDF(sizes: [
            CGSize(width: 100, height: 500),
            CGSize(width: 200, height: 500),
            CGSize(width: 300, height: 500)
        ])
        defer { try? FileManager.default.removeItem(at: url) }

        let model = PDFEditorModel()
        model.open(url)
        let selectedID = model.pages[0].id
        model.selection = [selectedID]

        model.movePages(withIDs: [model.pages[1].id], before: nil)

        #expect(pageWidths(in: model) == [100, 300, 200])
        #expect(model.selection == [selectedID])
    }

    @Test("Dragging a page to the same position is not a modification")
    @MainActor
    func noOpPageDrag() throws {
        let url = try makePDF(sizes: [
            CGSize(width: 100, height: 500),
            CGSize(width: 200, height: 500),
            CGSize(width: 300, height: 500)
        ])
        defer { try? FileManager.default.removeItem(at: url) }

        let model = PDFEditorModel()
        model.open(url)

        model.movePages(fromOffsets: IndexSet(integer: 1), toOffset: 2)

        #expect(pageWidths(in: model) == [100, 200, 300])
        #expect(!model.isModified)
    }

    @Test("Invalid page moves are safely ignored")
    @MainActor
    func invalidPageMoves() throws {
        let url = try makePDF(sizes: [
            CGSize(width: 100, height: 500),
            CGSize(width: 200, height: 500),
            CGSize(width: 300, height: 500)
        ])
        defer { try? FileManager.default.removeItem(at: url) }

        let model = PDFEditorModel()
        model.open(url)

        model.movePages(fromOffsets: IndexSet(integer: 3), toOffset: 0)
        model.movePages(fromOffsets: IndexSet(integer: 1), toOffset: -1)
        model.movePages(fromOffsets: IndexSet(integer: 1), toOffset: 4)

        #expect(pageWidths(in: model) == [100, 200, 300])
        #expect(!model.isModified)
    }

    @Test("A multi-step editing workflow exports the expected pages")
    @MainActor
    func editingWorkflowExport() throws {
        let url = try makePDF(sizes: [
            CGSize(width: 100, height: 500),
            CGSize(width: 200, height: 500),
            CGSize(width: 300, height: 500)
        ])
        defer { try? FileManager.default.removeItem(at: url) }

        let model = PDFEditorModel()
        model.open(url)

        model.selection = [model.pages[0].id]
        model.rotateSelection(by: 90)
        model.insertBlankPagesAfterSelection()
        #expect(pageWidths(in: model) == [100, 100, 200, 300])

        model.selection = [model.pages[2].id]
        model.deleteSelection()
        #expect(pageWidths(in: model) == [100, 100, 300])

        model.selection = [model.pages[1].id]
        model.moveSelectionLater()
        #expect(pageWidths(in: model) == [100, 300, 100])

        let exported = try model.exportDocument()
        let reopened = try #require(PDFDocument(data: exported.data))
        let exportedPages = (0..<reopened.pageCount).compactMap { reopened.page(at: $0) }
        #expect(exportedPages.map { $0.bounds(for: .cropBox).width } == [100, 300, 100])
        #expect(exportedPages.map(\.rotation) == [90, 0, 90])
    }

    @Test("A password-protected PDF opens after the correct password")
    @MainActor
    func openPasswordProtectedPDF() throws {
        let sourceURL = try makePDF(sizes: [CGSize(width: 200, height: 300)])
        let protectedURL = FileManager.default.temporaryDirectory
            .appending(path: UUID().uuidString)
            .appendingPathExtension("pdf")
        defer {
            try? FileManager.default.removeItem(at: sourceURL)
            try? FileManager.default.removeItem(at: protectedURL)
        }

        let document = try #require(PDFDocument(url: sourceURL))
        let wroteDocument = document.write(to: protectedURL, withOptions: [
            .userPasswordOption: "secret",
            .ownerPasswordOption: "owner"
        ])
        #expect(wroteDocument)

        let model = PDFEditorModel()
        let result = model.open(protectedURL)
        if case .passwordRequired = result {
            // Expected path.
        } else {
            Issue.record("The protected document did not request a password")
        }
        #expect(model.pages.isEmpty)
        #expect(!model.unlockPendingDocument(with: "wrong"))
        #expect(model.unlockPendingDocument(with: "secret"))
        #expect(model.pages.count == 1)
        #expect(model.sourceURL == protectedURL)
        #expect(model.hasViewingPassword)

        let protectedExport = try model.exportDocument()
        let protectedReopened = try #require(PDFDocument(data: protectedExport.data))
        #expect(protectedReopened.isLocked)
        #expect(protectedReopened.unlock(withPassword: "secret"))

        model.setViewingPassword(nil)
        #expect(!model.hasViewingPassword)
        let unprotectedExport = try model.exportDocument()
        let unprotectedReopened = try #require(PDFDocument(data: unprotectedExport.data))
        #expect(unprotectedReopened.isLocked == false)
    }

    @Test("Cancelling a protected PDF open preserves the current document")
    @MainActor
    func cancelProtectedPDFOpen() throws {
        let originalURL = try makePDF(sizes: [CGSize(width: 100, height: 200)])
        let protectedURL = try makeProtectedPDF(
            sizes: [CGSize(width: 300, height: 400)],
            password: "secret"
        )
        defer {
            try? FileManager.default.removeItem(at: originalURL)
            try? FileManager.default.removeItem(at: protectedURL)
        }

        let model = PDFEditorModel()
        model.open(originalURL)
        let originalPageID = model.pages[0].id
        #expect(model.open(protectedURL) == .passwordRequired)

        model.cancelPendingUnlock()

        #expect(!model.unlockPendingDocument(with: "secret"))
        #expect(model.sourceURL == originalURL)
        #expect(model.pages.map(\.id) == [originalPageID])
        #expect(pageWidths(in: model) == [100])
        #expect(!model.hasViewingPassword)
        #expect(!model.isModified)
    }

    @Test("A viewing password protects exported PDF data")
    @MainActor
    func setViewingPassword() throws {
        let url = try makePDF(sizes: [CGSize(width: 200, height: 300)])
        defer { try? FileManager.default.removeItem(at: url) }

        let model = PDFEditorModel()
        model.open(url)
        model.setViewingPassword("secret")

        #expect(model.hasViewingPassword)
        #expect(model.isModified)

        let exported = try model.exportDocument()
        let protectedDocument = try #require(PDFDocument(data: exported.data))
        #expect(protectedDocument.isLocked)
        #expect(!protectedDocument.unlock(withPassword: "wrong"))
        #expect(protectedDocument.unlock(withPassword: "secret"))
        #expect(protectedDocument.pageCount == 1)
    }

    @Test("Applying an equivalent viewing password is not a modification")
    @MainActor
    func equivalentViewingPasswordIsNotAModification() throws {
        let url = try makePDF(sizes: [CGSize(width: 200, height: 300)])
        defer { try? FileManager.default.removeItem(at: url) }

        let model = PDFEditorModel()
        model.open(url)

        model.setViewingPassword("")
        #expect(!model.isModified)

        model.setViewingPassword("secret")
        #expect(model.isModified)
        model.didExport(to: url)

        model.setViewingPassword("secret")
        #expect(!model.isModified)

        model.setViewingPassword(nil)
        #expect(model.isModified)
    }

    @Test("Document metadata is included in exported PDF data")
    @MainActor
    func updateDocumentMetadata() throws {
        let url = try makePDF(sizes: [CGSize(width: 200, height: 300)])
        defer { try? FileManager.default.removeItem(at: url) }

        let model = PDFEditorModel()
        model.open(url)
        model.updateMetadata(PDFMetadata(
            title: "Sample Title",
            author: "Sample Author",
            subject: "Sample Subject",
            keywords: "one, two, three"
        ))

        #expect(model.metadata.title == "Sample Title")
        #expect(model.metadata.keywords == "one, two, three")
        #expect(model.isModified)

        let exported = try model.exportDocument()
        let reopened = try #require(PDFDocument(data: exported.data))
        let attributes = reopened.documentAttributes ?? [:]
        #expect(attributes[PDFDocumentAttribute.titleAttribute] as? String == "Sample Title")
        #expect(attributes[PDFDocumentAttribute.authorAttribute] as? String == "Sample Author")
        #expect(attributes[PDFDocumentAttribute.subjectAttribute] as? String == "Sample Subject")
        #expect(attributes[PDFDocumentAttribute.keywordsAttribute] as? [String] == ["one", "two", "three"])
    }

    @Test("Applying equivalent metadata does not mark the document as modified")
    @MainActor
    func equivalentMetadataIsNotAModification() throws {
        let url = try makePDF(sizes: [CGSize(width: 200, height: 300)])
        defer { try? FileManager.default.removeItem(at: url) }

        let model = PDFEditorModel()
        model.open(url)
        model.updateMetadata(PDFMetadata(
            title: "Sample Title",
            author: "Sample Author",
            subject: "Sample Subject",
            keywords: "one, two"
        ))
        model.didExport(to: url)

        model.updateMetadata(PDFMetadata(
            title: "  Sample Title\n",
            author: "Sample Author",
            subject: "Sample Subject",
            keywords: "one,  two, "
        ))

        #expect(!model.isModified)
        #expect(model.metadata.keywords == "one, two")
    }

    @Test("Clearing document metadata removes it from exported PDF data")
    @MainActor
    func clearDocumentMetadata() throws {
        let url = try makePDF(sizes: [CGSize(width: 200, height: 300)])
        defer { try? FileManager.default.removeItem(at: url) }

        let model = PDFEditorModel()
        model.open(url)
        model.updateMetadata(PDFMetadata(
            title: "Sample Title",
            author: "Sample Author",
            subject: "Sample Subject",
            keywords: "one, two"
        ))
        model.updateMetadata(PDFMetadata(
            title: "  ",
            author: "\n",
            subject: "",
            keywords: " ,  "
        ))

        #expect(model.metadata == PDFMetadata())

        let exported = try model.exportDocument()
        let reopened = try #require(PDFDocument(data: exported.data))
        let attributes = reopened.documentAttributes ?? [:]
        #expect(attributes[PDFDocumentAttribute.titleAttribute] == nil)
        #expect(attributes[PDFDocumentAttribute.authorAttribute] == nil)
        #expect(attributes[PDFDocumentAttribute.subjectAttribute] == nil)
        #expect(attributes[PDFDocumentAttribute.keywordsAttribute] == nil)
    }

    @Test("Password-protected PDF pages can be appended after unlocking")
    @MainActor
    func appendPasswordProtectedPDF() throws {
        let originalURL = try makePDF(sizes: [CGSize(width: 100, height: 200)])
        let protectedURL = try makeProtectedPDF(
            sizes: [CGSize(width: 300, height: 400), CGSize(width: 500, height: 600)],
            password: "secret"
        )
        defer {
            try? FileManager.default.removeItem(at: originalURL)
            try? FileManager.default.removeItem(at: protectedURL)
        }

        let model = PDFEditorModel()
        model.open(originalURL)
        let result = model.append(protectedURL)
        if case .passwordRequired = result {
            // Expected path.
        } else {
            Issue.record("The protected document did not request a password")
        }

        #expect(model.pages.count == 1)
        #expect(!model.unlockPendingDocument(with: "wrong"))
        #expect(model.unlockPendingDocument(with: "secret"))
        #expect(model.pages.count == 3)
        #expect(model.isModified)
        #expect(!model.hasViewingPassword)
    }

    @Test("Cancelling a protected PDF append clears the pending unlock")
    @MainActor
    func cancelProtectedPDFAppend() throws {
        let originalURL = try makePDF(sizes: [CGSize(width: 100, height: 200)])
        let protectedURL = try makeProtectedPDF(
            sizes: [CGSize(width: 300, height: 400)],
            password: "secret"
        )
        defer {
            try? FileManager.default.removeItem(at: originalURL)
            try? FileManager.default.removeItem(at: protectedURL)
        }

        let model = PDFEditorModel()
        model.open(originalURL)
        #expect(model.append(protectedURL) == .passwordRequired)

        model.cancelPendingUnlock()

        #expect(!model.unlockPendingDocument(with: "secret"))
        #expect(pageWidths(in: model) == [100])
        #expect(!model.isModified)
        #expect(model.errorMessage == nil)
    }

    @Test("All pages can be selected and deselected")
    @MainActor
    func selectAndDeselectAllPages() throws {
        let url = try makePDF(sizes: [
            CGSize(width: 100, height: 200),
            CGSize(width: 200, height: 300),
            CGSize(width: 300, height: 400)
        ])
        defer { try? FileManager.default.removeItem(at: url) }

        let model = PDFEditorModel()
        model.open(url)
        #expect(model.canSelectAll)

        model.selectAllPages()
        #expect(model.selection == Set(model.pages.map(\.id)))
        #expect(!model.canSelectAll)
        #expect(!model.canDelete)

        model.clearSelection()
        #expect(model.selection.isEmpty)
        #expect(model.canSelectAll)
    }

    @Test("Selection can be inverted")
    @MainActor
    func invertSelection() throws {
        let url = try makePDF(sizes: [
            CGSize(width: 100, height: 200),
            CGSize(width: 200, height: 300),
            CGSize(width: 300, height: 400)
        ])
        defer { try? FileManager.default.removeItem(at: url) }

        let model = PDFEditorModel()
        model.open(url)

        model.selection = [model.pages[0].id]
        model.invertSelection()
        #expect(model.selection == Set([model.pages[1].id, model.pages[2].id]))

        model.invertSelection()
        #expect(model.selection == Set([model.pages[0].id]))
    }

    @Test("Stale selection identifiers do not enable page editing")
    @MainActor
    func staleSelection() throws {
        let url = try makePDF(sizes: [
            CGSize(width: 100, height: 200),
            CGSize(width: 200, height: 300)
        ])
        defer { try? FileManager.default.removeItem(at: url) }

        let model = PDFEditorModel()
        model.open(url)
        model.selection = [UUID()]

        #expect(!model.canEdit)
        #expect(!model.canDelete)
        #expect(model.canSelectAll)
        #expect(!model.canMoveEarlier)
        #expect(!model.canMoveLater)

        model.rotateSelection(by: 90)
        model.deleteSelection()
        #expect(pageWidths(in: model) == [100, 200])
        #expect(!model.isModified)
    }

    @Test("Spread layout places left-to-right pages in ascending pairs")
    func leftToRightSpreadLayout() {
        let rows = PDFSpreadLayout.rows(
            pageCount: 5,
            preferences: PDFViewerPreferences(readingDirection: .leftToRight)
        )

        #expect(rows == [
            PDFSpreadRow(leftPageIndex: 0, rightPageIndex: 1),
            PDFSpreadRow(leftPageIndex: 2, rightPageIndex: 3),
            PDFSpreadRow(leftPageIndex: 4, rightPageIndex: nil)
        ])
    }

    @Test("Spread layout places the larger page number on the left for right-to-left documents")
    func rightToLeftSpreadLayout() {
        let rows = PDFSpreadLayout.rows(
            pageCount: 5,
            preferences: PDFViewerPreferences(readingDirection: .rightToLeft)
        )

        #expect(rows == [
            PDFSpreadRow(leftPageIndex: 1, rightPageIndex: 0),
            PDFSpreadRow(leftPageIndex: 3, rightPageIndex: 2),
            PDFSpreadRow(leftPageIndex: nil, rightPageIndex: 4)
        ])
    }

    @Test(
        "Right page layouts display page one by itself",
        arguments: [PDFPageLayout.twoColumnRight, .twoPageRight]
    )
    func spreadLayoutWithCover(pageLayout: PDFPageLayout) {
        let rows = PDFSpreadLayout.rows(
            pageCount: 5,
            preferences: PDFViewerPreferences(
                pageLayout: pageLayout,
                readingDirection: .rightToLeft
            )
        )

        #expect(rows == [
            PDFSpreadRow(leftPageIndex: nil, rightPageIndex: 0),
            PDFSpreadRow(leftPageIndex: 2, rightPageIndex: 1),
            PDFSpreadRow(leftPageIndex: 4, rightPageIndex: 3)
        ])
    }

    @Test("Spread layout handles empty and single-page documents")
    func emptyAndSinglePageSpreadLayout() {
        let preferences = PDFViewerPreferences(readingDirection: .leftToRight)

        #expect(PDFSpreadLayout.rows(pageCount: 0, preferences: preferences).isEmpty)
        #expect(PDFSpreadLayout.rows(pageCount: 1, preferences: preferences) == [
            PDFSpreadRow(leftPageIndex: 0, rightPageIndex: nil)
        ])
    }

    @Test("PDF viewer properties are read from the supplied test-data matrix", arguments: [
        ("L2R_Cover.pdf", PDFReadingDirection.leftToRight, PDFPageLayout.twoPageRight, true),
        ("L2R_NoCoer.pdf", .leftToRight, .twoPageLeft, false),
        ("L2R_SinglePage.pdf", .leftToRight, .singlePage, false),
        ("L2R_OneColumn.pdf", .leftToRight, .oneColumn, false),
        ("L2R_TwoColumnLeft.pdf", .leftToRight, .twoColumnLeft, false),
        ("L2R_TwoColumnRight.pdf", .leftToRight, .twoColumnRight, true),
        ("L2R_TwoPageLeft.pdf", .leftToRight, .twoPageLeft, false),
        ("L2R_TwoPageRight.pdf", .leftToRight, .twoPageRight, true),
        ("R2L_Cover.pdf", .rightToLeft, .twoPageRight, true),
        ("R2L_NoCoer.pdf", .rightToLeft, .twoPageLeft, false),
        ("R2L_SinglePage.pdf", .rightToLeft, .singlePage, false),
        ("R2L_OneColumn.pdf", .rightToLeft, .oneColumn, false),
        ("R2L_TwoColumnLeft.pdf", .rightToLeft, .twoColumnLeft, false),
        ("R2L_TwoColumnRight.pdf", .rightToLeft, .twoColumnRight, true),
        ("R2L_TwoPageLeft.pdf", .rightToLeft, .twoPageLeft, false),
        ("R2L_TwoPageRight.pdf", .rightToLeft, .twoPageRight, true)
    ])
    @MainActor
    func readViewerProperties(
        fileName: String,
        direction: PDFReadingDirection,
        pageLayout: PDFPageLayout,
        displaysCover: Bool
    ) throws {
        let url = try makeViewerPreferencesPDF(
            fileName: fileName,
            direction: direction,
            pageLayout: pageLayout
        )
        defer { try? FileManager.default.removeItem(at: url.deletingLastPathComponent()) }

        let model = PDFEditorModel()
        #expect(model.open(url) == .opened)
        #expect(model.sourceURL?.lastPathComponent == fileName)
        #expect(model.documentDetails.version == "PDF 1.7")
        #expect(model.documentDetails.viewerPreferences.readingDirection == direction)
        #expect(model.documentDetails.viewerPreferences.pageLayout == pageLayout)
        #expect(model.documentDetails.viewerPreferences.displaysCover == displaysCover)
    }

    @Test("Page layouts map to their live display descriptions", arguments: [
        (PDFPageLayout.singlePage, PDFPageDisplayStyle.singlePage, false),
        (.oneColumn, .singlePageContinuous, false),
        (.twoColumnLeft, .facingPagesContinuous, false),
        (.twoColumnRight, .facingPagesCoverContinuous, true),
        (.twoPageLeft, .facingPages, false),
        (.twoPageRight, .facingPagesCover, true)
    ])
    func pageDisplayStyle(
        pageLayout: PDFPageLayout,
        displayStyle: PDFPageDisplayStyle,
        displaysCover: Bool
    ) {
        let preferences = PDFViewerPreferences(pageLayout: pageLayout)

        #expect(preferences.pageDisplayStyle == displayStyle)
        #expect(preferences.displaysCover == displaysCover)
    }

    @Test("Enabling a cover changes left layouts to their right variants", arguments: [
        (PDFPageLayout.twoColumnLeft, PDFPageLayout.twoColumnRight),
        (.twoPageLeft, .twoPageRight)
    ])
    func enablingCoverChangesPageLayout(
        originalLayout: PDFPageLayout,
        expectedLayout: PDFPageLayout
    ) {
        var preferences = PDFViewerPreferences(pageLayout: originalLayout)

        preferences.setDisplaysCover(true)

        #expect(preferences.pageLayout == expectedLayout)
        #expect(preferences.displaysCover)
    }

    @Test("Changing reading direction does not change page layout or cover")
    func changingReadingDirectionPreservesLayout() {
        var preferences = PDFViewerPreferences(
            pageLayout: .twoPageRight,
            readingDirection: .leftToRight
        )

        preferences.setReadingDirection(.rightToLeft)

        #expect(preferences.pageLayout == .twoPageRight)
        #expect(preferences.displaysCover)
    }

    @Test("Updated viewer properties survive export and reopen")
    @MainActor
    func updateViewerProperties() throws {
        let url = try makeViewerPreferencesPDF(
            fileName: "L2R_SinglePage.pdf",
            direction: .leftToRight,
            pageLayout: .singlePage
        )
        defer { try? FileManager.default.removeItem(at: url.deletingLastPathComponent()) }

        let model = PDFEditorModel()
        #expect(model.open(url) == .opened)
        let preferences = PDFViewerPreferences(
            pageLayout: .twoColumnLeft,
            readingDirection: .rightToLeft
        )
        model.updateViewerPreferences(preferences)
        #expect(model.isModified)

        let exported = try model.exportDocument()
        let reopenedDetails = PDFDocumentPropertiesReader.read(from: exported.data)
        #expect(reopenedDetails.viewerPreferences == preferences)
        #expect(!reopenedDetails.viewerPreferences.displaysCover)
        #expect(PDFDocument(data: exported.data)?.pageCount == 1)
    }

    @Test(
        "Two-page layouts upgrade PDF 1.4 to PDF 1.5 on export",
        arguments: [PDFPageLayout.twoPageLeft, .twoPageRight]
    )
    @MainActor
    func twoPageLayoutUpgradesPDFVersion(pageLayout: PDFPageLayout) throws {
        let url = try makeViewerPreferencesPDF(
            fileName: "PDF14_\(pageLayout.rawValue).pdf",
            direction: .leftToRight,
            pageLayout: pageLayout,
            version: "1.4"
        )
        defer { try? FileManager.default.removeItem(at: url.deletingLastPathComponent()) }

        let model = PDFEditorModel()
        #expect(model.open(url) == .opened)
        #expect(model.documentDetails.version == "PDF 1.4")

        let exported = try model.exportDocument()
        #expect(PDFDocumentPropertiesReader.read(from: exported.data).version == "PDF 1.5")
        #expect(PDFDocument(data: exported.data)?.pageCount == 1)
    }

    @Test("Selecting a two-page layout updates the displayed PDF version")
    @MainActor
    func selectingTwoPageLayoutUpdatesVersion() throws {
        let url = try makeViewerPreferencesPDF(
            fileName: "PDF14_SinglePage.pdf",
            direction: .leftToRight,
            pageLayout: .singlePage,
            version: "1.4"
        )
        defer { try? FileManager.default.removeItem(at: url.deletingLastPathComponent()) }

        let model = PDFEditorModel()
        #expect(model.open(url) == .opened)
        model.updateViewerPreferences(PDFViewerPreferences(pageLayout: .twoPageRight))

        #expect(model.documentDetails.version == "PDF 1.5")
        #expect(model.isModified)
    }

    @Test("Export preserves newer PDF versions across page layouts", arguments: ["1.6", "1.7", "2.0"])
    @MainActor
    func twoPageLayoutPreservesNewerVersion(version: String) throws {
        for layout in [PDFPageLayout.singlePage, .twoPageLeft, .twoPageRight] {
            let url = try makeViewerPreferencesPDF(
                fileName: "NewerVersion.pdf",
                direction: .leftToRight,
                pageLayout: layout,
                version: version
            )
            defer { try? FileManager.default.removeItem(at: url.deletingLastPathComponent()) }

            let model = PDFEditorModel()
            #expect(model.open(url) == .opened)
            let exported = try model.exportDocument()
            let reopened = try #require(PDFDocument(data: exported.data))
            #expect(reopened.pageCount == model.pages.count)
            #expect(PDFDocumentPropertiesReader.read(from: exported.data).version == "PDF \(version)")
        }
    }

    @MainActor
    private func pageWidths(in model: PDFEditorModel) -> [CGFloat] {
        model.pages.map { $0.page.bounds(for: .cropBox).width }
    }

    private func makePDF(sizes: [CGSize]) throws -> URL {
        let document = PDFDocument()
        for (index, size) in sizes.enumerated() {
            let pageData = NSMutableData()
            let consumer = try #require(CGDataConsumer(data: pageData as CFMutableData))
            var mediaBox = CGRect(origin: .zero, size: size)
            let context = try #require(CGContext(consumer: consumer, mediaBox: &mediaBox, nil))
            context.beginPDFPage(nil)
            context.setFillColor(gray: 1, alpha: 1)
            context.fill(mediaBox)
            context.endPDFPage()
            context.closePDF()
            let pageDocument = try #require(PDFDocument(data: pageData as Data))
            let page = try #require(pageDocument.page(at: 0)?.copy() as? PDFPage)
            document.insert(page, at: index)
        }

        let url = FileManager.default.temporaryDirectory
            .appending(path: UUID().uuidString)
            .appendingPathExtension("pdf")
        let data = try #require(document.dataRepresentation())
        try data.write(to: url)
        return url
    }

    private func makeViewerPreferencesPDF(
        fileName: String,
        direction: PDFReadingDirection,
        pageLayout: PDFPageLayout,
        version: String = "1.7"
    ) throws -> URL {
        let objects = [
            "<< /Type /Catalog /Pages 2 0 R /PageLayout /\(pageLayout.rawValue) "
                + "/ViewerPreferences << /Direction /\(direction.rawValue) >> >>",
            "<< /Type /Pages /Kids [3 0 R] /Count 1 >>",
            "<< /Type /Page /Parent 2 0 R /MediaBox [0 0 100 100] /Contents 4 0 R >>",
            "<< /Length 0 >>\nstream\n\nendstream"
        ]
        var contents = "%PDF-\(version)\n"
        var offsets = [Int]()
        for (index, object) in objects.enumerated() {
            offsets.append(contents.utf8.count)
            contents += "\(index + 1) 0 obj\n\(object)\nendobj\n"
        }
        let crossReferenceOffset = contents.utf8.count
        contents += "xref\n0 5\n0000000000 65535 f \n"
        for offset in offsets {
            contents += String(format: "%010d 00000 n \n", offset)
        }
        contents += "trailer\n<< /Size 5 /Root 1 0 R >>\n"
        contents += "startxref\n\(crossReferenceOffset)\n%%EOF\n"

        let directory = FileManager.default.temporaryDirectory
            .appending(path: UUID().uuidString, directoryHint: .isDirectory)
            .appending(path: "testdata", directoryHint: .isDirectory)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        let url = directory.appending(path: fileName)
        try Data(contents.utf8).write(to: url)
        return url
    }

    private func makeEmptyPDF() throws -> URL {
        let objects = [
            "1 0 obj\n<< /Type /Catalog /Pages 2 0 R >>\nendobj\n",
            "2 0 obj\n<< /Type /Pages /Kids [] /Count 0 >>\nendobj\n"
        ]
        var contents = "%PDF-1.4\n"
        var offsets: [Int] = []
        for object in objects {
            offsets.append(contents.utf8.count)
            contents += object
        }

        let crossReferenceOffset = contents.utf8.count
        contents += "xref\n0 3\n0000000000 65535 f \n"
        for offset in offsets {
            contents += String(format: "%010d 00000 n \n", offset)
        }
        contents += "trailer\n<< /Size 3 /Root 1 0 R >>\n"
        contents += "startxref\n\(crossReferenceOffset)\n%%EOF\n"

        let url = FileManager.default.temporaryDirectory
            .appending(path: UUID().uuidString)
            .appendingPathExtension("pdf")
        try Data(contents.utf8).write(to: url)
        return url
    }

    private func makeProtectedPDF(sizes: [CGSize], password: String) throws -> URL {
        let sourceURL = try makePDF(sizes: sizes)
        defer { try? FileManager.default.removeItem(at: sourceURL) }
        let document = try #require(PDFDocument(url: sourceURL))
        let protectedURL = FileManager.default.temporaryDirectory
            .appending(path: UUID().uuidString)
            .appendingPathExtension("pdf")
        let didWrite = document.write(to: protectedURL, withOptions: [
            .userPasswordOption: password,
            .ownerPasswordOption: password
        ])
        try #require(didWrite)
        return protectedURL
    }
}
