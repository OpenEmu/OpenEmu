/*
 Copyright (c) 2016, OpenEmu Team
 
 Redistribution and use in source and binary forms, with or without
 modification, are permitted provided that the following conditions are met:
 * Redistributions of source code must retain the above copyright
 notice, this list of conditions and the following disclaimer.
 * Redistributions in binary form must reproduce the above copyright
 notice, this list of conditions and the following disclaimer in the
 documentation and/or other materials provided with the distribution.
 * Neither the name of the OpenEmu Team nor the
 names of its contributors may be used to endorse or promote products
 derived from this software without specific prior written permission.
 
 THIS SOFTWARE IS PROVIDED BY OpenEmu Team ''AS IS'' AND ANY
 EXPRESS OR IMPLIED WARRANTIES, INCLUDING, BUT NOT LIMITED TO, THE IMPLIED
 WARRANTIES OF MERCHANTABILITY AND FITNESS FOR A PARTICULAR PURPOSE ARE
 DISCLAIMED. IN NO EVENT SHALL OpenEmu Team BE LIABLE FOR ANY
 DIRECT, INDIRECT, INCIDENTAL, SPECIAL, EXEMPLARY, OR CONSEQUENTIAL DAMAGES
 (INCLUDING, BUT NOT LIMITED TO, PROCUREMENT OF SUBSTITUTE GOODS OR SERVICES;
 LOSS OF USE, DATA, OR PROFITS; OR BUSINESS INTERRUPTION) HOWEVER CAUSED AND
 ON ANY THEORY OF LIABILITY, WHETHER IN CONTRACT, STRICT LIABILITY, OR TORT
 (INCLUDING NEGLIGENCE OR OTHERWISE) ARISING IN ANY WAY OUT OF THE USE OF THIS
 SOFTWARE, EVEN IF ADVISED OF THE POSSIBILITY OF SUCH DAMAGE.
 */

import Cocoa

public extension NSToolbarItem.Identifier {
    static let oeGridSize = NSToolbarItem.Identifier("OEToolbarGridSizeItem")
    static let oeViewMode = NSToolbarItem.Identifier("OEToolbarViewModeItem")
    static let oeSearch   = NSToolbarItem.Identifier("OEToolbarSearchItem")
    static let oeCategory = NSToolbarItem.Identifier("OEToolbarCategoryItem")
    static let oeAdd      = NSToolbarItem.Identifier("OEToolbarAddItem")
}

final class LibraryToolbarDelegate: NSObject, NSToolbarDelegate {
    
    weak var toolbarOwner: AnyObject?
    
    // Keep references to live NSToolbarItem objects on the toolbar (as opposed to items
    // on the toolbar customisation palette)
    private var liveItems = [NSToolbarItem.Identifier: NSToolbarItem]()
    
    func toolbarAllowedItemIdentifiers(_ toolbar: NSToolbar) -> [NSToolbarItem.Identifier] {
        return [.flexibleSpace,
                .oeAdd,
                .oeViewMode,
                .oeGridSize,
                .oeSearch,
                .oeCategory]
    }
    
