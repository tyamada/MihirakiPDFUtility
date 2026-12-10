import PDFKit
import SwiftUI
import UniformTypeIdentifiers

#if os(iOS)
import UIKit
#endif

// Extracted auxiliary view types (WrappingHStack, ThumbnailAction, etc.) to PDFPageViews.swift

enum MainViewMode: String, CaseIterable, Identifiable {
    case auto
    case list
    case thumbnails
    case spread

    var id: Self { self }

    var title: LocalizedStringResource {
        switch self {
        case .auto: "Auto"
        case .list: "List"
        case .thumbnails: "Thumbnails"
        case .spread: "Spread View"
        }
    }

    var systemImage: String {
        switch self {
        case .auto: "sparkles"
        case .list: "list.bullet"
        case .thumbnails: "square.grid.2x2"
        case .spread: "rectangle.split.2x1"
        }
    }

    @MainActor
    func resolved(for size: CGSize, isPadOrMac: Bool? = nil, isDuoOpened: Bool? = nil) -> MainViewMode {
        switch self {
        case .auto:
            let padOrMac: Bool
            if let isPadOrMac {
                padOrMac = isPadOrMac
            } else {
                #if os(macOS)
                padOrMac = true
                #else
                padOrMac = UIDevice.current.userInterfaceIdiom == .pad || UIDevice.current.userInterfaceIdiom == .mac
                #endif
            }
            if padOrMac {
                return .thumbnails
            } else {
                // iPhone Duo: デバイスを開いた時はサムネイルに変更
                if isDuoOpened == true {
                    return .thumbnails
                }
                // iPhone or iPhone Duo (閉じた状態):
                // 縦長ならばリスト、横長ならばサムネイル
                if size.width > 0 && size.height > 0 {
                    return size.height > size.width ? .list : .thumbnails
                } else {
                    return .list
                }
            }
        case .list:
            return .list
        case .thumbnails:
            return .thumbnails
        case .spread:
            return .spread
        }
    }
}

private enum PendingDocument {
    case pdf(URL)
    case images(ImportedImagePDF)
}

struct ContentView: View {
    @Bindable var model: PDFEditorModel
#if os(iOS)
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
#endif
    @State private var tipManager = TipManager()
    @State private var badgeManager = CommemorativeBadgeManager()
    @State private var viewMode: MainViewMode = .auto
    @State private var previewedPageID: PDFPageItem.ID?
    @State private var draggedPageID: PDFPageItem.ID?

    @State private var isImporting = false
    @State private var isImportingFromEmptyState = false
    @State private var isAppending = false
    @State private var isExporting = false
    @State private var isExportingSelection = false
    @State private var isConfirmingOpen = false
    @State private var isPresentingProperties = false
    @State private var isPresentingVersionInformation = false
    @State private var isPresentingDiagnostics = false
    @State private var isPresentingOptions = false
    @AppStorage("thumbnailSize") private var thumbnailSize: ThumbnailSize = .m
    @AppStorage("buttonDisplayType") private var buttonDisplayType: ButtonDisplayType = .iconOnly
    @State private var isPresentingSplitDialog = false
    @State private var isPresentingCropDialog = false
    @State private var isPresentingHelp = false
    @State private var isPresentingSupport = false
    @State private var isPresentingSamplePDFs = false
    @State private var downloadedSampleURL: URL?
    @State private var isSettingPassword = false
    @State private var isRequestingPassword = false
    @State private var exportDocument: PDFExportDocument?
    @State private var selectionExportDocument: PDFExportDocument?
    @State private var pendingDocument: PendingDocument?
    @State private var isImportingImageFolder = false
    @State private var imageFolder: ImageImportFolder?
    @State private var importedImagePDF: ImportedImagePDF?
    @State private var password = ""
    @State private var passwordMessage: LocalizedStringResource = "Enter the password required to open this PDF."
    @State private var isPasswordError = false
    @State private var newPassword = ""
    @State private var confirmedPassword = ""
    @State private var newPasswordMessage: LocalizedStringResource = "Enter the new viewing password twice."

    init(model: PDFEditorModel) {
        self.model = model
        _viewMode = State(initialValue: .auto)
    }

    var body: some View {
        NavigationStack {
            GeometryReader { geometry in
                Group {
                    if model.pages.isEmpty {
                    VStack(spacing: 16) {
                        Image(systemName: "doc.richtext")
                            .font(.largeTitle)
                            .foregroundStyle(.secondary)
                            .accessibilityHidden(true)

                        Text("Open a PDF")
                            .font(.title3.weight(.semibold))

                        Text("Choose a PDF to arrange, rotate, or remove pages.")
                            .foregroundStyle(.secondary)
                            .multilineTextAlignment(.center)

                        Button("Open Image Folder") {
                            isImportingImageFolder = true
                        }
                        .buttonStyle(.bordered)

                        Button("Browse Sample PDFs") {
                            isPresentingSamplePDFs = true
                        }
                        .buttonStyle(.bordered)

                        Button("Open PDF") {
                            presentEmptyStateImporter()
                        }
                        .buttonStyle(.borderedProminent)
                        .fileImporter(
                            isPresented: $isImportingFromEmptyState,
                            allowedContentTypes: [.pdf]
                        ) { result in
                            handleOpenImport(result)
                        }
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .padding()
                } else {
#if os(iOS)
                    let isDuoOpened = horizontalSizeClass == .regular || geometry.size.width >= 600
#else
                    let isDuoOpened = false
#endif
                    switch viewMode.resolved(for: geometry.size, isDuoOpened: isDuoOpened) {
                    case .auto:
                        thumbnailWorkspace
                    case .list:
                        pageList
                    case .thumbnails:
                        thumbnailWorkspace
                    case .spread:
                        spreadWorkspace
                    }
                    }
                }
                .frame(width: geometry.size.width, height: geometry.size.height)
            }
            .navigationTitle(model.isModified ? "\(model.displayName) *" : model.displayName)
            .toolbar {
                ToolbarItemGroup(placement: .navigation) {
                    Button("Save", systemImage: "square.and.arrow.down") {
                        prepareExport()
                    }
                    .disabled(model.document == nil)

                    Menu("Document", systemImage: "folder") {
                        Button("Open PDF") {
                            isImporting = true
                        }
                        Button("Browse Sample PDFs", systemImage: "arrow.down.doc") {
                            isPresentingSamplePDFs = true
                        }
                        Button("Open Image Folder", systemImage: "photo.on.rectangle") {
                            isImportingImageFolder = true
                        }
                    }
                }

                ToolbarItemGroup(placement: .primaryAction) {
                    Picker("View", selection: $viewMode) {
                        ForEach(MainViewMode.allCases) { mode in
                            Label(mode.title, systemImage: mode.systemImage)
                                .tag(mode)
                        }
                    }
                    .pickerStyle(.menu)

                    Menu("View", systemImage: "eye") {
                        Button("Spread View", systemImage: "rectangle.split.2x1") {
                            toggleSpreadView()
                        }
                        .disabled(model.document == nil)

                        Button(PDFReadingDirection.rightToLeft.localizedName, systemImage: "arrow.left.arrow.right") {
                            toggleReadingDirection()
                        }
                        .disabled(model.document == nil)
                    }

                    Menu("Edit Pages", systemImage: "ellipsis.circle") {
                        Button("Undo", systemImage: "arrow.uturn.backward") { model.undo() }
                            .disabled(!model.canUndo)
                        Button("Redo", systemImage: "arrow.uturn.forward") { model.redo() }
                            .disabled(!model.canRedo)
                        Divider()
                        Button("Add PDF", systemImage: "doc.badge.plus") {
                            isAppending = true
                        }
                        .disabled(model.document == nil)

                        Divider()

                        Button("Select All", systemImage: "checkmark.circle") {
                            model.selectAllPages()
                        }
                        .disabled(!model.canSelectAll)

                        Button("Deselect All", systemImage: "circle") {
                            model.clearSelection()
                        }
                        .disabled(model.selection.isEmpty)

                        Button("Invert Selection", systemImage: "arrow.left.arrow.right.circle") {
                            model.invertSelection()
                        }
                        .disabled(model.pages.isEmpty)

                        Button("Save Selection", systemImage: "square.and.arrow.down") {
                            prepareSelectionExport()
                        }
                        .disabled(!model.canEdit)

                        Divider()

                        Button("Move to Beginning", systemImage: "arrow.up.to.line") {
                            model.moveSelectionToBeginning()
                        }
                        .disabled(!model.canMoveEarlier)

                        Button("Move Earlier", systemImage: "arrow.up") {
                            model.moveSelectionEarlier()
                        }
                        .disabled(!model.canMoveEarlier)

                        Button("Move Later", systemImage: "arrow.down") {
                            model.moveSelectionLater()
                        }
                        .disabled(!model.canMoveLater)

                        Button("Move to End", systemImage: "arrow.down.to.line") {
                            model.moveSelectionToEnd()
                        }
                        .disabled(!model.canMoveLater)

                        Button("Reverse Selection", systemImage: "arrow.up.arrow.down") {
                            model.reverseSelectionOrder()
                        }
                        .disabled(!model.canReverseSelection)

                        Button("Rotate Left", systemImage: "rotate.left") {
                            model.rotateSelection(by: -90)
                        }
                        .disabled(!model.canEdit)

                        Button("Rotate Right", systemImage: "rotate.right") {
                            model.rotateSelection(by: 90)
                        }
                        .disabled(!model.canEdit)

                        Button("Split Pages…", systemImage: "rectangle.split.2x1") {
                            isPresentingSplitDialog = true
                        }
                        .disabled(!model.canEdit)

                        Button("Crop Pages…", systemImage: "crop") {
                            isPresentingCropDialog = true
                        }
                        .disabled(!model.canEdit)

                        Button("Duplicate", systemImage: "plus.square.on.square") {
                            model.duplicateSelection()
                        }
                        .disabled(!model.canEdit)

                        Button("Insert Blank Before", systemImage: "doc.badge.plus") {
                            model.insertBlankPagesBeforeSelection()
                        }
                        .disabled(!model.canEdit)

                        Button("Insert Blank After", systemImage: "doc.badge.plus") {
                            model.insertBlankPagesAfterSelection()
                        }
                        .disabled(!model.canEdit)

                        Divider()

                        Button("Delete", systemImage: "trash", role: .destructive) {
                            model.deleteSelection()
                        }
                        .disabled(!model.canDelete)
                    }

                    Menu("Settings", systemImage: "gearshape") {
                        Button("Options…", systemImage: "slider.horizontal.3") {
                            isPresentingOptions = true
                        }

                        Divider()
                        Button("Properties", systemImage: "doc.text.magnifyingglass") {
                            isPresentingProperties = true
                        }
                        .disabled(model.document == nil)

                        Button("Set Password", systemImage: "lock") {
                            isSettingPassword = true
                        }
                        .disabled(model.document == nil)

                        Button("Remove Password", systemImage: "lock.open") {
                            model.setViewingPassword(nil)
                        }
                        .disabled(!model.hasViewingPassword)

                        Divider()

                        Button("Diagnostics", systemImage: "stethoscope") {
                            isPresentingDiagnostics = true
                        }

                        Button("Version Information", systemImage: "info.circle") {
                            isPresentingVersionInformation = true
                        }

                        Button("Help", systemImage: "questionmark.circle") {
                            isPresentingHelp = true
                        }

                        Button("Supporter Icons", systemImage: "heart") {
                            isPresentingSupport = true
                        }
                    }
                }
            }
        }
        // Disable only the underlying workspace, leaving presented editors and
        // system pickers free to handle Select All, Delete and Undo themselves.
        .background { workspaceKeyboardCommands }
        .disabled(isWorkspacePresentedOver)
        .fileImporter(isPresented: $isImporting, allowedContentTypes: [.pdf]) { result in
            handleOpenImport(result)
        }
        .fileImporter(isPresented: $isImportingImageFolder, allowedContentTypes: [.folder]) { result in
            switch result {
            case .success(let url):
                imageFolder = ImageImportFolder(url: url)
            case .failure(let error):
                presentFileErrorUnlessCancelled(error)
            }
        }
        .sheet(item: $imageFolder, onDismiss: finishImageImport) { folder in
            ImageImportView(folder: folder.url) { result in
                importedImagePDF = result
                imageFolder = nil
            }
        }
        .fileImporter(isPresented: $isAppending, allowedContentTypes: [.pdf]) { result in
            if case let .success(url) = result {
                if case .passwordRequired = model.append(url) {
                    password = ""
                    passwordMessage = "Enter the password required to open this PDF."
                    isPasswordError = false
                    isRequestingPassword = true
                }
            } else if case let .failure(error) = result {
                presentFileErrorUnlessCancelled(error)
            }
        }
        .fileExporter(
            isPresented: $isExporting,
            document: exportDocument,
            contentTypes: [.pdf],
            defaultFilename: model.displayName
        ) { result in
            switch result {
            case .success(let url):
                model.didExport(to: url)
                openPendingDocument()
            case .failure(let error):
                presentFileErrorUnlessCancelled(error)
                pendingDocument = nil
            }
            exportDocument = nil
        } onCancellation: {
            pendingDocument = nil
            exportDocument = nil
        }
        .fileExporter(
            isPresented: $isExportingSelection,
            document: selectionExportDocument,
            contentType: .pdf,
            defaultFilename: "\(model.displayName)-selection"
        ) { result in
            if case let .failure(error) = result {
                presentFileErrorUnlessCancelled(error)
            }
            selectionExportDocument = nil
        }
        .confirmationDialog(
            "Unsaved Changes",
            isPresented: $isConfirmingOpen,
            titleVisibility: .visible
        ) {
            Button("Save and Open") {
                prepareExport()
            }
            Button("Open Without Saving", role: .destructive) {
                openPendingDocument()
            }
            Button("Cancel", role: .cancel) {
                pendingDocument = nil
            }
        } message: {
            Text("Save your changes before opening another PDF?")
        }
        .sheet(
            isPresented: $isRequestingPassword,
            onDismiss: cancelPasswordRequest
        ) {
            PasswordPromptSheet(
                isPresented: $isRequestingPassword,
                password: $password,
                message: $passwordMessage,
                isError: $isPasswordError,
                onUnlock: { pwd in
                    model.unlockPendingDocument(with: pwd)
                },
                onCancel: cancelPasswordRequest
            )
        }
        .alert("Set Viewing Password", isPresented: $isSettingPassword) {
            SecureField("New Password", text: $newPassword)
            SecureField("Confirm Password", text: $confirmedPassword)
            Button("Set") {
                if !newPassword.isEmpty, newPassword == confirmedPassword {
                    model.setViewingPassword(newPassword)
                    clearNewPasswordFields()
                } else {
                    newPasswordMessage = newPassword.isEmpty
                        ? "The password cannot be empty."
                        : "The passwords do not match."
                    isSettingPassword = true
                }
            }
            Button("Cancel", role: .cancel) {
                clearNewPasswordFields()
            }
        } message: {
            Text(newPasswordMessage)
        }
        .alert("Unable to Complete the Operation", isPresented: errorPresented) {
            Button("OK") {
                model.errorMessage = nil
            }
        } message: {
            if let errorMessage = model.errorMessage {
                Text(errorMessage)
            } else {
                Text("An unknown error occurred.")
            }
        }
        .sheet(isPresented: $isPresentingSamplePDFs, onDismiss: finishSamplePDFSelection) {
            NavigationStack {
                SamplePDFListView(openDocumentURL: model.sourceURL) { url in
                    downloadedSampleURL = url
                    isPresentingSamplePDFs = false
                }
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button("Close") {
                            isPresentingSamplePDFs = false
                        }
                        .keyboardShortcut(.cancelAction)
                    }
                }
            }
        }
        .sheet(isPresented: $isPresentingProperties) {
            PDFPropertiesView(
                fileName: model.sourceURL?.lastPathComponent ?? model.displayName,
                pageCount: model.pages.count,
                pdfVersion: model.documentDetails.pdfVersion,
                metadata: model.metadata,
                viewerPreferences: model.documentDetails.viewerPreferences
            ) { metadata, viewerPreferences in
                model.updateMetadata(metadata)
                model.updateViewerPreferences(viewerPreferences)
            }
        }
        .sheet(isPresented: $isPresentingOptions) {
            PDFOptionsView()
        }
        .sheet(isPresented: $isPresentingDiagnostics) {
            DiagnosticsView()
        }
        .sheet(isPresented: $isPresentingSplitDialog) {
            PDFSplitDialog(isPresented: $isPresentingSplitDialog) { direction in
                model.splitSelection(direction: direction)
            }
        }
        .sheet(isPresented: $isPresentingCropDialog) {
            PDFCropDialog(isPresented: $isPresentingCropDialog) { margin in
                model.cropSelection(margin: margin)
            }
        }
        .sheet(isPresented: $isPresentingVersionInformation) {
            AppVersionInformationView(info: AppVersionInfo(), tipManager: tipManager, badgeManager: badgeManager)
        }
        .sheet(isPresented: $isPresentingHelp) {
            HelpView()
        }
        .sheet(isPresented: $isPresentingSupport) {
            TipSupportView(tipManager: tipManager)
        }
#if os(macOS)
        .sheet(item: previewedPage) { item in
            PDFPagePreviewView(
                pages: model.pages,
                selectedPageID: $previewedPageID,
                isRTL: model.documentDetails.viewerPreferences.readingDirection == .rightToLeft
            )
            .frame(minWidth: 720, minHeight: 720)
        }
#else
        .fullScreenCover(item: previewedPage) { item in
            PDFPagePreviewView(
                pages: model.pages,
                selectedPageID: $previewedPageID,
                isRTL: model.documentDetails.viewerPreferences.readingDirection == .rightToLeft
            )
        }
#endif
        .onOpenURL { url in
            requestOpen(url)
        }
        .overlay(alignment: .top) {
            if let badge = badgeManager.newlyClaimedBadge {
                CommemorativeBadgeToastView(badge: badge) {
                    withAnimation(.easeInOut(duration: 0.25)) {
                        badgeManager.dismissNewlyClaimedToast()
                    }
                }
                .transition(.move(edge: .top).combined(with: .opacity))
                .padding(.top, 8)
                .task(id: badge.id) {
                    try? await Task.sleep(for: .seconds(4))
                    withAnimation(.easeInOut(duration: 0.25)) {
                        badgeManager.dismissNewlyClaimedToast()
                    }
                }
            }
        }
        .task {
            #if DEBUG
            let args = ProcessInfo.processInfo.arguments
            if let pdfIdx = args.firstIndex(of: "-screenshotPDF"),
               args.indices.contains(pdfIdx + 1) {
                let pdfURL = URL(fileURLWithPath: args[pdfIdx + 1])
                if FileManager.default.fileExists(atPath: pdfURL.path) {
                    _ = model.open(pdfURL)
                }
            }
            if let modeIdx = args.firstIndex(of: "-screenshotViewMode"),
               args.indices.contains(modeIdx + 1),
               let parsedMode = MainViewMode(rawValue: args[modeIdx + 1]) {
                viewMode = parsedMode
            }
            if let rtlIdx = args.firstIndex(of: "-screenshotRTL"),
               args.indices.contains(rtlIdx + 1) {
                let rtlFlag = args[rtlIdx + 1].lowercased()
                if rtlFlag == "true" || rtlFlag == "1" || rtlFlag == "false" || rtlFlag == "0" {
                    var preferences = model.documentDetails.viewerPreferences
                    preferences.setReadingDirection((rtlFlag == "true" || rtlFlag == "1") ? .rightToLeft : .leftToRight)
                    model.updateViewerPreferences(preferences)
                }
            }
            if args.contains("-screenshotSuppressBadgeToast") {
                return
            }
            #endif
            withAnimation(.spring(response: 0.4, dampingFraction: 0.8)) {
                badgeManager.checkAndClaimEligibleBadges()
            }
        }
    }

    // Menu content is created lazily on macOS. Keep key equivalents mounted
    // from the first frame, with the same actions and availability as the UI.
    private var workspaceKeyboardCommands: some View {
        VStack {
            Group {
                Button("Open PDF") { isImporting = true }
                    .keyboardShortcut("o", modifiers: .command)
                Button("Save") { prepareExport() }
                    .disabled(model.document == nil)
                    .keyboardShortcut("s", modifiers: .command)
                Button("Save Selection") { prepareSelectionExport() }
                    .disabled(!model.canEdit)
                    .keyboardShortcut("e", modifiers: .command)
                Button("Select All") { model.selectAllPages() }
                    .disabled(!model.canSelectAll)
                    .keyboardShortcut("a", modifiers: .command)
                Button("Deselect All") { model.clearSelection() }
                    .disabled(model.selection.isEmpty)
                    .keyboardShortcut("l", modifiers: .command)
                Button("Invert Selection") { model.invertSelection() }
                    .disabled(model.pages.isEmpty)
                    .keyboardShortcut("l", modifiers: [.command, .shift])
            }
            Group {
                Button("Spread View") { toggleSpreadView() }
                    .disabled(model.document == nil)
                    .keyboardShortcut("t", modifiers: .command)
                Button(PDFReadingDirection.rightToLeft.localizedName) { toggleReadingDirection() }
                    .disabled(model.document == nil)
                    .keyboardShortcut("r", modifiers: .command)
                Button("Undo") { model.undo() }
                    .disabled(!model.canUndo)
                    .keyboardShortcut("z", modifiers: .command)
                Button("Redo") { model.redo() }
                    .disabled(!model.canRedo)
                    .keyboardShortcut("z", modifiers: [.command, .shift])
                Button("Delete") { model.deleteSelection() }
                    .disabled(!model.canDelete)
                    .keyboardShortcut(.delete, modifiers: [])
                Button("Rotate Right") { model.rotateSelection(by: 90) }
                    .disabled(!model.canEdit)
                    .keyboardShortcut("r", modifiers: [.command, .option])
                Button("Rotate Left") { model.rotateSelection(by: -90) }
                    .disabled(!model.canEdit)
                    .keyboardShortcut("r", modifiers: [.command, .option, .shift])
            }
        }
        .frame(width: 0, height: 0)
        .opacity(0)
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    private func toggleSpreadView() {
        viewMode = viewMode == .spread ? .auto : .spread
    }

    private func toggleReadingDirection() {
        var preferences = model.documentDetails.viewerPreferences
        preferences.setReadingDirection(preferences.readingDirection == .rightToLeft ? .leftToRight : .rightToLeft)
        model.updateViewerPreferences(preferences)
    }

    private var isWorkspacePresentedOver: Bool {
        isImporting || isImportingFromEmptyState || isAppending || isExporting ||
        isExportingSelection || isConfirmingOpen || isPresentingProperties ||
        isPresentingVersionInformation || isPresentingDiagnostics || isPresentingOptions ||
        isPresentingSplitDialog || isPresentingCropDialog || isPresentingHelp ||
        isPresentingSupport || isPresentingSamplePDFs || isSettingPassword ||
        isRequestingPassword || isImportingImageFolder || imageFolder != nil ||
        previewedPageID != nil || model.errorMessage != nil
    }

    private var pageList: some View {
#if os(macOS)
        pageListContent
#else
        pageListContent
            .environment(\.editMode, .constant(.active))
#endif
    }

    private var pageListContent: some View {
        List(selection: $model.selection) {
            ForEach(Array(model.pages.enumerated()), id: \.element.id) { index, item in
                PDFPageRow(
                    pageNumber: index + 1,
                    page: item.page,
                    isSelected: model.selection.contains(item.id)
                )
                .tag(item.id)
            }
            .onMove(perform: model.movePages)
        }
    }

    private var thumbnailWorkspace: some View {
        VStack(spacing: 0) {
            thumbnailControls
            Divider()

            ScrollView {
                if #available(iOS 27, macOS 27, *) {
                    reorderableThumbnailGrid
                } else {
                    legacyReorderableThumbnailGrid
                }
            }
        }
    }

    private var spreadWorkspace: some View {
        VStack(spacing: 0) {
            thumbnailControls
            Divider()

            ScrollView {
                LazyVStack(spacing: 24) {
                    ForEach(spreadRows) { row in
                        HStack(alignment: .top, spacing: 20) {
                            spreadPage(row.leftPage)
                            spreadPage(row.rightPage)
                        }
                    }

                    Color.clear
                        .frame(height: 44)
                        .onDrop(
                            of: [.text],
                            delegate: ThumbnailPageDropDelegate(
                                destinationID: nil,
                                draggedPageID: $draggedPageID,
                                move: model.movePages
                            )
                        )
                        .accessibilityHidden(true)
                }
                .frame(maxWidth: 460)
                .padding()
                .frame(maxWidth: .infinity)
            }
        }
    }

    private var spreadRows: [SpreadDisplayRow] {
        PDFSpreadLayout.rows(
            pageCount: model.pages.count,
            preferences: model.documentDetails.viewerPreferences
        ).compactMap { row in
            let leftPage = row.leftPageIndex.map { index in
                SpreadDisplayPage(index: index, item: model.pages[index])
            }
            let rightPage = row.rightPageIndex.map { index in
                SpreadDisplayPage(index: index, item: model.pages[index])
            }
            guard let id = leftPage?.item.id ?? rightPage?.item.id else { return nil }
            return SpreadDisplayRow(id: id, leftPage: leftPage, rightPage: rightPage)
        }
    }

    @ViewBuilder
    private func spreadPage(_ page: SpreadDisplayPage?) -> some View {
        if let page {
            thumbnailPage(index: page.index, item: page.item)
                .onDrag {
                    draggedPageID = page.item.id
                    return NSItemProvider(object: page.item.id.uuidString as NSString)
                }
                .onDrop(
                    of: [.text],
                    delegate: ThumbnailPageDropDelegate(
                        destinationID: page.item.id,
                        draggedPageID: $draggedPageID,
                        move: model.movePages
                    )
                )
                .frame(maxWidth: .infinity)
        } else {
            Color.clear
                .aspectRatio(0.72, contentMode: .fit)
                .frame(maxWidth: .infinity)
                .accessibilityHidden(true)
        }
    }

    private var gridColumns: [GridItem] {
        [GridItem(.adaptive(minimum: thumbnailSize.gridDimensions.min, maximum: thumbnailSize.gridDimensions.max), spacing: 20)]
    }

    @available(iOS 27, macOS 27, *)
    private var reorderableThumbnailGrid: some View {
        LazyVGrid(
            columns: gridColumns,
            spacing: 24
        ) {
            ForEach(Array(model.pages.enumerated()), id: \.element.id) { index, item in
                thumbnailPage(index: index, item: item)
            }
            .reorderable()
        }
        .reorderContainer(for: PDFPageItem.self) { difference in
            let destinationID: PDFPageItem.ID?
            switch difference.destination.position {
            case .before(let id):
                destinationID = id
            case .end:
                destinationID = nil
            }
            model.movePages(withIDs: difference.sources, before: destinationID)
        }
        .padding()
    }

    private var legacyReorderableThumbnailGrid: some View {
        LazyVGrid(
            columns: gridColumns,
            spacing: 24
        ) {
            ForEach(Array(model.pages.enumerated()), id: \.element.id) { index, item in
                thumbnailPage(index: index, item: item)
                    .onDrag {
                        draggedPageID = item.id
                        return NSItemProvider(object: item.id.uuidString as NSString)
                    }
                    .onDrop(
                        of: [.text],
                        delegate: ThumbnailPageDropDelegate(
                            destinationID: item.id,
                            draggedPageID: $draggedPageID,
                            move: model.movePages
                        )
                    )
            }

            Color.clear
                .frame(height: 44)
                .gridCellColumns(8)
                .onDrop(
                    of: [.text],
                    delegate: ThumbnailPageDropDelegate(
                        destinationID: nil,
                        draggedPageID: $draggedPageID,
                        move: model.movePages
                    )
                )
                .accessibilityHidden(true)
        }
        .padding()
    }

    private func thumbnailPage(index: Int, item: PDFPageItem) -> some View {
        PDFPageThumbnail(
            pageNumber: index + 1,
            page: item.page,
            isSelected: model.selection.contains(item.id),
            onToggleSelection: {
                toggleSelection(of: item.id)
            },
            onPreview: {
                previewedPageID = item.id
            }
        )
        .contentShape(.rect)
        .onTapGesture(count: 2) {
            previewedPageID = item.id
        }
        .onTapGesture {
            toggleSelection(of: item.id)
        }
    }

    private var thumbnailControls: some View {
        WrappingHStack(horizontalSpacing: 8, verticalSpacing: 8) {
            ForEach(ThumbnailAction.allCases) { action in
                thumbnailActionButton(action)
                    .fixedSize(horizontal: true, vertical: false)
            }
        }
        .buttonStyle(.bordered)
        .labelStyle(.titleAndIcon)
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal)
        .padding(.vertical, 10)
    }

    private func thumbnailActionButton(_ action: ThumbnailAction) -> some View {
        Button {
            perform(action)
        } label: {
            switch buttonDisplayType {
            case .iconAndText:
                Label(action.title, systemImage: action.systemImage)
            case .iconOnly:
                Image(systemName: action.systemImage)
            case .textOnly:
                Text(action.title)
            }
        }
        .accessibilityLabel(action.title)
        .disabled(!isEnabled(action))
    }

    private func perform(_ action: ThumbnailAction) {
        switch action {
        case .open:
            isImporting = true
        case .save:
            prepareExport()
        case .undo:
            model.undo()
        case .redo:
            model.redo()
        case .insertPDF:
            isAppending = true
        case .insertBlankPage:
            model.insertBlankPagesAfterSelection()
        case .delete:
            model.deleteSelection()
        case .moveEarlier:
            model.moveSelectionEarlier()
        case .moveLater:
            model.moveSelectionLater()
        case .rotateLeft:
            model.rotateSelection(by: -90)
        case .rotateRight:
            model.rotateSelection(by: 90)
        case .properties:
            isPresentingProperties = true
        case .rightBinding:
            applyRightBinding(pageLayout: .twoPageLeft)
        case .rightBindingWithCover:
            applyRightBinding(pageLayout: .twoPageRight)
        case .splitPages:
            isPresentingSplitDialog = true
        case .cropPages:
            isPresentingCropDialog = true
        }
    }

    private func isEnabled(_ action: ThumbnailAction) -> Bool {
        switch action {
        case .open:
            true
        case .save, .insertPDF, .properties, .rightBinding, .rightBindingWithCover:
            model.document != nil
        case .undo:
            model.canUndo
        case .redo:
            model.canRedo
        case .insertBlankPage, .rotateLeft, .rotateRight, .splitPages, .cropPages:
            model.canEdit
        case .delete:
            model.canDelete
        case .moveEarlier:
            model.canMoveEarlier
        case .moveLater:
            model.canMoveLater
        }
    }

    private var previewedPage: Binding<PDFPageItem?> {
        Binding(
            get: {
                guard let previewedPageID else { return nil }
                return model.pages.first { $0.id == previewedPageID }
            },
            set: { previewedPageID = $0?.id }
        )
    }

    private func toggleSelection(of id: PDFPageItem.ID) {
        if model.selection.contains(id) {
            model.selection.remove(id)
        } else {
            model.selection.insert(id)
        }
    }

    private var errorPresented: Binding<Bool> {
        Binding(
            get: { model.errorMessage != nil },
            set: { isPresented in
                if !isPresented {
                    model.errorMessage = nil
                }
            }
        )
    }

    private func applyRightBinding(pageLayout: PDFPageLayout) {
        var preferences = model.documentDetails.viewerPreferences
        preferences.pageLayout = pageLayout
        preferences.setReadingDirection(.rightToLeft)
        model.updateViewerPreferences(preferences)
    }

    private func prepareExport() {
        do {
            exportDocument = try model.exportDocument()
            isExporting = true
        } catch {
            pendingDocument = nil
            model.errorMessage = error.localizedDescription
        }
    }

    private func prepareSelectionExport() {
        do {
            selectionExportDocument = try model.exportSelectionDocument()
            isExportingSelection = true
        } catch {
            model.errorMessage = error.localizedDescription
        }
    }

    private func requestOpen(_ url: URL) {
        requestOpen(.pdf(url))
    }

    private func requestOpen(_ document: PendingDocument) {
        pendingDocument = document
        if model.isModified {
            isConfirmingOpen = true
        } else {
            openPendingDocument()
        }
    }

    private func finishImageImport() {
        guard let importedImagePDF else { return }
        self.importedImagePDF = nil
        requestOpen(.images(importedImagePDF))
    }

    private func finishSamplePDFSelection() {
        guard let downloadedSampleURL else { return }
        self.downloadedSampleURL = nil
        requestOpen(downloadedSampleURL)
    }

    private func handleOpenImport(_ result: Result<URL, Error>) {
        switch result {
        case .success(let url):
            requestOpen(url)
        case .failure(let error):
            presentFileErrorUnlessCancelled(error)
        }
    }

    private func presentEmptyStateImporter() {
        Task { @MainActor in
            await Task.yield()
            isImportingFromEmptyState = true
        }
    }

    private func openPendingDocument() {
        guard let pendingDocument else { return }
        self.pendingDocument = nil
        switch pendingDocument {
        case .pdf(let url):
            openDocument(url)
        case .images(let result):
            do {
                try model.openImagePDF(result.data, name: result.name)
            } catch {
                model.errorMessage = error.localizedDescription
            }
        }
    }

    private func openDocument(_ url: URL) {
        if case .passwordRequired = model.open(url) {
            password = ""
            passwordMessage = "Enter the password required to open this PDF."
            isPasswordError = false
            isRequestingPassword = true
        }
    }

    private func cancelPasswordRequest() {
        password = ""
        passwordMessage = "Enter the password required to open this PDF."
        isPasswordError = false
        model.cancelPendingUnlock()
    }

    private func clearNewPasswordFields() {
        newPassword = ""
        confirmedPassword = ""
        newPasswordMessage = "Enter the new viewing password twice."
    }

    private func presentFileErrorUnlessCancelled(_ error: Error) {
        let cocoaError = error as NSError
        guard cocoaError.domain != NSCocoaErrorDomain
                || cocoaError.code != NSUserCancelledError else { return }
        model.errorMessage = error.localizedDescription
    }
}