    func toolbarDefaultItemIdentifiers(_ toolbar: NSToolbar) -> [NSToolbarItem.Identifier] {
        if #available(macOS 11.0, *) {
            return [.oeViewMode,
                    .oeCategory,
                    .flexibleSpace,
                    .oeSearch]
        } else {
            return [.oeViewMode,
                    .oeGridSize,
                    .oeCategory,
                    .flexibleSpace,
                    .oeSearch]
        }
    }
    
    func toolbarSelectableItemIdentifiers(_ toolbar: NSToolbar) -> [NSToolbarItem.Identifier] {
        return []
    }
    
    func toolbar(_ toolbar: NSToolbar, itemForItemIdentifier itemIdentifier: NSToolbarItem.Identifier, willBeInsertedIntoToolbar flag: Bool) -> NSToolbarItem? {
        guard let item = makeToolbarItem(itemIdentifier) else { return nil }
        
        if flag {
            liveItems[itemIdentifier] = item
        }
        // Workaround for displaying the default toolbar (in the customisation palette) with "View Mode" included (ie. avoiding
        // "View Mode" being the first sent to the overflow area)
        if (!flag && (itemIdentifier == .oeViewMode)) {
            item.visibilityPriority = .standard
        }
        return item
    }
    
    private func makeToolbarItem(_ identifier: NSToolbarItem.Identifier) -> NSToolbarItem? {
        switch identifier {
        case .oeGridSize:
            return makeGridSizeToolbarItem()
        case .oeViewMode:
            return makeViewModeToolbarItem()
        case .oeCategory:
            return makeCategoryToolbarItem()
        case .oeSearch:
            return makeSearchToolbarItem()
        case .oeAdd:
            return makeAddToolbarItem()
        default:
            return nil
        }
    }
    
    private func liveToolbarItem(_ identifier: NSToolbarItem.Identifier) -> NSToolbarItem {
        if let existing = liveItems[identifier] {
            return existing
        }
        
        let item = makeToolbarItem(identifier)!
        liveItems[identifier] = item
        return item
    }
    
    var gridSizeToolbarItem: NSToolbarItem { liveToolbarItem(.oeGridSize) }
    var viewModeToolbarItem: NSToolbarItem { liveToolbarItem(.oeViewMode) }
    var categoryToolbarItem: NSToolbarItem { liveToolbarItem(.oeCategory) }
    var searchToolbarItem: NSToolbarItem { liveToolbarItem(.oeSearch) }
    var addToolbarItem: NSToolbarItem { liveToolbarItem(.oeAdd) }
    
    var searchField: OESearchField {
        if #available(macOS 11.0, *),
           let searchItem = searchToolbarItem as? NSSearchToolbarItem {
            return searchItem.searchField as! OESearchField
        }
        
        return searchToolbarItem.view as! OESearchField
    }
    
    // MARK: - Grid Size
    
    private func makeGridSizeToolbarItem() -> NSToolbarItem {
        let slider = GridSizeSlider()
        slider.target = toolbarOwner
        slider.slider.action = #selector(LibraryController.changeGridSize(_:))
        slider.minButton.action = #selector(LibraryController.decreaseGridSize(_:))
        slider.maxButton.action = #selector(LibraryController.increaseGridSize(_:))
        
        slider.minButton.toolTip = NSLocalizedString("Decrease Grid Size", comment:"Toolbar, tooltip")
        slider.maxButton.toolTip = NSLocalizedString("Increase Grid Size", comment:"Toolbar, tooltip")
        
        let item = NSToolbarItem(itemIdentifier: .oeGridSize)
        item.view = slider
        item.label = NSLocalizedString("Grid Size", comment:"Toolbar, grid size slider label")
        item.menuFormRepresentation = gridSizeMenu
        
        return item
    }

    private lazy var gridSizeMenu: NSMenuItem = {
        let decrease = NSMenuItem()
        decrease.title = NSLocalizedString("Decrease Grid Size", comment: "")
        decrease.action = #selector(LibraryController.decreaseGridSize(_:))
        
        let increase = NSMenuItem()
        increase.title = NSLocalizedString("Increase Grid Size", comment: "")
        increase.action = #selector(LibraryController.increaseGridSize(_:))
        
        let menu = NSMenu()
        menu.items = [decrease, increase]
        
        let gridSizeMenu = NSMenuItem()
        gridSizeMenu.title = NSLocalizedString("Grid Size", comment:"")
        gridSizeMenu.submenu = menu
        
        return gridSizeMenu
    }()
    
    // MARK: - View Mode
    
    private func makeViewModeToolbarItem() -> NSToolbarItem {
        let images = [NSImage(named: NSImage.iconViewTemplateName)!,
                      NSImage(named: NSImage.listViewTemplateName)!]
        
        let segmControl = NSSegmentedControl(images: images, trackingMode: .selectOne, target: toolbarOwner, action: #selector(LibraryController.switchToView(_:)))
        segmControl.setToolTip(NSLocalizedString("Switch To Grid View", comment: "Toolbar, tooltip"), forSegment: 0)
        segmControl.setToolTip(NSLocalizedString("Switch To List View", comment: "Toolbar, tooltip"), forSegment: 1)
        segmControl.setWidth(26, forSegment: 0)
        segmControl.setWidth(26, forSegment: 1)
        
        let item = NSToolbarItem(itemIdentifier: .oeViewMode)
        item.view = segmControl
        item.visibilityPriority = .low
        item.menuFormRepresentation = viewModeMenu
        item.label = NSLocalizedString("View Mode", comment:"Toolbar, view mode selector label")
        
        return item
    }
    
    private lazy var viewModeMenu: NSMenuItem = {
        let gridView = NSMenuItem()
        gridView.title = NSLocalizedString("as Grid", tableName: "MainMenu", comment: "")
        gridView.action = #selector(LibraryController.switchToGridView(_:))
        
        let listView = NSMenuItem()
        listView.title = NSLocalizedString("as List", tableName: "MainMenu", comment: "")
        listView.action = #selector(LibraryController.switchToListView(_:))
        
        let menu = NSMenu()
        menu.items = [gridView, listView]
        
        let viewModeMenu = NSMenuItem()
        viewModeMenu.title = NSLocalizedString("View", tableName: "MainMenu", comment:"")
        viewModeMenu.submenu = menu
        
        return viewModeMenu
    }()
    
    // MARK: - Category
    
    private func makeCategoryToolbarItem() -> NSToolbarItem {
        let titles = [NSLocalizedString("Toolbar: Library", value: "Library", comment: "toolbar, category label"),
                      NSLocalizedString("Toolbar: Save States", value: "Save States", comment: "toolbar, category label"),
                      NSLocalizedString("Toolbar: Screenshots", value: "Screenshots", comment: "toolbar, category label"),
                      NSLocalizedString("Toolbar: Homebrew", value: "Homebrew", comment: "toolbar, category label")]
        
        let segmControl = NSSegmentedControl(labels: titles, trackingMode: .selectOne, target: toolbarOwner, action: #selector(LibraryController.switchCategory(_:)))

        let item = NSToolbarItem(itemIdentifier: .oeCategory)
        item.view = segmControl
        item.visibilityPriority = .high
        item.menuFormRepresentation = categoryMenu
        item.label = NSLocalizedString("Category", comment:"Toolbar, category selector label")
        
        return item
    }
    
    private lazy var categoryMenu: NSMenuItem = {
        let library = NSMenuItem()
        library.title = NSLocalizedString("Toolbar: Library", value: "Library", comment: "")
        library.tag = 100
        library.action = #selector(LibraryController.switchCategoryFromMenu(_:))
        
        let savesStates = NSMenuItem()
        savesStates.title = NSLocalizedString("Toolbar: Save States", value: "Save States", comment: "")
        savesStates.tag = 101
        savesStates.action = #selector(LibraryController.switchCategoryFromMenu(_:))
        
        let screenshots = NSMenuItem()
        screenshots.title = NSLocalizedString("Toolbar: Screenshots", value: "Screenshots", comment: "")
        screenshots.tag = 102
        screenshots.action = #selector(LibraryController.switchCategoryFromMenu(_:))
        
        let homebrew = NSMenuItem()
        homebrew.title = NSLocalizedString("Toolbar: Homebrew", value: "Homebrew", comment: "")
        homebrew.tag = 103
        homebrew.action = #selector(LibraryController.switchCategoryFromMenu(_:))
        
        let menu = NSMenu()
        menu.items = [library, savesStates, screenshots, homebrew]
        
        let categoryMenu = NSMenuItem()
        categoryMenu.title = NSLocalizedString("Category", comment:"")
        categoryMenu.submenu = menu
        
        return categoryMenu
    }()
    
    // MARK: - Search
    
    private func makeSearchField() -> OESearchField {
        let searchField = OESearchField()
        searchField.lineBreakMode = .byClipping
        searchField.usesSingleLineMode = true
        searchField.cell?.isScrollable = true
        searchField.sendsWholeSearchString = false
        searchField.sendsSearchStringImmediately = true
        searchField.font = .systemFont(ofSize: 13)
        searchField.action = #selector(LibraryController.search(_:))
        searchField.target = toolbarOwner
        searchField.widthAnchor.constraint(lessThanOrEqualToConstant: 166).isActive = true
        return searchField
    }
    
    private func makeSearchToolbarItem() -> NSToolbarItem {
        let label = NSLocalizedString("Search", comment:"Toolbar, search field label")
        if #available(macOS 11.0, *) {
            let item = NSSearchToolbarItem(itemIdentifier: .oeSearch)
            item.searchField = makeSearchField()
            item.label = label
            
            return item
        } else {
            let item = NSToolbarItem(itemIdentifier: .oeSearch)
            item.view = makeSearchField()
            item.label = label
            
            return item
        }
    }
    
    // MARK: - Add
    
    private func makeAddToolbarItem() -> NSToolbarItem {
        let images = [NSImage(named: NSImage.addTemplateName)!]
        
        let segmControl = NSSegmentedControl(images: images, trackingMode: .momentary, target: nil, action: nil)
        segmControl.setWidth(28, forSegment: 0)
        segmControl.setMenu(addMenu, forSegment: 0)
        
        let item = NSToolbarItem(itemIdentifier: .oeAdd)
        item.view = segmControl
        item.label = NSLocalizedString("Add", comment:"Toolbar, add button label")
        
        let addMenu = NSMenuItem()
        addMenu.title = NSLocalizedString("Add", comment:"")
        addMenu.submenu = self.addMenu
        item.menuFormRepresentation = addMenu
        
        return item
    }
    
    private lazy var addMenu: NSMenu = {
        let addToLibrary = NSMenuItem()
        addToLibrary.title = NSLocalizedString("Add to Library…", comment: "")
        addToLibrary.action = #selector(LibraryController.addToLibrary(_:))
        
        let newCollection = NSMenuItem()
        newCollection.title = NSLocalizedString("New Collection", comment: "")
        newCollection.action = #selector(LibraryController.newCollection(_:))
        
        let menu = NSMenu()
        menu.items = [addToLibrary,
                      .separator(),
                      newCollection]
        
        return menu
    }()
}