private struct PasswordPromptSheet: View {
    @Binding var isPresented: Bool
    @Binding var password: String
    @Binding var message: LocalizedStringResource
    @Binding var isError: Bool
    let onUnlock: (String) -> Bool
    let onCancel: () -> Void

    @FocusState private var isFieldFocused: Bool

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    SecureField("Password", text: $password)
#if os(iOS)
                        .textInputAutocapitalization(.never)
#endif
                        .autocorrectionDisabled()
                        .focused($isFieldFocused)
                        .submitLabel(.go)
                        .onSubmit(submit)
                } footer: {
                    Text(message)
                        .foregroundStyle(isError ? .red : .secondary)
                }
            }
            .navigationTitle("Password Required")
#if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
#endif
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        isPresented = false
                        onCancel()
                    }
                    .keyboardShortcut(.cancelAction)
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Open") {
                        submit()
                    }
                }
            }
        }
        .presentationDetents([.height(220), .medium])
        .presentationDragIndicator(.visible)
        .interactiveDismissDisabled()
        .onAppear {
            isFieldFocused = true
        }
    }

    private func submit() {
        if onUnlock(password) {
            isError = false
            password = ""
            message = "Enter the password required to open this PDF."
            isPresented = false
        } else {
            isError = true
            password = ""
            message = "The password is incorrect. Try again."
            isFieldFocused = true
        }
    }
}

private struct HelpView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.locale) private var locale

    private var tutorialPlaylistURL: URL {
        let playlistID = locale.language.languageCode?.identifier == "ja"
            ? "PLWJd7FMnZT7w"
            : "PLcvqu67uMWDw"
        return URL(string: "https://www.youtube.com/playlist?list=\(playlistID)")!
    }

    var body: some View {
        NavigationStack {
            List {
                Section("Documents") {
                    Label("Use Document to open a PDF.", systemImage: "folder")
                    Label("Use Save to export the edited PDF.", systemImage: "square.and.arrow.down")
                }

                Section("Edit Pages") {
                    Label("Add another PDF from the Edit Pages menu.", systemImage: "doc.badge.plus")
                    Label("Select pages to move, rotate, duplicate, or delete them.", systemImage: "rectangle.stack")
                    Label("Invert selection to quickly switch selected pages.", systemImage: "arrow.left.arrow.right.circle")
                    Label("Split spread pages into separate single pages.", systemImage: "arrow.left.and.right.square")
                    Label("Crop margins evenly around selected pages.", systemImage: "crop")
                }

                Section("Preview & Viewing") {
                    Label("Tap a page to open the full-screen preview.", systemImage: "magnifyingglass")
                    Label("Pinch or double-tap to zoom from 1x up to 5x.", systemImage: "plus.magnifyingglass")
                    Label("Swipe left or right to browse through pages.", systemImage: "hand.draw")
                    Label("Switch between grid and spread layouts.", systemImage: "book")
                }

                Section("Options") {
                    Label("Customize thumbnail size (S, M, L) and button display style in Settings > Options.", systemImage: "slider.horizontal.3")
                }

                Section("Settings") {
                    Label("View properties and change PDF metadata.", systemImage: "doc.text.magnifyingglass")
                    Label("Set or remove the PDF viewing password.", systemImage: "lock")
                }

                Section("Diagnostics") {
                    Label(
                        "Open Diagnostics from Settings to run an on-device performance test.",
                        systemImage: "gauge.with.dots.needle.50percent"
                    )
                    Label(
                        "View and copy diagnostic logs when reporting a problem.",
                        systemImage: "doc.text.magnifyingglass"
                    )
                    Label(
                        "Logs stay on this device, exclude personal information and PDF contents, and are deleted after 14 days.",
                        systemImage: "hand.raised"
                    )
                }

                Section("Supporter Icons") {
                    Label(
                        "Bronze, Silver, and Gold supporter icons are optional non-consumable purchases.",
                        systemImage: "heart"
                    )
                    Label(
                        "Each supporter icon is purchased once and remains available permanently.",
                        systemImage: "checkmark.seal"
                    )
                    Label(
                        "Use Restore Purchases on the Supporter Icons screen to restore previously purchased icons.",
                        systemImage: "arrow.clockwise"
                    )
                    Label(
                        "All PDF editing features are available without a purchase.",
                        systemImage: "doc.richtext"
                    )
                }

                Section("Tutorial & Video Guides") {
                    Link(destination: tutorialPlaylistURL) {
                        Label("Tutorial Playlist (YouTube Shorts)", systemImage: "play.rectangle")
                    }
                }
            }
            .navigationTitle("Help")
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                        .keyboardShortcut(.cancelAction)
                }
            }

        }
    }
}

private struct AppVersionInformationView: View {
    @Environment(\.dismiss) private var dismiss

    let info: AppVersionInfo
    let tipManager: TipManager
    let badgeManager: CommemorativeBadgeManager

    @State private var selectedBadge: CommemorativeBadge?

    var body: some View {
        NavigationStack {
            Form {
                Section("Application") {
                    LabeledContent("App Name", value: info.appName)
                    LabeledContent("Version", value: info.versionNumber)
                    LabeledContent("Build", value: info.buildNumber)
                    LabeledContent("Copyright", value: info.copyright)
                }

                if !badgeManager.claimedBadges.isEmpty {
                    Section("Commemorative Badges") {
                        ForEach(badgeManager.claimedBadges) { badge in
                            Button {
                                selectedBadge = badge
                            } label: {
                                HStack(spacing: 12) {
                                    Image(badge.assetName)
                                        .resizable()
                                        .scaledToFit()
                                        .frame(width: 36, height: 36)
                                        .clipShape(.rect(cornerRadius: 8))

                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(badge.name)
                                            .font(.body)
                                            .foregroundStyle(.primary)
                                        Text(badge.subtitle)
                                            .font(.caption)
                                            .foregroundStyle(.secondary)
                                    }

                                    Spacer()

                                    Image(systemName: "chevron.right")
                                        .font(.caption.weight(.semibold))
                                        .foregroundStyle(.tertiary)
                                }
                                .contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)
                            .accessibilityHint("Double tap to enlarge badge")
                        }
                    }
                }

                if !tipManager.purchasedSupporterIcons.isEmpty {
                    Section("Supporter Icons") {
                        ForEach(tipManager.purchasedSupporterIcons) { supporterIcon in
                            Label {
                                Text(supporterIcon.displayName)
                            } icon: {
                                Image(supporterIcon.assetName)
                                    .resizable()
                                    .scaledToFit()
                                    .frame(width: 36, height: 36)
                                    .clipShape(.rect(cornerRadius: 8))
                            }
                        }
                    }
                }

                Section {
                    Link(destination: info.privacyPolicyURL) {
                        Label("Privacy Policy", systemImage: "hand.raised")
                    }
                }

                Section("License") {
                    Text(info.license)
                        .textSelection(.enabled)
                }
            }
            .navigationTitle("Version Information")
            .task {
                await tipManager.refreshPurchasedProducts()
            }
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                        .keyboardShortcut(.cancelAction)
                }
            }
            .sheet(item: $selectedBadge) { badge in
                CommemorativeBadgeDetailDialog(badge: badge)
            }
        }
    }
}

private struct PDFPropertiesView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var metadata: PDFMetadata
    @State private var viewerPreferences: PDFViewerPreferences

    let fileName: String
    let pageCount: Int
    let pdfVersion: PDFVersion?
    let onSave: (PDFMetadata, PDFViewerPreferences) -> Void

    init(
        fileName: String,
        pageCount: Int,
        pdfVersion: PDFVersion?,
        metadata: PDFMetadata,
        viewerPreferences: PDFViewerPreferences,
        onSave: @escaping (PDFMetadata, PDFViewerPreferences) -> Void
    ) {
        self.fileName = fileName
        self.pageCount = pageCount
        self.pdfVersion = pdfVersion
        _metadata = State(initialValue: metadata)
        _viewerPreferences = State(initialValue: viewerPreferences)
        self.onSave = onSave
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Overview") {
                    LabeledContent("File Name", value: fileName)

                    LabeledContent("Pages") {
                        Text(pageCount, format: .number)
                    }

                    TextField("Title", text: $metadata.title)
                    TextField("Author", text: $metadata.author)
                    TextField("Subject", text: $metadata.subject)
                    TextField("Keywords, separated by commas", text: $metadata.keywords)
                }

                Section("Details") {
                    LabeledContent("PDF Version", value: displayedPDFVersion)

                    Picker("Page Layout", selection: $viewerPreferences.pageLayout) {
                        ForEach(PDFPageLayout.allCases) { layout in
                            Text(layout.localizedName).tag(layout)
                        }
                    }

                    Toggle("Show Cover", isOn: displaysCover)
                        .disabled(!viewerPreferences.canDisplayCover)

                    LabeledContent("Page Display") {
                        Text(viewerPreferences.pageDisplayStyle.localizedDescription)
                            .multilineTextAlignment(.trailing)
                    }

                    Picker("Scroll Direction", selection: readingDirection) {
                        ForEach(PDFReadingDirection.allCases) { direction in
                            Text(direction.localizedName).tag(direction)
                        }
                    }
                }
            }
            .navigationTitle("Document Properties")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                        .keyboardShortcut(.cancelAction)
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Apply") {
                        onSave(metadata, viewerPreferences)
                        dismiss()
                    }
                }
            }
        }
    }

    private var displaysCover: Binding<Bool> {
        Binding(
            get: { viewerPreferences.displaysCover },
            set: { viewerPreferences.setDisplaysCover($0) }
        )
    }

    private var displayedPDFVersion: String {
        guard viewerPreferences.pageLayout.requiresPDFVersion15,
              let pdfVersion,
              pdfVersion < PDFVersion(major: 1, minor: 5) else {
            return pdfVersion?.displayName ?? "-"
        }
        return PDFVersion(major: 1, minor: 5).displayName
    }

    private var readingDirection: Binding<PDFReadingDirection> {
        Binding(
            get: { viewerPreferences.readingDirection },
            set: { viewerPreferences.setReadingDirection($0) }
        )
    }
}

private extension PDFPageLayout {
    var localizedName: LocalizedStringResource {
        switch self {
        case .singlePage: "Single Page"
        case .oneColumn: "One Column"
        case .twoColumnLeft: "Two Columns, Left"
        case .twoColumnRight: "Two Columns, Right"
        case .twoPageLeft: "Two Pages, Left"
        case .twoPageRight: "Two Pages, Right"
        }
    }
}

private extension PDFReadingDirection {
    var localizedName: LocalizedStringResource {
        switch self {
        case .leftToRight: "Left to Right"
        case .rightToLeft: "Right to Left"
        }
    }
}

private extension PDFPageDisplayStyle {
    var localizedDescription: LocalizedStringResource {
        switch self {
        case .singlePage:
            "Single Page Display"
        case .singlePageContinuous:
            "Single Page Display, Scrolling Enabled"
        case .facingPagesContinuous:
            "Facing Pages Display, Scrolling Enabled"
        case .facingPagesCoverContinuous:
            "Facing Pages Display, Show Cover, Scrolling Enabled"
        case .facingPages:
            "Facing Pages Display"
        case .facingPagesCover:
            "Facing Pages Display, Show Cover"
        }
    }
}

// PDFPageThumbnail and PDFPageRow extracted to PDFPageViews.swift

#if os(macOS)
private struct MacPDFWorkspace: View {
    @Bindable var model: PDFEditorModel
    let openDocument: () -> Void

    var body: some View {
        HSplitView {
            MacPDFSidebar(
                pages: model.pages,
                selection: $model.selection,
                movePages: model.movePages,
                openDocument: openDocument
            )
            .frame(minWidth: 220, idealWidth: 260, maxWidth: 340)

            MacPDFPreview(
                pages: model.pages,
                selection: model.selection,
                openDocument: openDocument
            )
            .frame(minWidth: 480, maxWidth: .infinity, maxHeight: .infinity)
        }
    }
}

private struct MacPDFSidebar: View {
    let pages: [PDFPageItem]
    @Binding var selection: Set<PDFPageItem.ID>
    let movePages: (IndexSet, Int) -> Void
    let openDocument: () -> Void

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Label("Pages", systemImage: "rectangle.stack")
                    .font(.headline)
                Spacer()
                Text(pages.count, format: .number)
                    .foregroundStyle(.secondary)
                    .monospacedDigit()
            }
            .padding(.horizontal)
            .padding(.vertical, 10)

            Divider()

            if pages.isEmpty {
                ContentUnavailableView {
                    Label("No PDF Open", systemImage: "doc.richtext")
                } description: {
                    Text("Open a PDF to view its pages.")
                } actions: {
                    Button("Open PDF", action: openDocument)
                        .buttonStyle(.borderedProminent)
                }
            } else {
                List(selection: $selection) {
                    ForEach(Array(pages.enumerated()), id: \.element.id) { index, item in
                        PDFPageRow(pageNumber: index + 1, page: item.page)
                            .tag(item.id)
                    }
                    .onMove(perform: movePages)
                }
                .listStyle(.sidebar)
            }
        }
        .background(.background)
    }
}

private struct MacPDFPreview: View {
    let pages: [PDFPageItem]
    let selection: Set<PDFPageItem.ID>
    let openDocument: () -> Void

    private var selectedPages: [PDFPageItem] {
        pages.filter { selection.contains($0.id) }
    }

    var body: some View {
        if pages.isEmpty {
            ContentUnavailableView {
                Label("Open a PDF", systemImage: "doc.richtext")
            } description: {
                Text("Choose a PDF to arrange, rotate, or remove pages.")
            } actions: {
                Button("Open PDF", action: openDocument)
                    .buttonStyle(.borderedProminent)
                    .controlSize(.large)
            }
        } else if selectedPages.isEmpty {
            ContentUnavailableView(
                "No Pages Selected",
                systemImage: "rectangle.stack.badge.minus",
                description: Text("Select one or more pages in the sidebar to preview them.")
            )
        } else {
            ScrollView {
                LazyVStack(spacing: 28) {
                    ForEach(selectedPages) { item in
                        MacPDFPreviewPage(page: item.page)
                    }
                }
                .padding(32)
                .frame(maxWidth: .infinity)
            }
            .background(Color(nsColor: .windowBackgroundColor))
        }
    }
}

private struct MacPDFPreviewPage: View {
    let page: PDFPage

    var body: some View {
        Image(nsImage: page.thumbnail(of: previewSize, for: .cropBox))
            .resizable()
            .scaledToFit()
            .frame(maxWidth: 760)
            .background(.white)
            .shadow(color: .black.opacity(0.2), radius: 10, y: 4)
            .accessibilityLabel("Selected PDF page preview")
    }

    private var previewSize: CGSize {
        let bounds = page.bounds(for: .cropBox)
        let scale = min(2, 1400 / max(bounds.width, bounds.height))
        return CGSize(width: bounds.width * scale, height: bounds.height * scale)
    }
}
#endif
