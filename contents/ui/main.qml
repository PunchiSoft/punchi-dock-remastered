pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import org.kde.taskmanager as TaskManager
import org.kde.kirigami as Kirigami
import org.kde.kwindowsystem
import "org/punchi/dock" as Punchi
import "components"
import "components/TaskManagerCompatibility.js" as TaskManagerCompatibility
import "components/controlcenter"
import "components/punchimenu"
import "components/BackgroundQuickActions.js" as BackgroundQuickActions
import "config/code/configItems.js" as ConfigItemsJS
import "../code/recentApplicationsPlacement.js" as RecentPlacement

PlasmoidItem {
    id: root
    objectName: "punchiDockRoot"

    Plasmoid.backgroundHints: PlasmaCore.Types.NoBackground
    toolTipMainText: ""
    toolTipSubText: ""
    preferredRepresentation: fullRepresentation
    compactRepresentation: fullRepresentation

    onExpandedChanged: {
        // A dock hosted in a panel owns its popups and must never expose its
        // full representation through Plasma's generic activation lifecycle.
        if (root.inPanel
                && (root.configuredPunchiMenuItem
                    || root.configuredControlCenterItem)
                && root.expanded) {
            root.expanded = false
        }
    }

    // Plasma documents PlasmaCore.Action as the QAction factory for
    // Plasmoid.contextualActions. Qt 6.8 qmllint cannot resolve that type nor
    // its properties from the installed metadata and reports them as unresolved.
    // qmllint disable import unresolved-type
    // qmllint disable missing-property
    // qmllint disable unqualified
    Plasmoid.contextualActions: [
        PlasmaCore.Action {
            text: i18nc("@action:context", "Add Quick Note")
            icon.name: "knotes"
            onTriggered: dockItemsController.addQuickNote()
        },
        PlasmaCore.Action {
            text: i18nc("@action:context", "Add Separator")
            icon.name: "draw-line"
            onTriggered: dockItemsController.addQuickSeparator()
        },
        PlasmaCore.Action {
            id: autoHidePanelAction
            visible: root.inPanel
            text: i18nc("@action:context", "Automatically Hide Dock")
            icon.name: "visibility-hidden"
            checkable: true
            // The toggle reflects the effective panel mode; dodge windows and
            // windows go below are different states and stay unchecked.
            onTriggered: {
                const detected = dockGeometry.detectedPanelVisibilityMode
                const autoHide = BackgroundQuickActions.autoHideActive(
                    detected, root.configuredPanelVisibilityMode)
                // Remember the real previous mode so turning auto-hide off
                // restores dodge/windows-go-below instead of always visible.
                const result = BackgroundQuickActions.visibilityToggle(
                    autoHide,
                    BackgroundQuickActions.effectiveVisibilityMode(
                        detected, root.configuredPanelVisibilityMode),
                    String(Plasmoid.configuration.panelVisibilityModePrevious
                        || ""))
                Plasmoid.configuration.panelVisibilityModePrevious =
                    result.previous
                Plasmoid.configuration.panelVisibilityMode = result.mode
            }
        },
        PlasmaCore.Action {
            text: i18nc("@action:context", "Magnification")
            icon.name: "zoom-in"
            checkable: true
            checked: dockConfig.configuredHoverScale > 1.0
            onTriggered: {
                const result = BackgroundQuickActions.magnificationToggle(
                    dockConfig.configuredHoverScale > 1.0,
                    dockConfig.configuredHoverScale,
                    Number(Plasmoid.configuration.hoverScalePrevious || 0))
                Plasmoid.configuration.hoverScalePrevious = result.previous
                Plasmoid.configuration.hoverScale = result.scale
            }
        },
        PlasmaCore.Action {
            text: i18n("Plasma theme")
            icon.name: "preferences-desktop-theme-global"
            checkable: true
            checked: String(Plasmoid.configuration.dockThemeMode || "plasma") === "plasma"
            onTriggered: Plasmoid.configuration.dockThemeMode = "plasma"
        },
        PlasmaCore.Action {
            visible: String(Plasmoid.configuration.dockThemeCustomId || "").length > 0
            text: i18n("External JSON theme")
            icon.name: "preferences-desktop-theme-global"
            checkable: true
            checked: String(Plasmoid.configuration.dockThemeMode || "plasma") === "custom"
            onTriggered: Plasmoid.configuration.dockThemeMode = "custom"
        }
        // qmllint enable unqualified
    ]
    // qmllint enable missing-property
    // qmllint enable import unresolved-type

    // A checkable PlasmaCore.Action rewrites its own checked state when it is
    // triggered, which removes a plain QML binding. Re-assert the effective
    // panel mode so later external changes stay reflected in the menu.
    Binding {
        target: autoHidePanelAction
        property: "checked"
        value: root.inPanel
            && BackgroundQuickActions.autoHideActive(
                dockGeometry.detectedPanelVisibilityMode,
                root.configuredPanelVisibilityMode)
        restoreMode: Binding.RestoreBindingOrValue
    }

    property bool deletingActiveNote: false
    property var dynamicApplicationsMoveModeTarget: null
    readonly property bool dynamicApplicationsMoveModeActive:
        !!dynamicApplicationsMoveModeTarget
        && dynamicApplicationsMoveModeTarget.dynamicApplicationsMoveModeActive

    function requestDynamicApplicationsMoveMode() {
        const target = root.dynamicApplicationsMoveModeTarget
        if (!target || typeof target.enterDynamicApplicationsMoveMode
                !== "function" || root.dynamicApplicationsMarkerIndex < 0) {
            return false
        }
        Qt.callLater(function() {
            if (root.dynamicApplicationsMoveModeTarget === target
                    && typeof target.enterDynamicApplicationsMoveMode
                        === "function") {
                target.enterDynamicApplicationsMoveMode()
            }
        })
        return true
    }

    readonly property int recentApplicationsMarkerIndex:
        RecentPlacement.markerIndex(dockItemsController.dockItems)
    readonly property int recentPresentationSlotCount:
        root.recentPresentationItems.length
    
    // Host environment detection (panel or floating dock).
    property bool inPanel: Plasmoid.formFactor === PlasmaCore.Types.Horizontal || Plasmoid.formFactor === PlasmaCore.Types.Vertical
    readonly property bool floatingVertical: !inPanel
        && String(Plasmoid.configuration.floatingDockOrientation || "horizontal") === "vertical"
    property var floatingDockAnchor: null
    property bool floatingOrientationReady: false
    property bool mediaItemExpanded: true
    readonly property var visibleTaskRows: taskController.visibleTaskRows
    readonly property var overflowTaskRows: taskController.overflowTaskRows
    readonly property int dynamicApplicationsMarkerIndex: {
        const items = dockItemsController.dockItems || []
        for (let index = 0; index < items.length; index++) {
            if (items[index]
                    && items[index].type === "dynamic-applications") {
                return index
            }
        }
        return -1
    }
    readonly property int dynamicApplicationsAnchorIndex:
        dynamicApplicationsMarkerIndex >= 0
            ? dynamicApplicationsMarkerIndex
            : dockItemsController.dockItems.length
    readonly property int renderedOverflowItemCount:
        overflowTaskRows.length > 0 ? 1 : 0
    readonly property int taskVisualRevision: taskController.visualRevision
    readonly property var dockItemsControllerService: dockItemsController
    readonly property var configuredMediaItem: {
        const items = dockItemsController.dockItems || []
        for (let index = 0; index < items.length; index++) {
            if (items[index] && items[index].type === "media") {
                return items[index]
            }
        }
        return null
    }
    readonly property string configuredMediaApplicationId: configuredMediaItem
        ? String(configuredMediaItem.defaultPlayerAppId
            || configuredMediaItem.defaultPlayerStorageId || "").substring(0, 512)
        : ""
    readonly property int configuredPunchiMenuItemIndex: {
        const items = dockItemsController.dockItems || []
        for (let index = 0; index < items.length; index++) {
            if (items[index] && items[index].type === "punchimenu") {
                return index
            }
        }
        return -1
    }
    readonly property var configuredPunchiMenuItem: configuredPunchiMenuItemIndex >= 0
        ? (dockItemsController.dockItems || [])[configuredPunchiMenuItemIndex]
        : null
    readonly property int configuredControlCenterItemIndex: {
        const items = dockItemsController.dockItems || []
        for (let index = 0; index < items.length; index++) {
            if (items[index] && items[index].type === "control-center") {
                return index
            }
        }
        return -1
    }
    readonly property var configuredControlCenterItem:
        configuredControlCenterItemIndex >= 0
            ? (dockItemsController.dockItems
                || [])[configuredControlCenterItemIndex]
            : null
    readonly property string configuredControlCenterMode:
        ConfigItemsJS.normalizedControlCenterMode(
            configuredControlCenterItem
                ? configuredControlCenterItem.controlCenterMode
                : "floating")
    readonly property real configuredPunchiMenuGridIconScale: {
        const requestedPercent = Number(configuredPunchiMenuItem
            ? configuredPunchiMenuItem.gridIconScalePercent
            : 100)
        const safePercent = Number.isFinite(requestedPercent)
            ? Math.max(75, Math.min(150, Math.round(requestedPercent / 5) * 5))
            : 100
        return safePercent / 100
    }
    readonly property real configuredPunchiMenuFavoriteIconScale: {
        const requestedPercent = Number(configuredPunchiMenuItem
            ? configuredPunchiMenuItem.favoriteIconScalePercent
            : 100)
        const safePercent = Number.isFinite(requestedPercent)
            ? Math.max(75, Math.min(110, Math.round(requestedPercent / 5) * 5))
            : 100
        return safePercent / 100
    }
    readonly property int configuredPunchiMenuNormalFolderMaximumColumns: {
        const requestedCount = Number(configuredPunchiMenuItem
            ? configuredPunchiMenuItem.normalFolderMaximumColumns
            : 3)
        return Number.isFinite(requestedCount)
            ? Math.max(1, Math.min(3, Math.round(requestedCount)))
            : 3
    }
    readonly property int configuredPunchiMenuNormalFolderMaximumRows: {
        const requestedCount = Number(configuredPunchiMenuItem
            ? configuredPunchiMenuItem.normalFolderMaximumRows
            : 3)
        return Number.isFinite(requestedCount)
            ? Math.max(1, Math.min(3, Math.round(requestedCount)))
            : 3
    }
    readonly property int configuredPunchiMenuFullScreenFolderMaximumColumns: {
        const requestedCount = Number(configuredPunchiMenuItem
            ? configuredPunchiMenuItem.fullScreenFolderMaximumColumns
            : 5)
        return Number.isFinite(requestedCount)
            ? Math.max(1, Math.min(5, Math.round(requestedCount)))
            : 5
    }
    readonly property int configuredPunchiMenuFullScreenFolderMaximumRows: {
        const requestedCount = Number(configuredPunchiMenuItem
            ? configuredPunchiMenuItem.fullScreenFolderMaximumRows
            : 5)
        return Number.isFinite(requestedCount)
            ? Math.max(1, Math.min(5, Math.round(requestedCount)))
            : 5
    }
    readonly property int configuredPunchiMenuFullScreenGridColumns:
        ConfigItemsJS.normalizedPunchiMenuFullScreenGridColumns(
            configuredPunchiMenuItem
                ? configuredPunchiMenuItem.fullScreenGridColumns : 7)
    readonly property int configuredPunchiMenuFullScreenGridRows:
        ConfigItemsJS.normalizedPunchiMenuFullScreenGridRows(
            configuredPunchiMenuItem
                ? configuredPunchiMenuItem.fullScreenGridRows : 5)
    readonly property bool configuredPunchiMenuShowDistributionName:
        !configuredPunchiMenuItem
        || configuredPunchiMenuItem.showDistributionName !== false
    readonly property bool configuredPunchiMenuShowPageNavigationArrows:
        !configuredPunchiMenuItem
        || configuredPunchiMenuItem.showPageNavigationArrows !== false
    readonly property bool configuredPunchiMenuShowApplicationLabels:
        !configuredPunchiMenuItem
        || configuredPunchiMenuItem.showApplicationLabels !== false
    readonly property string configuredPunchiMenuHoverAnimation:
        ConfigItemsJS.normalizedPunchiMenuHoverAnimation(
            configuredPunchiMenuItem
                ? configuredPunchiMenuItem.hoverAnimation : "pulse")
    readonly property bool configuredPunchiMenuSortApplicationsAlphabetically:
        !!configuredPunchiMenuItem
        && configuredPunchiMenuItem.sortApplicationsAlphabetically === true
    readonly property string configuredPunchiMenuFullScreenApplicationOrder:
        ConfigItemsJS.normalizedPunchiMenuFullScreenApplicationOrder(
            configuredPunchiMenuItem
                ? configuredPunchiMenuItem.fullScreenApplicationOrder : "",
            configuredPunchiMenuSortApplicationsAlphabetically)
    readonly property string configuredPunchiMenuFullScreenCloseButtonPosition:
        configuredPunchiMenuItem
            && configuredPunchiMenuItem.fullScreenCloseButtonPosition === "left"
        ? "left"
        : "right"
    readonly property bool configuredPunchiMenuFullScreenBlurEnabled:
        !configuredPunchiMenuItem
        || configuredPunchiMenuItem.fullScreenBlurEnabled !== false
    readonly property real configuredPunchiMenuFullScreenBackgroundOpacity: {
        const requestedPercent = Number(configuredPunchiMenuItem
            ? configuredPunchiMenuItem.fullScreenBackgroundOpacityPercent
            : 50)
        const safePercent = Number.isFinite(requestedPercent)
            ? Math.max(50, Math.min(100, Math.round(requestedPercent / 5) * 5))
            : 50
        return safePercent / 100
    }
    readonly property bool configuredPunchiMenuNormalBlurEnabled:
        !configuredPunchiMenuItem
        || configuredPunchiMenuItem.normalBlurEnabled !== false
    readonly property real configuredPunchiMenuNormalBackgroundOpacity: {
        const requestedPercent = Number(configuredPunchiMenuItem
            ? configuredPunchiMenuItem.normalBackgroundOpacityPercent
            : 75)
        const safePercent = Number.isFinite(requestedPercent)
            ? Math.max(50, Math.min(100, Math.round(requestedPercent / 5) * 5))
            : 75
        return safePercent / 100
    }
    readonly property bool configuredPunchiMenuNormalFloatingLabelShorteningEnabled:
        !configuredPunchiMenuItem
        || configuredPunchiMenuItem.normalFloatingLabelShorteningEnabled !== false
    readonly property int configuredPunchiMenuNormalFloatingLabelVisibleCharacters:
        ConfigItemsJS.normalizedPunchiMenuNormalFloatingLabelVisibleCharacters(
            configuredPunchiMenuItem
                ? configuredPunchiMenuItem.normalFloatingLabelVisibleCharacters
                : 10)
    readonly property bool configuredPunchiMenuNormalFloatingTextShadowsEnabled:
        !configuredPunchiMenuItem
        || configuredPunchiMenuItem.normalFloatingTextShadowsEnabled !== false
    readonly property int configuredPunchiMenuNormalFloatingTextShadowPercent:
        ConfigItemsJS.normalizedPunchiMenuNormalFloatingTextShadowPercent(
            configuredPunchiMenuItem
                ? configuredPunchiMenuItem.normalFloatingTextShadowPercent
                : 25)
    readonly property var configuredPunchiMenuHiddenApplicationIds: {
        const source = configuredPunchiMenuItem
                && configuredPunchiMenuItem.hiddenApplicationIds instanceof Array
            ? configuredPunchiMenuItem.hiddenApplicationIds
            : []
        const result = []
        const seen = {}
        for (let index = 0; index < source.length && result.length < 512; index++) {
            const storageId = String(source[index] || "").trim()
            if (storageId.length === 0 || storageId.length > 512
                    || /[\u0000-\u001f\u007f]/.test(storageId)) {
                continue
            }
            const comparisonKey = "#" + storageId
            if (seen[comparisonKey] === true) {
                continue
            }
            seen[comparisonKey] = true
            result.push(storageId)
        }
        return result
    }
    readonly property bool configuredPunchiMenuCompactBlurEnabled:
        !configuredPunchiMenuItem
        || configuredPunchiMenuItem.compactBlurEnabled !== false
    readonly property real configuredPunchiMenuCompactBackgroundOpacity: {
        const requestedPercent = Number(configuredPunchiMenuItem
            ? configuredPunchiMenuItem.compactBackgroundOpacityPercent
            : 85)
        const safePercent = Number.isFinite(requestedPercent)
            ? Math.max(50, Math.min(100, Math.round(requestedPercent / 5) * 5))
            : 85
        return safePercent / 100
    }
    readonly property bool configuredPunchiMenuCompactShowQuickLaunchers: {
        const item = configuredPunchiMenuItem
        if (item && item.compactShowQuickLaunchers !== undefined) {
            return item.compactShowQuickLaunchers !== false
        }
        return true
    }
    readonly property string configuredPunchiMenuMode: {
        const itemMode = configuredPunchiMenuItem
            ? String(configuredPunchiMenuItem.menuMode || "normal")
            : "normal"
        if (itemMode === "compact") {
            return "compact"
        }
        if (itemMode === "normal") {
            return "normal"
        }
        return "fullScreen"
    }
    readonly property string configuredPunchiMenuNormalPlacementMode:
        configuredPunchiMenuItem
            && String(configuredPunchiMenuItem.normalPlacementMode || "anchored")
                === "centered"
        ? "centered"
        : "anchored"
    readonly property int configuredPunchiMenuNormalWidthPercent: {
        const requestedPercent = Number(configuredPunchiMenuItem
            ? configuredPunchiMenuItem.normalWidthPercent
            : 55)
        return Number.isFinite(requestedPercent)
            ? Math.max(30, Math.min(90, Math.round(requestedPercent / 5) * 5))
            : 55
    }
    readonly property int configuredPunchiMenuNormalHeightPercent: {
        const requestedPercent = Number(configuredPunchiMenuItem
            ? configuredPunchiMenuItem.normalHeightPercent
            : 65)
        return Number.isFinite(requestedPercent)
            ? Math.max(30, Math.min(90, Math.round(requestedPercent / 5) * 5))
            : 65
    }
    readonly property int configuredPunchiMenuNormalPanelDistancePercent: {
        const requestedPercent = Number(configuredPunchiMenuItem
            ? configuredPunchiMenuItem.normalPanelDistancePercent
            : 25)
        return Number.isFinite(requestedPercent)
            ? Math.max(0, Math.min(100,
                Math.round(requestedPercent / 5) * 5))
            : 25
    }
    readonly property int configuredPunchiMenuNormalPanelGap:
        dockGeometry.popupGapForPercent(
            root.configuredPunchiMenuNormalPanelDistancePercent)
    readonly property bool configuredPunchiMenuNormalShowCategories: {
        const item = configuredPunchiMenuItem
        if (item && item.normalShowCategories !== undefined) {
            return item.normalShowCategories !== false
        }
        return true
    }
    readonly property bool configuredPunchiMenuNormalCategoryGrouping: {
        const item = configuredPunchiMenuItem
        if (item && item.normalCategoryGrouping !== undefined) {
            return item.normalCategoryGrouping === true
        }
        return false
    }
    signal taskStructureChanged()

    function persistentVisualIndex(modelIndex) {
        const index = Number(modelIndex)
        return RecentPlacement.persistentVisualIndex(index,
            root.dynamicApplicationsMarkerIndex,
            root.visibleTaskRows.length + root.renderedOverflowItemCount,
            root.recentApplicationsMarkerIndex, root.recentPresentationSlotCount,
            root.dynamicApplicationsMoveModeActive)
    }

    function dynamicVisualIndex(taskIndex) {
        return RecentPlacement.dynamicVisualIndex(root.dynamicApplicationsAnchorIndex,
            root.dynamicApplicationsMarkerIndex >= 0
                && root.dynamicApplicationsMoveModeActive,
            root.recentApplicationsMarkerIndex,
            root.recentPresentationSlotCount, Number(taskIndex))
    }

    function dynamicLauncherInsertionIndex() {
        return root.dynamicApplicationsMarkerIndex >= 0
            ? root.dynamicApplicationsMarkerIndex
            : dockItemsController.dockItems.length
    }

    readonly property var recentApplications: {
        const controller = recentApplicationsLoader.item as RecentApplicationsController
        return controller ? controller.items : []
    }
    property int recentApplicationCapacity: -1
    readonly property int visibleRecentApplicationCount: Math.min(root.recentApplications.length,
        root.recentApplicationCapacity < 0 ? dockConfig.recentApplicationsCount : root.recentApplicationCapacity)
    readonly property bool recentContainerVisible: dockConfig.recentApplicationsMode === "container"
        && root.visibleRecentApplicationCount > 0
    readonly property var recentContainerDescriptor: ({
        "type": "folder", "entryRole": "recent-container", "key": "recent-container",
        "name": i18nc("@title", "Recent applications"), // qmllint disable unqualified
        "icon": "folder-temp", "layout": dockConfig.recentApplicationsContainerLayout,
        "apps": root.recentApplications
    })
    readonly property var recentPresentationItems: {
        if (root.visibleRecentApplicationCount === 0) { return [] }
        return root.recentContainerVisible
            ? [root.recentContainerDescriptor]
            : root.recentApplications.slice(0, root.visibleRecentApplicationCount)
    }
    function recentVisualIndex(offset) {
        return RecentPlacement.recentVisualIndex(root.recentApplicationsMarkerIndex,
            dockItemsController.dockItems.length, root.dynamicApplicationsMarkerIndex,
            root.visibleTaskRows.length + root.renderedOverflowItemCount,
            offset, root.dynamicApplicationsMoveModeActive)
    }

    function dockItemReorderIconName(item) {
        const itemData = item || ({})
        const configuredIcon = String(itemData.icon || "")
        if (configuredIcon.length > 0) {
            return configuredIcon
        }
        const type = String(itemData.type || "")
        if (type === "dynamic-applications") {
            return "window-duplicate"
        }
        if (type === "recent-applications") {
            return String(root.recentContainerDescriptor.icon)
        }
        if (type === "separator") {
            return "draw-line"
        }
        if (type === "spacer") {
            return "distribute-horizontal-x"
        }
        if (type === "calendar") {
            return "view-calendar-day"
        }
        if (type === "note") {
            return "knotes"
        }
        if (type === "folder") {
            return "folder"
        }
        if (type === "trash") {
            return "user-trash"
        }
        if (type === "punchimenu") {
            return "start-here-kde"
        }
        if (type === "control-center") {
            return "preferences-system"
        }
        return "application-x-executable"
    }

    // Virtual desktop visibility.
    TaskManager.VirtualDesktopInfo {
        id: virtualDesktopInfo
    }
    Punchi.SystemDiscovery {
        id: systemDiscovery
        onApplicationCatalogReady: function(applications) {
            const storageIds = []
            const catalog = []
            const seenStorageIds = {}
            const source = applications || []
            for (let index = 0; index < source.length && index < 1024; index++) {
                const application = source[index]
                const storageId = String(application
                    ? application.storageId || ""
                    : "")
                if (storageId.length > 0
                        && !seenStorageIds["#" + storageId]) {
                    seenStorageIds["#" + storageId] = true
                    storageIds.push(storageId)
                    catalog.push({
                        storageId: storageId,
                        name: String(application.name || storageId),
                        icon: String(application.icon
                            || "application-x-executable"),
                        categories: application.categories || []
                    })
                }
            }
            root.punchiMenuApplicationCatalog = catalog
            root.punchiMenuApplicationCatalogLoaded = true
            punchiMenuLayoutController.applicationStorageIds = storageIds
        }
        onOperationFailed: function(operation, message) {
            console.warn("Punchi Dock:", operation, message)
        }
    }
    ControlCenterController {
        id: controlCenterController
        applicationLauncher: systemDiscovery
    }
    Punchi.ControlCenterThemeAdapter {
        id: controlCenterThemeAdapter
    }
    Punchi.ControlCenterNightLightAdapter {
        id: controlCenterNightLightAdapter
    }
    Punchi.ControlCenterVolumeOsdAdapter {
        id: controlCenterVolumeOsdAdapter
    }
    readonly property var systemDiscoveryService: systemDiscovery
    readonly property var punchiMenuLayoutControllerService: punchiMenuLayoutController
    property var punchiMenuApplicationCatalog: []
    property bool punchiMenuApplicationCatalogLoaded: false
    Punchi.DockRuntimeService {
        id: runtimeService
        onOperationFailed: function(operation, message) {
            console.warn("Punchi Dock:", operation, message)
        }
    }
    Punchi.DockItemsPersistenceAdapter {
        id: dockItemsPersistenceAdapter
        applet: root.plasmoid
    }
    Punchi.PunchiMenuLayoutController {
        id: punchiMenuLayoutController

        onPersistenceRequested: function(transactionId, document, operation, subjectId) {
            const result = dockItemsController.commitPunchiMenuApplicationLayout(
                punchiMenuLayoutController.layoutDocument, document)
            if (result && result.success) {
                punchiMenuLayoutController.confirmPersistence(transactionId)
            } else {
                const errorCode = result
                    ? String(result.errorCode || "persist-failed")
                    : "persist-failed"
                punchiMenuLayoutController.rejectPersistence(
                    transactionId, errorCode)
                if (result && (errorCode === "conflict"
                        || errorCode === "layout-conflict"
                        || errorCode === "persistence-failed")) {
                    const reconciliation
                        = dockItemsPersistenceAdapter.reconcileDockItemsJson(
                            String(result.currentJson || ""))
                    if (!reconciliation || !reconciliation.success) {
                        console.warn(
                            "Punchi Dock: Unable to reconcile dock item configuration after a persistence conflict.")
                    }
                }
            }
        }
    }
    Punchi.MprisController {
        id: mprisController
    }
    Punchi.MprisController {
        id: dockMediaController
        selectionMode: root.configuredMediaApplicationId.length > 0
            ? "application"
            : "activePlayer"
        applicationId: root.configuredMediaApplicationId
    }
    Punchi.ThemeIntegration {
        id: themeIntegration
    }
    Punchi.DockThemeRepository {
        id: dockThemeRepository
        themeId: String(Plasmoid.configuration.dockThemeCustomId || "")
        customThemeDirectoryEnabled: !!Plasmoid.configuration.dockCustomThemeDirectoryEnabled
        customThemeDirectory: String(Plasmoid.configuration.dockCustomThemeDirectory || "")
    }
    DockConfigurationState {
        id: dockConfig
        inPanel: root.inPanel
        horizontalPanel: dockGeometry.horizontalPanel
        effectiveIconSize: dockGeometry.effectiveIconSize
        themeRepositoryValid: dockThemeRepository.valid
        theme: dockThemeRepository.theme
    }
    DockGeometryState {
        id: dockGeometry
        inPanel: root.inPanel
        hiddenByVirtualDesktop: root.hiddenByVirtualDesktop
        verticalPanel: root.inPanel ? Plasmoid.formFactor === PlasmaCore.Types.Vertical : root.floatingVertical
        horizontalPanel: root.inPanel ? Plasmoid.formFactor === PlasmaCore.Types.Horizontal : !root.floatingVertical
        panelLocation: root.floatingVertical ? PlasmaCore.Types.LeftEdge : Plasmoid.location
        configuredIconSize: Number(Plasmoid.configuration.iconSize || 42)
        configuredPanelThickness: root.configuredPanelThickness
        unlockPanelIconSizeLimit: !!Plasmoid.configuration.unlockPanelIconSizeLimit
        panelAlwaysVisible: root.panelAlwaysVisible
        configuredIconSpacing: {
            const spacing = Number(Plasmoid.configuration.iconSpacing)
            return Number.isFinite(spacing) ? spacing : 8
        }
        configuredPanelLengthMode: {
            if (root.configuredPanelLengthMode !== "system") {
                return root.configuredPanelLengthMode
            }
            if (dockGeometry.detectedPanelLengthMode === 0) {
                return "fill"
            }
            return "content"
        }
        configuredPanelAlignmentMode: {
            if (root.configuredPanelAlignmentMode !== "system") {
                return root.configuredPanelAlignmentMode
            }
            if (dockGeometry.detectedPanelAlignment === 1) {
                return "center"
            }
            if (dockGeometry.detectedPanelAlignment === 2) {
                return "end"
            }
            return "start"
        }
        panelHoverScale: dockConfig.panelHoverScale
        folderPopupDistancePercent: dockConfig.folderPopupDistancePercent
        contextMenuDistancePercent: dockConfig.contextMenuDistancePercent
        dockShowLabels: dockConfig.dockShowLabels
        dockLabelAreaHeight: dockConfig.dockLabelAreaHeight
        dockItems: dockItemsController.dockItems
        mediaItemExpanded: root.mediaItemExpanded
        supplementalDockItems: root.recentPresentationItems
        visibleTaskCount: root.visibleTaskRows.length
        overflowTaskCount: root.overflowTaskRows.length
        totalDynamicGroups: taskController.totalDynamicGroups
        dynamicApplicationsMoveModeActive:
            root.dynamicApplicationsMoveModeActive
        customSeparatorEnabled: dockConfig.customDockSeparatorActive
        separatorTheme: dockConfig.customDockSeparatorTheme
        customThemeSurfaceRadius: dockConfig.customThemeSurfaceRadius
        customThemeActive: dockConfig.customDockThemeActive
        availableScreenRect: root.availableScreenRect
        floatingAnchor: root.floatingDockAnchor
        hostHeight: root.height
        // PanelView and containment expose these properties at runtime.
        // qmllint disable missing-property
        panelWindow: root.Window.window
        containment: Plasmoid.containment
        // qmllint enable missing-property
    }
    Punchi.PanelLengthModeBridge {
        containmentId: Plasmoid.containment ? Plasmoid.containment.id : 0
        reportedPanelLengthMode: dockGeometry.detectedPanelLengthMode
        reportedPanelFloatingMode: dockGeometry.detectedPanelFloatingMode
        reportedPanelVisibilityMode: dockGeometry.detectedPanelVisibilityMode
        reportedPanelAlignment: dockGeometry.detectedPanelAlignment
        reportedPanelThickness: dockGeometry.detectedPanelThickness
        reportedPanelOpacityMode: dockGeometry.detectedPanelOpacityMode
    }
    Punchi.PanelInputRegionSynchronizer {
        panelWindow: root.inPanel ? root.Window.window : null
        enabled: root.inPanel
        verticalPanel: dockGeometry.verticalPanel
    }
    Punchi.PanelRevealAdapter {
        objectName: "panelRevealAdapter"
        applet: Plasmoid
        // PanelView exposes visibilityMode on the hosting window at runtime.
        // qmllint disable missing-property
        panelWindow: root.inPanel ? root.Window.window : null
        // Configuring and a move gesture share one lease, so an auto-hidden
        // panel cannot swallow the gesture before it settles.
        requested: Plasmoid.userConfiguring || root.panelGestureActive
        // qmllint enable missing-property
    }
    readonly property string configuredPanelOpacityMode: String(Plasmoid.configuration.panelOpacityMode || "system")
    onConfiguredPanelOpacityModeChanged: applyConfiguredPanelOpacityMode()
    readonly property bool customDockThemeActiveForPanel: root.inPanel && dockConfig.customDockThemeActive
    onCustomDockThemeActiveForPanelChanged: applyConfiguredPanelOpacityMode()
    readonly property bool audioSpectrumReplacesPanelBackground: root.inPanel
        && dockConfig.audioSpectrumConfigured
        && dockConfig.audioSpectrumBackgroundMode === "spectrumOnly"
    onAudioSpectrumReplacesPanelBackgroundChanged: applyConfiguredPanelOpacityMode()

    // Shell window and containment expose backgroundHints and opacityMode at runtime.
    // qmllint disable missing-property
    function applyConfiguredPanelOpacityMode() {
        if (!root.inPanel) {
            return
        }
        const mode = root.configuredPanelOpacityMode
        const forceNoBackground = mode === "none" || dockConfig.customDockThemeActive
            || root.audioSpectrumReplacesPanelBackground
        const hints = forceNoBackground ? PlasmaCore.Types.NoBackground : PlasmaCore.Types.StandardBackground

        try {
            if (root.Window.window && typeof root.Window.window["backgroundHints"] !== "undefined") {
                root.Window.window["backgroundHints"] = hints
            }
        } catch (error) {
            // Guard against read-only window properties
        }
        try {
            var containment = Plasmoid.containment
            if (containment) {
                if (typeof containment["backgroundHints"] !== "undefined") {
                    containment["backgroundHints"] = hints
                }
                var containmentPlasmoid = containment["plasmoid"]
                if (containmentPlasmoid && typeof containmentPlasmoid["backgroundHints"] !== "undefined") {
                    containmentPlasmoid["backgroundHints"] = hints
                }
            }
        } catch (error) {
            // Guard against variations in Plasma containment APIs
        }

        if (!root.Window.window || mode === "system" || mode === "none"
                || dockConfig.customDockThemeActive
                || root.audioSpectrumReplacesPanelBackground) {
            return
        }
        try {
            if (mode === "adaptive") {
                root.Window.window.opacityMode = 0
            } else if (mode === "opaque") {
                root.Window.window.opacityMode = 1
            } else if (mode === "translucent") {
                root.Window.window.opacityMode = 2
            }
        } catch (error) {
            // Guard against custom shells
        }
    }
    // qmllint enable missing-property
    readonly property int configuredPanelThickness: Number(Plasmoid.configuration.panelThickness || 0)
    onConfiguredPanelThicknessChanged: applyConfiguredPanelThickness()

    function applyConfiguredPanelThickness() {
        if (!root.inPanel || !root.Window.window) {
            return
        }
        const autoThickness = dockGeometry.verticalPanel
            ? dockGeometry.panelPreferredWidth
            : dockGeometry.panelPreferredHeight
        const thickness = root.configuredPanelThickness > 0
            ? root.configuredPanelThickness
            : autoThickness
        if (thickness <= 0) {
            return
        }
        try {
            root.Window.window.thickness = thickness
        } catch (error) {
            // Guard against custom shells
        }
    }
    Connections {
        target: dockGeometry
        function onPanelPreferredHeightChanged() {
            if (!dockGeometry.verticalPanel) {
                root.applyConfiguredPanelThickness()
            }
        }
        function onPanelPreferredWidthChanged() {
            if (dockGeometry.verticalPanel) {
                root.applyConfiguredPanelThickness()
            }
        }
    }
    readonly property string configuredPanelLengthMode: String(Plasmoid.configuration.panelLengthMode || "system")
    onConfiguredPanelLengthModeChanged: applyConfiguredPanelLengthMode()

    function applyConfiguredPanelLengthMode() {
        if (!root.inPanel || !root.Window.window) {
            return
        }
        const mode = root.configuredPanelLengthMode
        if (mode === "system") {
            return
        }
        try {
            if (mode === "fill" || mode === "fillAvailable") {
                root.Window.window.lengthMode = 0
            } else if (mode === "content" || mode === "fitContent") {
                root.Window.window.lengthMode = 1
            } else if (mode === "custom") {
                root.Window.window.lengthMode = 2
            }
        } catch (error) {
            // Guard against custom shells
        }
    }

    readonly property string configuredPanelAlignmentMode: String(Plasmoid.configuration.panelAlignmentMode || "system")
    onConfiguredPanelAlignmentModeChanged: applyConfiguredPanelAlignmentMode()

    function applyConfiguredPanelAlignmentMode() {
        if (!root.inPanel || !root.Window.window) {
            return
        }
        const mode = root.configuredPanelAlignmentMode
        if (mode === "system") {
            return
        }
        try {
            if (mode === "start") {
                root.Window.window.alignment = Qt.AlignLeft
            } else if (mode === "center") {
                root.Window.window.alignment = Qt.AlignCenter
            } else if (mode === "end") {
                root.Window.window.alignment = Qt.AlignRight
            }
        } catch (error) {
            // Guard against custom shells
        }
    }
    readonly property string configuredPanelFloatingMode: String(Plasmoid.configuration.panelFloatingMode || "system")
    onConfiguredPanelFloatingModeChanged: applyConfiguredPanelFloatingMode()

    function applyConfiguredPanelFloatingMode() {
        if (!root.inPanel || !root.Window.window) {
            return
        }
        const mode = root.configuredPanelFloatingMode
        if (mode === "system") {
            return
        }
        try {
            if (mode === "disabled") {
                root.Window.window.floating = false
                root.Window.window.floatingApplets = false
            } else if (mode === "appletsOnly") {
                root.Window.window.floating = false
                root.Window.window.floatingApplets = true
            } else if (mode === "panelAndApplets") {
                root.Window.window.floating = true
            }
        } catch (error) {
            // Guard against custom shells
        }
    }
    readonly property string configuredPanelVisibilityMode: String(Plasmoid.configuration.panelVisibilityMode || "system")
    // A pointer gesture must survive an auto-hiding panel: while the
    // open-applications section or a Dock item is being moved, the panel stays
    // visible. The representation reports the gesture state because its ids are
    // scoped to that nested component, and PanelRevealAdapter holds the panel
    // exactly like it does while the applet is being configured.
    property bool panelGestureActive: false
    // The quick action and the Plasma panel settings can change the effective
    // mode. Adoption is enabled only after the startup apply, so a stale
    // observation cannot overwrite an explicit stored preference.
    property bool panelVisibilitySyncReady: false
    readonly property bool panelAlwaysVisible: {
        if (!root.inPanel) {
            return false
        }
        if (root.configuredPanelVisibilityMode === "alwaysVisible") {
            return true
        }
        if (root.configuredPanelVisibilityMode === "system") {
            return dockGeometry.detectedPanelVisibilityMode === 0
        }
        return false
    }
    onConfiguredPanelVisibilityModeChanged: {
        root.rememberPanelVisibilityMode()
        root.applyConfiguredPanelVisibilityMode()
    }

    // Keep the last explicit non-auto mode so the background toggle restores
    // it instead of falling back to "always visible".
    function rememberPanelVisibilityMode() {
        const mode = root.configuredPanelVisibilityMode
        if (mode === "autoHide" || mode === "system") {
            return
        }
        if (String(Plasmoid.configuration.panelVisibilityModePrevious || "")
                !== mode) {
            Plasmoid.configuration.panelVisibilityModePrevious = mode
        }
    }

    Connections {
        target: dockGeometry
        ignoreUnknownSignals: true
        function onDetectedPanelVisibilityModeChanged() {
            if (!root.inPanel) {
                return
            }
            // The hosting window may appear after Component.onCompleted. Apply
            // the stored mode before adopting a mode observed on the panel.
            if (!root.panelVisibilitySyncReady) {
                root.applyConfiguredPanelVisibilityMode()
                if (root.inPanel
                        && (root.configuredPanelVisibilityMode === "system"
                            || !!root.Window.window)) {
                    root.panelVisibilitySyncReady = true
                }
                return
            }
            const target = BackgroundQuickActions.visibilitySyncTarget(
                dockGeometry.detectedPanelVisibilityMode,
                root.configuredPanelVisibilityMode)
            if (target !== "") {
                Plasmoid.configuration.panelVisibilityMode = target
            }
        }
    }

    function applyConfiguredPanelVisibilityMode() {
        if (!root.inPanel || !root.Window.window) {
            return
        }
        const mode = root.configuredPanelVisibilityMode
        if (mode === "system") {
            return
        }
        try {
            if (mode === "alwaysVisible") {
                root.Window.window.visibilityMode = 0
            } else if (mode === "autoHide") {
                root.Window.window.visibilityMode = 1
            } else if (mode === "dodgeWindows") {
                root.Window.window.visibilityMode = 2
            } else if (mode === "windowsGoBelow") {
                root.Window.window.visibilityMode = 3
            }
        } catch (error) {
            // Guard against custom shells
        }
    }
    Punchi.TaskGeometryOwnershipBridge {
        id: taskGeometryOwnership
        instanceId: Plasmoid.id
        panel: root.inPanel
        eligible: !root.hiddenByVirtualDesktop
    }
    Punchi.PunchiMenuShortcutController {
        id: punchiMenuShortcutController
        instanceId: Plasmoid.id
        configuredShortcut: String(Plasmoid.configuration.punchiMenuShortcut || "")
        enabled: Boolean(root.configuredPunchiMenuItem)
        onActivated: {
            if (root.configuredPunchiMenuItem) {
                root.togglePunchiMenu()
            }
        }
        onShortcutRegistrationFailed: function(requestedShortcut) {
            console.warn("Punchi Dock: PunchiMenu shortcut registration failed:",
                requestedShortcut)
        }
    }
    Punchi.AudioSpectrumController {
        id: audioSpectrumController
        enabled: dockConfig.audioSpectrumConfigured
            && !root.hiddenByVirtualDesktop
    }

    property var punchiMenuDialogInstance: null
    property var punchiMenuAnchorItem: null
    property bool punchiMenuOpenPending: false

    // Native launchers never build their surface inside the first click: KDE
    // keeps the dashboard window alive and toggles its visibility, and GNOME
    // builds the app grid in deferred work. Pay the one-time construction while
    // the dock is idle and keep the instance for later opens.
    Timer {
        id: punchiMenuWarmTimer
        interval: 20000
        repeat: false
        running: true
        onTriggered: root.warmPunchiMenuInstance()
    }

    function warmPunchiMenuInstance() {
        if (punchiMenuDialogInstance || root.expanded
                || (controlCenterDialogInstance
                    && controlCenterDialogInstance.visible)) {
            punchiMenuWarmTimer.restart()
            return
        }
        const mode = root.configuredPunchiMenuMode
        const component = mode === "normal"
            ? punchiMenuNormalDialogComponent
            : (mode === "compact"
                ? punchiMenuCompactDialogComponent
                : punchiMenuFullscreenDialogComponent)
        const instance = component.createObject(root)
        if (!instance) {
            return
        }
        instance.visible = false
        punchiMenuDialogInstance = instance
    }

    function togglePunchiMenu(anchorItem) {
        if (punchiMenuOpenPending) {
            punchiMenuOpenPending = false
            return
        }
        if (controlCenterDialogInstance
                && controlCenterDialogInstance.visible) {
            controlCenterDialogInstance.closeImmediately()
        }
        if (anchorItem && typeof anchorItem.mapToGlobal === "function") {
            root.punchiMenuAnchorItem = anchorItem
        }
        const requestedMode = root.configuredPunchiMenuMode
        if (punchiMenuDialogInstance
                && punchiMenuDialogInstance.menuMode !== requestedMode) {
            punchiMenuDialogInstance.closeImmediately()
            punchiMenuDialogInstance.destroy()
            punchiMenuDialogInstance = null
            punchiMenuOpenPending = false
        }

        if ((requestedMode === "normal" || requestedMode === "compact") && anchorItem
                && punchiMenuDialogInstance
                && typeof punchiMenuDialogInstance.consumeRecentExternalHide
                    === "function"
                && punchiMenuDialogInstance.consumeRecentExternalHide()) {
            return
        }

        const createdNow = !punchiMenuDialogInstance
        if (!punchiMenuDialogInstance) {
            const component = requestedMode === "normal"
                ? punchiMenuNormalDialogComponent
                : (requestedMode === "compact"
                    ? punchiMenuCompactDialogComponent
                    : punchiMenuFullscreenDialogComponent)
            punchiMenuDialogInstance = component.createObject(root)
            if (!punchiMenuDialogInstance) {
                return
            }
        }

        if (requestedMode === "fullScreen"
                && punchiMenuDialogInstance.openedFromPanel !== undefined) {
            punchiMenuDialogInstance.openedFromPanel = root.inPanel
        }

        if (punchiMenuDialogInstance.visible) {
            punchiMenuOpenPending = false
            if (typeof punchiMenuDialogInstance.closeWithFade === "function") {
                punchiMenuDialogInstance.closeWithFade()
            } else {
                punchiMenuDialogInstance.closeImmediately()
            }
        } else if (createdNow) {
            punchiMenuOpenPending = true
            Qt.callLater(function() {
                if (!punchiMenuOpenPending) {
                    return
                }
                punchiMenuOpenPending = false
                if (punchiMenuDialogInstance
                        && !punchiMenuDialogInstance.visible) {
                    punchiMenuDialogInstance.openWithReveal()
                }
            })
        } else {
            punchiMenuOpenPending = false
            punchiMenuDialogInstance.openWithReveal()
        }
    }

    property var controlCenterDialogInstance: null
    property var controlCenterAnchorItem: null

    function toggleControlCenter(anchorItem) {
        punchiMenuOpenPending = false
        if (punchiMenuDialogInstance && punchiMenuDialogInstance.visible) {
            punchiMenuDialogInstance.closeImmediately()
        }
        if (anchorItem && typeof anchorItem.mapToGlobal === "function") {
            root.controlCenterAnchorItem = anchorItem
        }
        const requestedMode = root.configuredControlCenterMode
        if (controlCenterDialogInstance
                && controlCenterDialogInstance.controlCenterMode
                    !== requestedMode) {
            controlCenterDialogInstance.closeImmediately()
            controlCenterDialogInstance.destroy()
            controlCenterDialogInstance = null
        }
        if (requestedMode === "floating" && anchorItem
                && controlCenterDialogInstance
                && typeof controlCenterDialogInstance.consumeRecentExternalHide
                    === "function"
                && controlCenterDialogInstance.consumeRecentExternalHide()) {
            return
        }
        if (!controlCenterDialogInstance) {
            const component = requestedMode === "floating"
                ? controlCenterFloatingDialogComponent
                : controlCenterFullscreenDialogComponent
            controlCenterDialogInstance = component.createObject(root)
            if (!controlCenterDialogInstance) {
                return
            }
        }

        if (controlCenterDialogInstance.openedFromPanel !== undefined) {
            controlCenterDialogInstance.openedFromPanel = root.inPanel
        }
        if (controlCenterDialogInstance.visible) {
            controlCenterDialogInstance.closeWithFade()
        } else {
            controlCenterDialogInstance.openWithReveal()
        }
    }

    Component {
        id: controlCenterFullscreenDialogComponent

        PlasmaCore.Dialog {
            id: controlCenterDialog

            readonly property string controlCenterMode: "fullScreen"
            readonly property bool isX11Session: KWindowSystem.isPlatformX11
            property bool openedFromPanel: false

            objectName: "controlCenterFullscreenDialog"
            location: PlasmaCore.Types.Floating
            type: PlasmaCore.Dialog.Normal
            flags: openedFromPanel
                ? Qt.Window | Qt.FramelessWindowHint
                : isX11Session
                    ? Qt.Window | Qt.FramelessWindowHint
                        | Qt.WindowStaysOnTopHint
                    : Qt.Window | Qt.FramelessWindowHint
                        | Qt.WindowStaysOnTopHint
            backgroundHints: PlasmaCore.Dialog.NoBackground
            x: 0
            y: 0
            width: Screen.width
            height: Screen.height
            hideOnWindowDeactivate: true
            visible: false
            opacity: 0

            function openWithReveal() {
                opacity = 1
                visible = true
                requestActivate()
                controlCenterOverlay.openOverlay()
                if (KWindowSystem.isPlatformX11) {
                    Qt.callLater(function() {
                        if (controlCenterDialog.visible) {
                            controlCenterDialog.requestActivate()
                            controlCenterOverlay.forceActiveFocus()
                        }
                    })
                }
            }

            function closeWithFade() {
                controlCenterOverlay.forceClose()
            }

            function closeImmediately() {
                controlCenterOverlay.resetOverlay()
                opacity = 0
                visible = false
            }

            onVisibleChanged: {
                if (!visible) {
                    controlCenterOverlay.resetOverlay()
                    opacity = 0
                }
            }

            mainItem: ControlCenterOverlay {
                id: controlCenterOverlay
                width: Screen.width
                height: Screen.height
                controller: controlCenterController
                themeAdapter: controlCenterThemeAdapter
                nightLightAdapter: controlCenterNightLightAdapter
                volumeOsdAdapter: controlCenterVolumeOsdAdapter
                presentationMode: controlCenterDialog.controlCenterMode
                viewportWidth: Screen.width
                viewportHeight: Screen.height
                onCloseFinished: controlCenterDialog.closeImmediately()
            }
        }
    }

    Component {
        id: controlCenterFloatingDialogComponent

        PlasmaCore.Dialog {
            id: controlCenterFloatingDialog

            readonly property string controlCenterMode: "floating"
            readonly property bool isX11Session: KWindowSystem.isPlatformX11
            property bool openedFromPanel: false
            property bool internalCloseRequested: false
            property double lastExternalHideTimestamp: -1
            readonly property rect activeScreenGeometry:
                Plasmoid.containment
                    && Plasmoid.containment.screenGeometry
                    ? Plasmoid.containment.screenGeometry
                    : Qt.rect(0, 0, Screen.width, Screen.height)
            readonly property ControlCenterFloatingGeometry floatingGeometry:
                ControlCenterFloatingGeometry {
                    screenGeometry:
                        controlCenterFloatingDialog.activeScreenGeometry
                    availableScreenRect: root.availableScreenRect
                    gridUnit: Kirigami.Units.gridUnit
                }
            readonly property int desiredContentWidth:
                floatingGeometry.contentWidth
            readonly property int desiredContentHeight:
                floatingGeometry.contentHeight

            objectName: "controlCenterFloatingDialog"
            visualParent: null
            location: PlasmaCore.Types.Floating
            type: PlasmaCore.Dialog.PopupMenu
            flags: isX11Session
                ? Qt.Popup | Qt.FramelessWindowHint
                : Qt.Dialog | Qt.FramelessWindowHint
                    | Qt.WindowStaysOnTopHint
            backgroundHints: PlasmaCore.Dialog.NoBackground
            hideOnWindowDeactivate: true
            visible: false
            opacity: 0

            readonly property Punchi.BlurBehindController floatingBlurController:
                Punchi.BlurBehindController {
                    window: controlCenterFloatingDialog
                    fullWindow: false
                    maskSource: controlCenterFloatingOverlay.backgroundBlurMaskSource
                    useMaskSourceInsets: true
                    maskOffset: controlCenterFloatingOverlay.backgroundBlurMaskOffset
                    enabled: controlCenterFloatingDialog.visible
                        && controlCenterFloatingOverlay.controlCenterOpen
                }

            function themeFrameMargin(side) {
                const nativeMargins = margins
                const requestedMargin = nativeMargins
                    ? Number(nativeMargins[side]) : 0
                return Number.isFinite(requestedMargin)
                    ? Math.max(0, requestedMargin) : 0
            }

            function positionAtTopRight() {
                const targetPosition = floatingGeometry.positionFor(
                    width, height)
                x = targetPosition.x
                y = targetPosition.y
            }

            function scheduleReposition() {
                if (visible) {
                    Qt.callLater(positionAtTopRight)
                }
            }

            onWidthChanged: scheduleReposition()
            onHeightChanged: scheduleReposition()
            onActiveScreenGeometryChanged: scheduleReposition()
            onDesiredContentWidthChanged: scheduleReposition()
            onDesiredContentHeightChanged: scheduleReposition()

            readonly property Connections geometryConnections: Connections {
                target: root

                function onAvailableScreenRectChanged() {
                    controlCenterFloatingDialog.scheduleReposition()
                }
            }

            function consumeRecentExternalHide() {
                const hideTimestamp = lastExternalHideTimestamp
                lastExternalHideTimestamp = -1
                if (hideTimestamp < 0) {
                    return false
                }
                const elapsed = Date.now() - hideTimestamp
                // QtStyleHints exposes this property at runtime, but qmllint
                // resolves Qt.styleHints as a generic QObject.
                // qmllint disable missing-property
                const guardInterval = Math.max(1,
                    Qt.styleHints.mouseDoubleClickInterval)
                // qmllint enable missing-property
                return elapsed >= 0 && elapsed <= guardInterval
            }

            function finishOpening() {
                if (!visible) {
                    return
                }
                positionAtTopRight()
                requestActivate()
                controlCenterFloatingOverlay.openOverlay()
                Qt.callLater(function() {
                    if (controlCenterFloatingDialog.visible) {
                        controlCenterFloatingDialog.floatingBlurController.reapply()
                        controlCenterFloatingDialog.requestActivate()
                    }
                })
            }

            function openWithReveal() {
                internalCloseRequested = false
                lastExternalHideTimestamp = -1
                positionAtTopRight()
                opacity = 1
                visible = true
                Qt.callLater(finishOpening)
            }

            function closeWithFade() {
                if (!visible) {
                    return
                }
                internalCloseRequested = true
                controlCenterFloatingOverlay.forceClose()
            }

            function closeImmediately() {
                internalCloseRequested = true
                lastExternalHideTimestamp = -1
                controlCenterFloatingOverlay.resetOverlay()
                opacity = 0
                visible = false
                Qt.callLater(function() {
                    controlCenterFloatingDialog.internalCloseRequested = false
                })
            }

            onVisibleChanged: {
                if (!visible) {
                    if (!internalCloseRequested) {
                        lastExternalHideTimestamp = Date.now()
                    }
                    controlCenterFloatingOverlay.resetOverlay()
                    opacity = 0
                }
            }

            mainItem: ControlCenterOverlay {
                id: controlCenterFloatingOverlay

                width: controlCenterFloatingDialog.desiredContentWidth
                height: controlCenterFloatingDialog.desiredContentHeight
                Layout.minimumWidth:
                    controlCenterFloatingDialog.desiredContentWidth
                Layout.preferredWidth:
                    controlCenterFloatingDialog.desiredContentWidth
                Layout.maximumWidth:
                    controlCenterFloatingDialog.desiredContentWidth
                Layout.minimumHeight:
                    controlCenterFloatingDialog.desiredContentHeight
                Layout.preferredHeight:
                    controlCenterFloatingDialog.desiredContentHeight
                Layout.maximumHeight:
                    controlCenterFloatingDialog.desiredContentHeight
                controller: controlCenterController
                themeAdapter: controlCenterThemeAdapter
                nightLightAdapter: controlCenterNightLightAdapter
                volumeOsdAdapter: controlCenterVolumeOsdAdapter
                presentationMode: controlCenterFloatingDialog.controlCenterMode
                viewportWidth:
                    controlCenterFloatingDialog.floatingGeometry.referenceWidth
                viewportHeight:
                    controlCenterFloatingDialog.floatingGeometry.referenceHeight
                themeFrameLeftMargin:
                    controlCenterFloatingDialog.themeFrameMargin("left")
                themeFrameTopMargin:
                    controlCenterFloatingDialog.themeFrameMargin("top")
                themeFrameRightMargin:
                    controlCenterFloatingDialog.themeFrameMargin("right")
                themeFrameBottomMargin:
                    controlCenterFloatingDialog.themeFrameMargin("bottom")
                onCloseFinished:
                    controlCenterFloatingDialog.closeImmediately()
            }
        }
    }

    Component {
        id: punchiMenuFullscreenDialogComponent

        PlasmaCore.Dialog {
            id: punchiMenuDialog
            readonly property string menuMode: "fullScreen"
            readonly property bool isX11Session: KWindowSystem.isPlatformX11
            property bool openedFromPanel: false
            location: PlasmaCore.Types.Floating
            type: PlasmaCore.Dialog.Normal
            flags: openedFromPanel
                ? Qt.Window | Qt.FramelessWindowHint
                : isX11Session
                    ? Qt.Window | Qt.FramelessWindowHint | Qt.WindowStaysOnTopHint
                    : Qt.Window | Qt.FramelessWindowHint | Qt.WindowStaysOnTopHint
            backgroundHints: PlasmaCore.Dialog.NoBackground
            x: 0
            y: 0
            width: Screen.width
            height: Screen.height
            hideOnWindowDeactivate: true
            visible: false
            opacity: 0

            function openWithReveal() {
                opacity = 1
                visible = true
                requestActivate()
                punchiMenuOverlay.openOverlay()
                if (KWindowSystem.isPlatformX11) {
                    Qt.callLater(function() {
                        if (punchiMenuDialog.visible) {
                            punchiMenuDialog.requestActivate()
                            punchiMenuOverlay.forceActiveFocus()
                        }
                    })
                }
            }

            function closeImmediately() {
                punchiMenuOverlay.resetOverlay()
                opacity = 0
                visible = false
            }

            onVisibleChanged: {
                if (!visible) {
                    punchiMenuOverlay.resetOverlay()
                    opacity = 0
                }
            }

            mainItem: PunchiMenuOverlay {
                id: punchiMenuOverlay
                width: Screen.width
                height: Screen.height
                systemDiscovery: root.systemDiscoveryService
                applicationActionsController: dockContextActionsController
                applicationCatalog: root.punchiMenuApplicationCatalog
                favoriteLimitReached: punchiMenuFavoritesController.limitReached
                // qmllint disable unqualified
                applicationCatalogLoaded:
                    root.punchiMenuApplicationCatalogLoaded
                // qmllint enable unqualified
                applicationLayoutController:
                    root.punchiMenuLayoutControllerService
                // qmllint disable unqualified
                dockItemsController: root.dockItemsControllerService
                favorites: punchiMenuFavoritesController.favorites
                applicationIconScale: root.configuredPunchiMenuGridIconScale
                favoriteIconScale: root.configuredPunchiMenuFavoriteIconScale
                folderMaximumColumns:
                    root.configuredPunchiMenuFullScreenFolderMaximumColumns
                folderMaximumRows:
                    root.configuredPunchiMenuFullScreenFolderMaximumRows
                gridColumns: root.configuredPunchiMenuFullScreenGridColumns
                gridRows: root.configuredPunchiMenuFullScreenGridRows
                showDistributionName: root.configuredPunchiMenuShowDistributionName
                showPageNavigationArrows:
                    root.configuredPunchiMenuShowPageNavigationArrows
                showApplicationLabels:
                    root.configuredPunchiMenuShowApplicationLabels
                hoverAnimation: root.configuredPunchiMenuHoverAnimation
                applicationOrderMode:
                    root.configuredPunchiMenuFullScreenApplicationOrder
                closeButtonPosition:
                    root.configuredPunchiMenuFullScreenCloseButtonPosition
                backgroundBlurEnabled: root.configuredPunchiMenuFullScreenBlurEnabled
                backgroundOpacity: root.configuredPunchiMenuFullScreenBackgroundOpacity
                hiddenApplicationIds: root.configuredPunchiMenuHiddenApplicationIds
                onAddFavoriteRequested: function(storageId) {
                    punchiMenuFavoritesController.addFavorite(storageId)
                }
                onRemoveFavoriteRequested: function(storageId) {
                    punchiMenuFavoritesController.removeFavorite(storageId)
                }
                onPinToDockRequested: function(storageId, appName, appIcon, appCommand) {
                    punchiMenuOverlay.showOperationResult(
                        root.dockItemsControllerService.togglePinAppToDock(
                            storageId, appName, appIcon, appCommand))
                }
                onAddToDesktopRequested: function(storageId, appCommand) {
                    punchiMenuOverlay.showOperationResult(
                        root.dockItemsControllerService.pinAppToDesktop(storageId, appCommand))
                }
                onSetApplicationHiddenRequested: function(storageId, hidden) {
                    if (!root.dockItemsControllerService.setPunchiMenuApplicationHidden(
                            storageId, hidden)) {
                        punchiMenuOverlay.showOperationResult(
                            root.dockItemsControllerService.operationResult(
                            false, "persist-failed", ""))
                    }
                }
                onSettingChangeRequested: function(fieldName, value) {
                    if (!root.dockItemsControllerService.setPunchiMenuValue(
                            fieldName, value)) {
                        punchiMenuOverlay.showSettingsPersistenceError()
                    }
                }
                onConfigureRequested: {
                    const itemIndex = root.configuredPunchiMenuItemIndex
                    punchiMenuDialog.closeImmediately()
                    Qt.callLater(function() {
                        root.openDockItemEditor(itemIndex)
                    })
                }
                onCloseFinished: punchiMenuDialog.closeImmediately()
                // qmllint enable unqualified
            }
        }
    }

    Component {
        id: punchiMenuNormalDialogComponent

        PlasmaCore.Dialog {
            id: punchiMenuNormalDialog

            readonly property string menuMode: "normal"
            readonly property bool isX11Session: KWindowSystem.isPlatformX11
            property double lastExternalHideTimestamp: -1
            property bool internalCloseRequested: false
            readonly property int screenMargin: Kirigami.Units.gridUnit * 2
            readonly property int minimumContentWidth:
                Kirigami.Units.gridUnit * 22
            readonly property int minimumContentHeight:
                Kirigami.Units.gridUnit * 16
            readonly property real activeScreenWidth: {
                const containment = Plasmoid.containment
                const geometry = containment
                    ? containment.screenGeometry : null
                const geometryWidth = Number(geometry ? geometry.width : 0)
                return Number.isFinite(geometryWidth) && geometryWidth > 1
                    ? geometryWidth : Number(Screen.width || 0)
            }
            readonly property real activeScreenHeight: {
                const containment = Plasmoid.containment
                const geometry = containment
                    ? containment.screenGeometry : null
                const geometryHeight = Number(geometry ? geometry.height : 0)
                return Number.isFinite(geometryHeight) && geometryHeight > 1
                    ? geometryHeight : Number(Screen.height || 0)
            }
            readonly property PunchiMenuNormalSizeState normalSizeState:
                PunchiMenuNormalSizeState {
                    configuredWidthPercent:
                        root.configuredPunchiMenuNormalWidthPercent
                    configuredHeightPercent:
                        root.configuredPunchiMenuNormalHeightPercent
                    screenWidth: punchiMenuNormalDialog.activeScreenWidth
                    screenHeight: punchiMenuNormalDialog.activeScreenHeight
                    availableWidth: Number(root.availableScreenRect.width || 0)
                    availableHeight: Number(root.availableScreenRect.height || 0)
                    screenMargin: punchiMenuNormalDialog.screenMargin
                    contentMargin: Kirigami.Units.largeSpacing
                    minimumContentWidth:
                        punchiMenuNormalDialog.minimumContentWidth
                    minimumContentHeight:
                        punchiMenuNormalDialog.minimumContentHeight
                }
            readonly property int desiredContentWidth:
                normalSizeState.appliedContentWidth
            readonly property int desiredContentHeight:
                normalSizeState.appliedContentHeight

            // The normal menu is a lazily created component whose owner ids
            // remain available in the plasmoid runtime context.
            // qmllint disable unqualified
            // PunchiMenuNormalPlacement owns the final window coordinates.
            // A visualParent makes PlasmaQuick::Dialog recompute popupPosition()
            // after our configured panel gap has already been applied.
            visualParent: null
            location: PlasmaCore.Types.Floating
            type: PlasmaCore.Dialog.PopupMenu
            flags: isX11Session
                ? Qt.Popup | Qt.FramelessWindowHint
                : Qt.Dialog | Qt.FramelessWindowHint | Qt.WindowStaysOnTopHint
            backgroundHints: PlasmaCore.Dialog.NoBackground
            hideOnWindowDeactivate: true
            visible: false
            opacity: 0

            readonly property Punchi.BlurBehindController normalBlurController:
                Punchi.BlurBehindController {
                    window: punchiMenuNormalDialog
                    fullWindow: false
                    maskSource: punchiMenuNormal.backgroundBlurMaskSource
                    useMaskSourceInsets: true
                    maskOffset: punchiMenuNormal.backgroundBlurMaskOffset
                    enabled: punchiMenuNormalDialog.visible
                        && root.configuredPunchiMenuNormalBlurEnabled
                }

            readonly property PunchiMenuNormalPlacement normalPlacement: PunchiMenuNormalPlacement {

                inPanel: root.inPanel
                placementMode: root.configuredPunchiMenuNormalPlacementMode
                panelLocation: dockGeometry.effectivePanelLocation
                availableScreenRect: root.availableScreenRect
                screenGeometry: Plasmoid.containment
                    && Plasmoid.containment.screenGeometry
                    ? Plasmoid.containment.screenGeometry
                    : Qt.rect(0, 0, Screen.width, Screen.height)
                itemAnchor: root.punchiMenuAnchorItem
                floatingDockAnchor: root.floatingDockAnchor
                panelWindow: root.Window.window
                panelThickness: dockGeometry.detectedPanelThickness
                menuWidth: punchiMenuNormalDialog.width
                menuHeight: punchiMenuNormalDialog.height
                panelGap: root.configuredPunchiMenuNormalPanelGap
                floatingGap: root.configuredPunchiMenuNormalPanelGap
                screenInset: root.configuredPunchiMenuNormalPlacementMode === "anchored"
                    ? root.configuredPunchiMenuNormalPanelGap
                    : 0
                themeFrameLeftMargin: punchiMenuNormalDialog.themeFrameMargin("left")
                themeFrameTopMargin: punchiMenuNormalDialog.themeFrameMargin("top")
                themeFrameRightMargin: punchiMenuNormalDialog.themeFrameMargin("right")
                themeFrameBottomMargin: punchiMenuNormalDialog.themeFrameMargin("bottom")
                surfaceFrameLeftMargin: root.inPanel
                    ? 0 : dockBackground.backgroundFrameInset("left")
                surfaceFrameTopMargin: root.inPanel
                    ? 0 : dockBackground.backgroundFrameInset("top")
                surfaceFrameRightMargin: root.inPanel
                    ? 0 : dockBackground.backgroundFrameInset("right")
                surfaceFrameBottomMargin: root.inPanel
                    ? 0 : dockBackground.backgroundFrameInset("bottom")
            }

            function positionAtAnchor() {
                const targetPosition = normalPlacement.calculatePosition()
                x = targetPosition.x
                y = targetPosition.y
            }

            function scheduleReposition() {
                if (visible) {
                    Qt.callLater(positionAtAnchor)
                }
            }

            function themeFrameMargin(side) {
                const nativeMargins = margins
                const requestedMargin = nativeMargins
                    ? Number(nativeMargins[side])
                    : 0
                return Number.isFinite(requestedMargin)
                    ? Math.max(0, requestedMargin)
                    : 0
            }

            onWidthChanged: scheduleReposition()
            onHeightChanged: scheduleReposition()

            readonly property Connections configurationConnections: Connections {
                target: root
                function onConfiguredPunchiMenuNormalPlacementModeChanged() {
                    punchiMenuNormalDialog.scheduleReposition()
                }
                function onConfiguredPunchiMenuNormalPanelGapChanged() {
                    punchiMenuNormalDialog.scheduleReposition()
                }
                function onConfiguredPunchiMenuNormalBlurEnabledChanged() {
                    Qt.callLater(function() {
                        punchiMenuNormalDialog.normalBlurController.reapply()
                    })
                }
            }

            function consumeRecentExternalHide() {
                const hideTimestamp = lastExternalHideTimestamp
                lastExternalHideTimestamp = -1
                if (hideTimestamp < 0) {
                    return false
                }
                const elapsed = Date.now() - hideTimestamp
                // QtStyleHints exposes this property at runtime, but qmllint
                // resolves Qt.styleHints as a generic QObject.
                // qmllint disable missing-property
                const guardInterval = Math.max(1,
                    Qt.styleHints.mouseDoubleClickInterval)
                // qmllint enable missing-property
                return elapsed >= 0
                    && elapsed <= guardInterval
            }

            function finishOpening() {
                if (!visible) {
                    return
                }
                positionAtAnchor()
                opacity = 1
                requestActivate()
                Qt.callLater(function() {
                    punchiMenuNormalDialog.normalBlurController.reapply()
                })
                punchiMenuFavoritesController.refresh()
                punchiMenuNormal.openMenu()
            }

            function openWithReveal() {
                internalCloseRequested = false
                lastExternalHideTimestamp = -1
                opacity = 0
                normalSizeState.applyConfiguredDimensions()
                positionAtAnchor()
                visible = true
                Qt.callLater(finishOpening)
            }

            readonly property Timer normalDialogCloseTimer: Timer {
                id: normalDialogCloseTimer
                interval: 160
                repeat: false
                onTriggered: {
                    punchiMenuNormalDialog.closeImmediately()
                }
            }

            function closeWithFade() {
                if (!visible || normalDialogCloseTimer.running) {
                    return
                }
                internalCloseRequested = true
                punchiMenuNormal.forceClose()
                normalDialogCloseTimer.restart()
            }

            function closeImmediately() {
                normalDialogCloseTimer.stop()
                internalCloseRequested = true
                lastExternalHideTimestamp = -1
                punchiMenuNormal.resetMenu()
                opacity = 0
                visible = false
                Qt.callLater(function() {
                    punchiMenuNormalDialog.internalCloseRequested = false
                })
            }

            onVisibleChanged: {
                if (!visible) {
                    if (!internalCloseRequested) {
                        lastExternalHideTimestamp = Date.now()
                    }
                    punchiMenuNormal.resetMenu()
                    opacity = 0
                }
            }

            // qmllint disable unqualified
            mainItem: PunchiMenuNormal {
                id: punchiMenuNormal
                width: punchiMenuNormalDialog.desiredContentWidth
                height: punchiMenuNormalDialog.desiredContentHeight
                Layout.minimumWidth: punchiMenuNormalDialog.desiredContentWidth
                Layout.preferredWidth: punchiMenuNormalDialog.desiredContentWidth
                Layout.maximumWidth: punchiMenuNormalDialog.desiredContentWidth
                Layout.minimumHeight: punchiMenuNormalDialog.desiredContentHeight
                Layout.preferredHeight: punchiMenuNormalDialog.desiredContentHeight
                Layout.maximumHeight: punchiMenuNormalDialog.desiredContentHeight
                systemDiscovery: root.systemDiscoveryService
                applicationActionsController: dockContextActionsController
                applicationCatalog: root.punchiMenuApplicationCatalog
                applicationLayoutController:
                    root.punchiMenuLayoutControllerService
                dockItemsController: root.dockItemsControllerService
                applicationIconScale: root.configuredPunchiMenuGridIconScale
                favoriteIconScale: root.configuredPunchiMenuFavoriteIconScale
                folderMaximumColumns:
                    root.configuredPunchiMenuNormalFolderMaximumColumns
                folderMaximumRows:
                    root.configuredPunchiMenuNormalFolderMaximumRows
                showApplicationLabels:
                    root.configuredPunchiMenuShowApplicationLabels
                hoverAnimation: root.configuredPunchiMenuHoverAnimation
                sortApplicationsAlphabetically:
                    root.configuredPunchiMenuSortApplicationsAlphabetically
                backgroundBlurEnabled:
                    root.configuredPunchiMenuNormalBlurEnabled
                backgroundOpacity: root.configuredPunchiMenuNormalBackgroundOpacity
                normalFloatingLabelShorteningEnabled:
                    root.configuredPunchiMenuNormalFloatingLabelShorteningEnabled
                normalFloatingLabelVisibleCharacters:
                    root.configuredPunchiMenuNormalFloatingLabelVisibleCharacters
                normalFloatingTextShadowsEnabled:
                    root.configuredPunchiMenuNormalFloatingTextShadowsEnabled
                normalFloatingTextShadowPercent:
                    root.configuredPunchiMenuNormalFloatingTextShadowPercent
                normalPlacementMode:
                    root.configuredPunchiMenuNormalPlacementMode
                normalPanelDistancePercent:
                    root.configuredPunchiMenuNormalPanelDistancePercent
                normalWidthPercent: root.configuredPunchiMenuNormalWidthPercent
                normalHeightPercent: root.configuredPunchiMenuNormalHeightPercent
                showCategories: root.configuredPunchiMenuNormalShowCategories
                categoryGroupingEnabled: root.configuredPunchiMenuNormalCategoryGrouping
                themeFrameLeftMargin: punchiMenuNormalDialog.themeFrameMargin("left")
                themeFrameTopMargin: punchiMenuNormalDialog.themeFrameMargin("top")
                themeFrameRightMargin: punchiMenuNormalDialog.themeFrameMargin("right")
                themeFrameBottomMargin: punchiMenuNormalDialog.themeFrameMargin("bottom")
                favorites: punchiMenuFavoritesController.favorites
                favoriteLimitReached: punchiMenuFavoritesController.limitReached
                hiddenApplicationIds: root.configuredPunchiMenuHiddenApplicationIds
                onAddFavoriteRequested: function(storageId) {
                    punchiMenuFavoritesController.addFavorite(storageId)
                }
                onRemoveFavoriteRequested: function(storageId) {
                    punchiMenuFavoritesController.removeFavorite(storageId)
                }
                onPinToDockRequested: function(storageId, appName, appIcon, appCommand) {
                    punchiMenuNormal.showOperationResult(
                        root.dockItemsControllerService.togglePinAppToDock(
                            storageId, appName, appIcon, appCommand))
                }
                onAddToDesktopRequested: function(storageId, appCommand) {
                    punchiMenuNormal.showOperationResult(
                        root.dockItemsControllerService.pinAppToDesktop(storageId, appCommand))
                }
                onSetApplicationHiddenRequested: function(storageId, hidden) {
                    if (!root.dockItemsControllerService.setPunchiMenuApplicationHidden(
                            storageId, hidden)) {
                        punchiMenuNormal.showOperationResult(
                            root.dockItemsControllerService.operationResult(
                                false, "persist-failed", ""))
                    }
                }
                onSettingChangeRequested: function(fieldName, value) {
                    if (!root.dockItemsControllerService.setPunchiMenuValue(
                            fieldName, value)) {
                        punchiMenuNormal.showSettingsPersistenceError()
                    }
                }
                onConfigureRequested: {
                    const itemIndex = root.configuredPunchiMenuItemIndex
                    punchiMenuNormalDialog.closeImmediately()
                    Qt.callLater(function() {
                        root.openDockItemEditor(itemIndex)
                    })
                }
                onCloseFinished: punchiMenuNormalDialog.closeImmediately()
            }
            // qmllint enable unqualified
        }
    }

    Component {
        id: punchiMenuCompactDialogComponent

        PlasmaCore.Dialog {
            id: punchiMenuCompactDialog

            readonly property string menuMode: "compact"
            readonly property bool isX11Session: KWindowSystem.isPlatformX11
            property double lastExternalHideTimestamp: -1
            property bool internalCloseRequested: false

            readonly property int defaultContentWidth: Math.round(punchiMenuCompact.implicitWidth)
            readonly property int defaultContentHeight: Math.round(punchiMenuCompact.implicitHeight)

            readonly property int desiredContentWidth: Math.max(
                Math.round(Kirigami.Units.gridUnit * 15),
                defaultContentWidth)
            readonly property int desiredContentHeight: Math.max(
                Math.round(Kirigami.Units.gridUnit * 15),
                defaultContentHeight)

            // qmllint disable unqualified
            visualParent: null
            location: PlasmaCore.Types.Floating
            type: PlasmaCore.Dialog.PopupMenu
            flags: isX11Session
                ? Qt.Popup | Qt.FramelessWindowHint
                : Qt.Dialog | Qt.FramelessWindowHint | Qt.WindowStaysOnTopHint
            backgroundHints: PlasmaCore.Dialog.NoBackground
            hideOnWindowDeactivate: true
            visible: false
            opacity: 0

            readonly property Punchi.BlurBehindController compactBlurController:
                Punchi.BlurBehindController {
                    window: punchiMenuCompactDialog
                    fullWindow: false
                    maskSource: punchiMenuCompact.backgroundBlurMaskSource
                    useMaskSourceInsets: true
                    maskOffset: punchiMenuCompact.backgroundBlurMaskOffset
                    enabled: punchiMenuCompactDialog.visible
                        && root.configuredPunchiMenuCompactBlurEnabled
                }

            readonly property PunchiMenuNormalPlacement compactPlacement: PunchiMenuNormalPlacement {
                inPanel: root.inPanel
                placementMode: "anchored"
                panelLocation: dockGeometry.effectivePanelLocation
                availableScreenRect: root.availableScreenRect
                screenGeometry: Plasmoid.containment
                    && Plasmoid.containment.screenGeometry
                    ? Plasmoid.containment.screenGeometry
                    : Qt.rect(0, 0, Screen.width, Screen.height)
                itemAnchor: root.punchiMenuAnchorItem
                floatingDockAnchor: root.floatingDockAnchor
                panelWindow: root.Window.window
                panelThickness: dockGeometry.detectedPanelThickness
                menuWidth: punchiMenuCompactDialog.width
                menuHeight: punchiMenuCompactDialog.height
                horizontalAnchorWidth: punchiMenuCompact.primarySurfaceWidth
                panelGap: root.configuredPunchiMenuNormalPanelGap
                floatingGap: root.configuredPunchiMenuNormalPanelGap
                screenInset: root.configuredPunchiMenuNormalPanelGap
                themeFrameLeftMargin: punchiMenuCompactDialog.themeFrameMargin("left")
                themeFrameTopMargin: punchiMenuCompactDialog.themeFrameMargin("top")
                themeFrameRightMargin: punchiMenuCompactDialog.themeFrameMargin("right")
                themeFrameBottomMargin: punchiMenuCompactDialog.themeFrameMargin("bottom")
                surfaceFrameLeftMargin: root.inPanel
                    ? 0 : dockBackground.backgroundFrameInset("left")
                surfaceFrameTopMargin: root.inPanel
                    ? 0 : dockBackground.backgroundFrameInset("top")
                surfaceFrameRightMargin: root.inPanel
                    ? 0 : dockBackground.backgroundFrameInset("right")
                surfaceFrameBottomMargin: root.inPanel
                    ? 0 : dockBackground.backgroundFrameInset("bottom")
            }

            function positionAtAnchor() {
                const targetPosition = compactPlacement.calculatePosition()
                x = targetPosition.x
                y = targetPosition.y
            }

            function scheduleReposition() {
                if (visible) {
                    Qt.callLater(positionAtAnchor)
                }
            }

            function themeFrameMargin(side) {
                const nativeMargins = margins
                const requestedMargin = nativeMargins
                    ? Number(nativeMargins[side])
                    : 0
                return Number.isFinite(requestedMargin)
                    ? Math.max(0, requestedMargin)
                    : 0
            }

            onWidthChanged: scheduleReposition()
            onHeightChanged: scheduleReposition()

            function recordExternalHide() {
                lastExternalHideTimestamp = Date.now()
            }

            function consumeRecentExternalHide() {
                if (lastExternalHideTimestamp <= 0) {
                    return false
                }
                const elapsedMs = Date.now() - lastExternalHideTimestamp
                lastExternalHideTimestamp = -1
                return elapsedMs >= 0 && elapsedMs < 350
            }

            readonly property Connections configurationConnections: Connections {
                target: root
                function onInPanelChanged() {
                    punchiMenuCompactDialog.scheduleReposition()
                }
                function onPunchiMenuAnchorItemChanged() {
                    punchiMenuCompactDialog.scheduleReposition()
                }
                function onFloatingDockAnchorChanged() {
                    punchiMenuCompactDialog.scheduleReposition()
                }
                function onConfiguredPunchiMenuNormalPanelGapChanged() {
                    punchiMenuCompactDialog.scheduleReposition()
                }
                function onConfiguredPunchiMenuCompactBlurEnabledChanged() {
                    if (punchiMenuCompactDialog.visible) {
                        punchiMenuCompactDialog.compactBlurController.reapply()
                    }
                }
            }

            readonly property Connections dockGeometryConnections: Connections {
                target: dockGeometry
                function onDetectedPanelThicknessChanged() {
                    punchiMenuCompactDialog.scheduleReposition()
                }
                function onEffectivePanelLocationChanged() {
                    punchiMenuCompactDialog.scheduleReposition()
                }
            }

            onVisibleChanged: {
                if (!visible) {
                    recordExternalHide()
                    opacity = 0
                    punchiMenuCompact.resetMenu()
                }
            }

            function openWithReveal() {
                internalCloseRequested = false
                positionAtAnchor()
                visible = true
                opacity = 1
                requestActivate()
                Qt.callLater(function() {
                    punchiMenuCompactDialog.compactBlurController.reapply()
                })
                punchiMenuCompact.openMenu()
            }

            readonly property Timer compactDialogCloseTimer: Timer {
                id: compactDialogCloseTimer
                interval: 160
                repeat: false
                onTriggered: {
                    punchiMenuCompactDialog.closeImmediately()
                }
            }

            function closeWithFade() {
                if (!visible || compactDialogCloseTimer.running) {
                    return
                }
                internalCloseRequested = true
                punchiMenuCompact.forceClose()
                compactDialogCloseTimer.restart()
            }

            function closeImmediately() {
                compactDialogCloseTimer.stop()
                internalCloseRequested = true
                visible = false
                opacity = 0
                punchiMenuCompact.resetMenu()
                Qt.callLater(function() {
                    punchiMenuCompactDialog.internalCloseRequested = false
                })
            }

            mainItem: PunchiMenuCompact {
                id: punchiMenuCompact
                width: punchiMenuCompactDialog.desiredContentWidth
                height: punchiMenuCompactDialog.desiredContentHeight
                Layout.minimumWidth: punchiMenuCompactDialog.desiredContentWidth
                Layout.preferredWidth: punchiMenuCompactDialog.desiredContentWidth
                Layout.maximumWidth: punchiMenuCompactDialog.desiredContentWidth
                Layout.minimumHeight: punchiMenuCompactDialog.desiredContentHeight
                Layout.preferredHeight: punchiMenuCompactDialog.desiredContentHeight
                Layout.maximumHeight: punchiMenuCompactDialog.desiredContentHeight
                systemDiscovery: root.systemDiscoveryService
                applicationActionsController: dockContextActionsController
                applicationCatalog: root.punchiMenuApplicationCatalog
                dockItemsController: root.dockItemsControllerService
                showApplicationLabels: root.configuredPunchiMenuShowApplicationLabels
                hoverAnimation: root.configuredPunchiMenuHoverAnimation
                sortApplicationsAlphabetically: root.configuredPunchiMenuSortApplicationsAlphabetically
                backgroundBlurEnabled: root.configuredPunchiMenuCompactBlurEnabled
                backgroundOpacity: root.configuredPunchiMenuCompactBackgroundOpacity
                compactShowQuickLaunchers: root.configuredPunchiMenuCompactShowQuickLaunchers
                normalPanelDistancePercent:
                    root.configuredPunchiMenuNormalPanelDistancePercent
                themeFrameLeftMargin: punchiMenuCompactDialog.themeFrameMargin("left")
                themeFrameTopMargin: punchiMenuCompactDialog.themeFrameMargin("top")
                themeFrameRightMargin: punchiMenuCompactDialog.themeFrameMargin("right")
                themeFrameBottomMargin: punchiMenuCompactDialog.themeFrameMargin("bottom")
                favorites: punchiMenuFavoritesController.favorites
                favoriteLimitReached: punchiMenuFavoritesController.limitReached

                onAddFavoriteRequested: function(storageId) {
                    punchiMenuFavoritesController.addFavorite(storageId)
                }
                onRemoveFavoriteRequested: function(storageId) {
                    punchiMenuFavoritesController.removeFavorite(storageId)
                }
                onPinToDockRequested: function(storageId, appName, appIcon, appCommand) {
                    root.dockItemsControllerService.togglePinAppToDock(
                        storageId, appName, appIcon, appCommand)
                }
                onAddToDesktopRequested: function(storageId, appCommand) {
                    root.dockItemsControllerService.pinAppToDesktop(storageId, appCommand)
                }
                onSetApplicationHiddenRequested: function(storageId, hidden) {
                    root.dockItemsControllerService.setPunchiMenuApplicationHidden(
                        storageId, hidden)
                }
                onApplicationLaunched: punchiMenuCompactDialog.closeWithFade()
                onMenuCloseRequested: punchiMenuCompactDialog.closeWithFade()
                onCloseFinished: punchiMenuCompactDialog.closeImmediately()
                onSettingChangeRequested: function(fieldName, value) {
                    root.dockItemsControllerService.setPunchiMenuValue(fieldName, value)
                }
            }
            // qmllint enable unqualified
        }
    }

    TaskModelController {
        id: taskController
        dockItems: dockItemsController.dockItems
        showActiveTasks: Plasmoid.configuration.showActiveTasks
        currentDesktopOnly: Plasmoid.configuration.showTasksCurrentDesktopOnly
        currentActivityOnly: Plasmoid.configuration.showTasksCurrentActivityOnly
        currentScreenOnly: Plasmoid.configuration.showTasksCurrentScreenOnly
        screenGeometry: Plasmoid.containment
            ? Plasmoid.containment.screenGeometry : Qt.rect(0, 0, 0, 0)
        windowGroupingMode: String(Plasmoid.configuration.windowGroupingMode || "application")
        maxDynamicGroups: Math.max(1, Math.min(20,
            Number(Plasmoid.configuration.maxDynamicTaskGroups || 8)))
        automaticDynamicGroups: dockGeometry.panelFillLengthEnabled
        dynamicGroupCapacity: root.panelDynamicGroupCapacity
        systemDiscovery: systemDiscovery
        onStructureChanged: root.taskStructureChanged()
    }
    Loader {
        id: recentApplicationsLoader
        active: dockConfig.showRecentApplications
        sourceComponent: RecentApplicationsController {
            maximumItems: dockConfig.recentApplicationsCount
            dockItems: dockItemsController.dockItems
            systemDiscovery: systemDiscovery
        }
    }
    function invalidatePunchiMenuInstance() {
        if (punchiMenuDialogInstance && !punchiMenuDialogInstance.visible) {
            punchiMenuOpenPending = false
            punchiMenuDialogInstance.destroy()
            punchiMenuDialogInstance = null
            punchiMenuWarmTimer.restart()
        }
    }

    function invalidateControlCenterInstance() {
        if (controlCenterDialogInstance
                && (!configuredControlCenterItem
                    || controlCenterDialogInstance.controlCenterMode
                        !== root.configuredControlCenterMode)) {
            controlCenterDialogInstance.closeImmediately()
            controlCenterDialogInstance.destroy()
            controlCenterDialogInstance = null
            controlCenterAnchorItem = null
        }
    }

    function synchronizePunchiMenuLayoutController() {
        punchiMenuLayoutController.layoutDocument
            = dockItemsController.punchiMenuApplicationLayout()
    }

    DockItemsController {
        id: dockItemsController
        objectName: "dockItemsController"
        dynamicApplicationsEnabled: Plasmoid.configuration.showActiveTasks
        recentApplicationsEnabled: dockConfig.showRecentApplications
        recentApplicationsPosition: Plasmoid.configuration.recentApplicationsPosition
        runtimeService: runtimeService
        persistenceAdapter: dockItemsPersistenceAdapter
        systemDiscovery: systemDiscovery
        taskController: taskController
        trashIntegration: trashIntegration
        minimizeEffect: dockConfig.dockWindowMinimizeEffect
        onConfigurationChanged: {
            root.synchronizePunchiMenuLayoutController()
            root.invalidatePunchiMenuInstance()
            root.invalidateControlCenterInstance()
        }
    }
    PunchiMenuFavoritesController {
        id: punchiMenuFavoritesController
        systemDiscovery: systemDiscovery
    }
    DockContextActionsController {
        id: dockContextActionsController
        objectName: "dockContextActionsController"
        systemDiscovery: systemDiscovery
        taskController: taskController
        mprisController: mprisController
        dockItemsController: dockItemsController
        showConfigureDockAction: Plasmoid.configuration.showConfigureDockAction !== false
        configureDockHandler: function() {
            return root.openDockConfiguration()
        }
        moveDynamicApplicationsHandler: function() {
            return root.requestDynamicApplicationsMoveMode()
        }
        recentContainerActive: dockConfig.showRecentApplications
            && dockConfig.recentApplicationsMode === "container"
        recentApplicationsActive: dockConfig.showRecentApplications
        verticalDock: dockGeometry.verticalPanel
        folderFanScrollEnabled: dockConfig.folderFanScrollEnabled
        disableRecentApplicationsHandler: function() {
            return dockConfig.disableRecentApplications()
        }
        setRecentContainerViewHandler: function(layout) {
            return dockConfig.setRecentApplicationsContainerLayout(layout)
        }
    }
    DropFeedbackPopup {
        id: dropFeedbackPopup
    }
    readonly property bool virtualDesktopInfoAvailable:
        TaskManagerCompatibility.supportsVirtualDesktopInfo(Qt.platform.pluginName)
    readonly property string currentVirtualDesktopId:
        virtualDesktopInfoAvailable
            ? String(virtualDesktopInfo.currentDesktop || "")
            : ""
    readonly property bool singleVirtualDesktopMode: virtualDesktopInfoAvailable
        && Plasmoid.configuration.virtualDesktopMode === "single"
        && Plasmoid.configuration.targetVirtualDesktop !== ""
    readonly property bool hiddenByVirtualDesktop: singleVirtualDesktopMode
        && currentVirtualDesktopId !== Plasmoid.configuration.targetVirtualDesktop
    property int panelDynamicGroupCapacity: -1

    // Translation functions and controller ids are provided by the plasmoid
    // context and remain valid at runtime.
    // qmllint disable unqualified
    function openDockConfiguration() {
        const configureAction = Plasmoid.internalAction("configure")
        if (!configureAction || configureAction.enabled === false) {
            return false
        }

        Plasmoid.configuration.pendingEditDockItemIndex = -1
        // Persist the hand-off before opening the KCM, which may run in a
        // separate configuration context.
        // qmllint disable missing-property
        Plasmoid.configuration.writeConfig()
        // qmllint enable missing-property
        configureAction.trigger()
        return true
    }

    function openDockItemEditor(index) {
        if (!Number.isInteger(index) || index < 0) {
            return false
        }

        const configureAction = Plasmoid.internalAction("configure")
        if (!configureAction || configureAction.enabled === false) {
            return false
        }

        Plasmoid.configuration.pendingEditDockItemIndex = index
        // Persist the hand-off before opening the KCM, which may run in a
        // separate configuration context.
        // qmllint disable missing-property
        Plasmoid.configuration.writeConfig()
        // qmllint enable missing-property
        configureAction.trigger()
        return true
    }

    function droppedUrlErrorMessage(result) {
        const errorCode = String(result && result.errorCode || "")
        if (errorCode === "noUrls") {
            return i18nc("@info:status", "No local files were found in this drop.")
        }
        if (errorCode === "tooManyUrls") {
            const maximumCount = Number(result.maximumUrlCount || 64)
            return i18nc("@info:status", "You can open up to %1 local files at once.",
                maximumCount)
        }
        if (errorCode === "invalidUrl") {
            return i18nc("@info:status", "The drop contains an invalid local file location.")
        }
        if (errorCode === "unsupportedScheme") {
            return i18nc("@info:status", "Only local files can be opened with an application.")
        }
        if (errorCode === "urlTooLong") {
            return i18nc("@info:status", "A file location is too long to open safely.")
        }
        if (errorCode === "batchTooLarge") {
            return i18nc("@info:status", "The dropped file list is too large to open safely.")
        }
        if (errorCode === "applicationUnavailable") {
            return i18nc("@info:status", "This application cannot be resolved safely for file opening.")
        }
        return i18nc("@info:status", "The dropped files could not be opened.")
    }

    function handleApplicationUrlsDrop(item, taskRows, urls, visualParent,
            coordinator) {
        const result = dockItemsController.handleApplicationUrlsDrop(
            item, taskRows, urls)
        if (!result.accepted) {
            dropFeedbackPopup.presentFeedback(visualParent,
                root.droppedUrlErrorMessage(result))
            return
        }
        dropFeedbackPopup.dismissFeedback()
        if (coordinator) {
            coordinator.closeAllPopups(null)
        }
    }

    function handleContainerApplicationLauncherDrop(urls, targetIndex,
            expectedContainerText, visualParent, coordinator) {
        const result = dockItemsController.addApplicationLauncherToContainer(
            urls, targetIndex, expectedContainerText)
        if (!result.success) {
            dropFeedbackPopup.presentFeedback(visualParent, result.message,
                false)
            return
        }

        dropFeedbackPopup.dismissFeedback()
        const folderPopup = coordinator
            ? coordinator.folderPopupDialogRef : null
        const activeFolderMatches = folderPopup && folderPopup.visible
            && dockItemsController.canonicalJsonText(
                coordinator.activeFolderData) === expectedContainerText
        if (result.success && activeFolderMatches && result.container) {
            coordinator.activeFolderData = result.container
        }
    }

    function launchConfiguredMediaPlayer(item, playWhenReady) {
        const storageId = String(
            item.defaultPlayerStorageId || "").substring(0, 512)
        if (storageId.length === 0) {
            return
        }

        taskController.cancelPendingMediaWindowMinimize()
        if (item.openPlayerMinimized === true) {
            taskController.requestMinimizeNextApplicationWindow(
                String(item.defaultPlayerAppId || "").substring(0, 512),
                storageId)
        }
        if (playWhenReady) {
            dockMediaController.requestPlayWhenAvailable(10000)
        }
        systemDiscovery.launchApplication(storageId)
    }
    // qmllint enable unqualified

    implicitWidth: inPanel ? dockGeometry.panelPreferredWidth : 0
    implicitHeight: inPanel ? dockGeometry.panelPreferredHeight : 0
    switchWidth: inPanel ? dockGeometry.panelPreferredWidth : Math.ceil(dockGeometry.panelItemWidth)
    switchHeight: inPanel ? dockGeometry.panelPreferredHeight : Math.ceil(dockGeometry.panelItemHeight)

    function applyFloatingOrientationFootprint() {
        if (inPanel || !floatingDockAnchor) {
            return
        }

        const targetWidth = Math.ceil(floatingDockAnchor.implicitWidth)
        const targetHeight = Math.ceil(floatingDockAnchor.implicitHeight)
        if (targetWidth <= 0 || targetHeight <= 0) {
            return
        }

        const centerX = x + (width / 2)
        const centerY = y + (height / 2)
        width = targetWidth
        height = targetHeight
        x = Math.round(centerX - (width / 2))
        y = Math.round(centerY - (height / 2))
        dockGeometry.updateFloatingScreenEdge(floatingDockAnchor)
    }

    onFloatingVerticalChanged: {
        if (floatingOrientationReady) {
            floatingOrientationFootprintTimer.restart()
        }
    }
    Component.onCompleted: {
        floatingOrientationReady = true
        Qt.callLater(function() {
            systemDiscovery.requestApplicationCatalog()
        })
        Qt.callLater(root.synchronizePunchiMenuLayoutController)
        Qt.callLater(root.applyConfiguredPanelLengthMode)
        Qt.callLater(root.applyConfiguredPanelAlignmentMode)
        Qt.callLater(root.applyConfiguredPanelFloatingMode)
        Qt.callLater(function() {
            root.applyConfiguredPanelVisibilityMode()
            if (root.inPanel
                    && (root.configuredPanelVisibilityMode === "system"
                        || !!root.Window.window)) {
                root.panelVisibilitySyncReady = true
            }
        })
        Qt.callLater(root.applyConfiguredPanelThickness)
        Qt.callLater(root.applyConfiguredPanelOpacityMode)
    }

    Timer {
        id: floatingOrientationFootprintTimer
        interval: 50
        repeat: false
        onTriggered: root.applyFloatingOrientationFootprint()
    }

    Layout.fillWidth: inPanel && !hiddenByVirtualDesktop
        && (dockGeometry.verticalPanel || dockGeometry.panelFillLengthEnabled)
    Layout.fillHeight: inPanel && !hiddenByVirtualDesktop
        && (dockGeometry.horizontalPanel || dockGeometry.panelFillLengthEnabled)
    Layout.minimumWidth: inPanel ? dockGeometry.panelMinimumWidth : -1
    Layout.minimumHeight: inPanel ? dockGeometry.panelMinimumHeight : -1
    Layout.preferredWidth: inPanel ? dockGeometry.panelPreferredWidth : -1
    Layout.preferredHeight: inPanel ? dockGeometry.panelPreferredHeight : -1

    Punchi.TrashIntegration {
        id: trashIntegration
        // qmllint disable unqualified
        onOperationFailed: function(operation, message) {
            console.warn("Punchi Dock:", operation, message)
        }
        // qmllint enable unqualified
    }

    fullRepresentation: Item {
        id: mainContainer
        objectName: "punchiDockFullRepresentation"
        property bool contextMenuVisible: false
        readonly property bool dynamicApplicationsMoveModeActive:
            dockLayout.persistentMoveModeActive

        function enterDynamicApplicationsMoveMode() {
            return dockLayout.enterDynamicApplicationsMoveMode()
        }

        // Leaving the mode releases the panel-visibility lease, so callers that
        // start it programmatically can settle it the same way Escape does.
        function cancelDynamicApplicationsMoveMode() {
            if (!dockLayout.persistentMoveModeActive
                    && !dockLayout.persistentDragActive) {
                return false
            }
            dockLayout.cancelPersistentDrag()
            return true
        }


        Component.onCompleted:
            root.dynamicApplicationsMoveModeTarget = mainContainer
        Component.onDestruction: {
            if (root.dynamicApplicationsMoveModeTarget === mainContainer) {
                root.dynamicApplicationsMoveModeTarget = null
            }
        }
        // fullRepresentation is compiled as a nested component, so qmllint
        // cannot resolve accesses to the owning PlasmoidItem even though
        // Plasma provides that lexical context at runtime.
        // qmllint disable unqualified
        visible: !root.hiddenByVirtualDesktop
        enabled: visible
        implicitWidth: visible ? dockGeometry.panelPreferredWidth : 0
        implicitHeight: visible ? dockGeometry.panelPreferredHeight : 0
        Layout.fillWidth: root.inPanel && visible
            && (dockGeometry.verticalPanel || dockGeometry.panelFillLengthEnabled)
        Layout.fillHeight: root.inPanel && visible
            && (dockGeometry.horizontalPanel || dockGeometry.panelFillLengthEnabled)
        Layout.minimumWidth: dockGeometry.panelMinimumWidth
        Layout.minimumHeight: dockGeometry.panelMinimumHeight
        Layout.preferredWidth: dockGeometry.panelPreferredWidth
        Layout.preferredHeight: dockGeometry.panelPreferredHeight
        // qmllint enable unqualified

        Connections {
            target: dockContextActionsController
            function onShowAllPlacesRequested(applicationId) {
                popupCoordinator.expandActiveContextMenuPlaces(applicationId)
            }
        }

        PopupCoordinator {
            id: popupCoordinator
            objectName: "popupCoordinator"
            folderItemsControllerRef: root.dockItemsControllerService
            inPanel: root.inPanel
            panelPopupDirection: dockGeometry.popupDirection
            availableScreenRect: root.availableScreenRect
            // qmllint disable unqualified
            geometryStateRef: dockGeometry
            // qmllint enable unqualified
            dockFallbackAnchor: dockWrapper
            taskStructureSource: root
            taskControllerRef: taskController
            mprisControllerRef: mprisController
            trashIntegrationRef: trashIntegration
            trashContextContentRef: trashContextContent
            notePopupContentRef: notePopupContent
            taskWindowsPopupContentRef: taskWindowsPopupContent
            taskPopupSurfaceRef: taskPopupSurface
            taskPopupAnimatedContentRef: taskPopupAnimatedContent
            stableTaskPopupAnchorRef: stableTaskPopupAnchor
            // These ids belong to the owning full representation.
            // qmllint disable unqualified
            mediaHoverMode: dockConfig.mediaControlsMode
            mediaHoverEnabled: dockConfig.mediaControlsOnHover
            windowPreviewsEnabled: dockConfig.windowPreviewStyle !== "none"
            // qmllint enable unqualified
            folderPopupDialogRef: folderPopupDialog
            calendarPopupDialogRef: calendarPopupDialog
            trashMenuDialogRef: trashMenuDialog
            trashConfirmationDialogRef: trashConfirmationDialog
            notePopupDialogRef: notePopupDialog
            appActionsDialogRef: appActionsDialog
            taskWindowsDialogRef: taskWindowsDialog
            taskOverflowDialogRef: taskOverflowDialog
            // The dynamic PunchiMenu instance belongs to the owning PlasmoidItem.
            // qmllint disable unqualified
            punchiMenuDialogRef: root.punchiMenuDialogInstance
            // qmllint enable unqualified
            applicationIdentityResolver: function(itemData) {
                return dockContextActionsController.applicationIdentityForItem(itemData)
            }
            // qmllint disable unqualified
            contextActionsResolver: function(itemData, rows, itemOrigin, persistentIndex, options) {
                return dockContextActionsController.actionsForItem(
                    itemData, rows, itemOrigin, persistentIndex, options)
            }
            // qmllint enable unqualified
        }

        // qmllint disable unqualified
        Connections {
            target: trashIntegration

            function onOperationSucceeded(operation) {
                if (operation !== "emptyTrash") {
                    return
                }
                runtimeService.playSound(popupCoordinator.activeTrashEmptySound, "trash-empty")
                if (trashConfirmationDialog.visible) {
                    trashConfirmationDialog.closeSafely()
                }
                trashIntegration.resetOperationState()
            }

            function onOperationFailed(operation, message) {
                if (operation !== "emptyTrash") {
                    return
                }
                console.warn("Punchi Dock: Emptying the trash failed:", message)
                if (trashConfirmationDialog.visible) {
                    trashConfirmationDialog.closeSafely()
                }
                trashIntegration.resetOperationState()
            }
        }
        // qmllint enable unqualified

        Item {
            id: dockWrapper
            anchors.centerIn: parent
            // This nested representation intentionally reads the owning
            // PlasmoidItem and sibling controllers to follow panel geometry.
            // qmllint disable unqualified
            implicitWidth: root.inPanel
                ? dockGeometry.panelPreferredWidth
                : dockLayout.implicitWidth + dockGeometry.floatingExtraWidth
            implicitHeight: root.inPanel ? dockGeometry.panelPreferredHeight : dockLayout.implicitHeight
                + dockGeometry.floatingExtraHeight
            width: root.inPanel ? parent.width : implicitWidth
            height: root.inPanel ? parent.height : implicitHeight

            TaskPopupAnchorProxy {
                id: stableTaskPopupAnchor
            }

            Component.onCompleted: root.floatingDockAnchor = dockWrapper
            onXChanged: dockGeometry.updateFloatingScreenEdge(dockWrapper)
            onYChanged: dockGeometry.updateFloatingScreenEdge(dockWrapper)
            onWidthChanged: dockGeometry.updateFloatingScreenEdge(dockWrapper)
            onHeightChanged: dockGeometry.updateFloatingScreenEdge(dockWrapper)

            readonly property real dynamicTaskCapacityLength: {
                if (!root.inPanel) {
                    return -1
                }

                const isVertical = dockGeometry.verticalPanel
                if (dockGeometry.panelFillLengthEnabled) {
                    return isVertical ? height : width
                }

                // Fit-content geometry must not feed the dock's own assigned
                // length back into its capacity. The available screen axis is
                // independent from the preferred size produced by this dock.
                const availableLength = isVertical
                    ? Number(root.availableScreenRect.height || 0)
                    : Number(root.availableScreenRect.width || 0)
                return Number.isFinite(availableLength) && availableLength > 0
                    ? availableLength : -1
            }
            readonly property int dynamicTaskSlotCapacity: {
                if (dynamicTaskCapacityLength < 0) {
                    return -1
                }

                const isVertical = dockGeometry.verticalPanel
                const totalPadding = isVertical
                    ? (dockGeometry.dockBackgroundVerticalPadding * 2)
                    : (dockGeometry.dockBackgroundHorizontalPadding * 2)
                const innerLength = Math.max(0,
                    dynamicTaskCapacityLength - totalPadding)
                const boundarySpacing = dockItemsController.dockItems.length > 0
                    && taskController.totalDynamicGroups > 0
                    ? dockGeometry.dockSpacing
                    : 0
                const availableLength = Math.max(0, innerLength
                    - dockGeometry.panelFixedContentLength - boundarySpacing)
                const itemExtent = isVertical
                    ? dockGeometry.panelItemHeight
                    : dockGeometry.panelItemWidth
                return Math.max(0, Math.floor(
                    (availableLength + dockGeometry.dockSpacing)
                    / (itemExtent + dockGeometry.dockSpacing)))
            }

            Binding {
                target: root
                property: "panelDynamicGroupCapacity"
                value: dockWrapper.dynamicTaskSlotCapacity
                restoreMode: Binding.RestoreBindingOrValue
            }
            readonly property int recentSlotCapacity: {
                if (dynamicTaskCapacityLength < 0) { return -1 }
                const isVertical = dockGeometry.verticalPanel
                const padding = isVertical ? dockGeometry.dockBackgroundVerticalPadding * 2
                    : dockGeometry.dockBackgroundHorizontalPadding * 2
                const remaining = dynamicTaskCapacityLength - padding
                    - dockGeometry.panelBaseCompactContentLength
                const itemExtent = isVertical ? dockGeometry.panelItemHeight : dockGeometry.panelItemWidth
                const slots = Math.max(0, Math.floor((remaining + dockGeometry.dockSpacing)
                    / (itemExtent + dockGeometry.dockSpacing)))
                return dockConfig.recentApplicationsMode === "container"
                    ? (slots > 0 ? dockConfig.recentApplicationsCount : 0) : slots
            }
            Binding {
                target: root
                property: "recentApplicationCapacity"
                value: dockWrapper.recentSlotCapacity
                restoreMode: Binding.RestoreBindingOrValue
            }
            // qmllint enable unqualified

            WindowIntersectionController {
                id: windowIntersectionController
                targetItem: dockWrapper
                monitoringEnabled: !root.inPanel
                    && mainContainer.visible
                    && themeIntegration.adaptiveTransparencyEnabled
                screenGeometry: {
                    const containment = Plasmoid.containment
                    return containment && containment.screenGeometry
                        ? containment.screenGeometry
                        : Qt.rect(0, 0, 0, 0)
                }
            }

            PanelFlatThemeBackground {
                id: panelFlatBackground
                objectName: "panelFlatThemeBackground"
                panelWindow: root.Window.window
                requested: root.inPanel && mainContainer.visible
                    && (root.audioSpectrumReplacesPanelBackground
                        || (dockConfig.customDockThemeActive
                            && dockThemeRepository.theme.renderer === "flat"))
                theme: dockThemeRepository.theme
                dockVertical: dockGeometry.verticalPanel
                contentReference: dockLayout
                restingPadding: dockBackground.customThemeVisualVerticalPadding
                backgroundVisible: dockConfig.customDockThemeActive
                    && dockThemeRepository.theme.renderer === "flat"
                    && !root.audioSpectrumReplacesPanelBackground
                spectrumVisible: root.audioSpectrumReplacesPanelBackground
                spectrumActive: audioSpectrumController.active
                spectrumLevels: audioSpectrumController.levels
                spectrumIntensity: dockConfig.audioSpectrumIntensity
                spectrumUsePlasmaTheme: dockConfig.audioSpectrumUsePlasmaTheme
                spectrumBarCount: dockConfig.audioSpectrumBarCount
                spectrumOriginEdge: dockGeometry.spectrumOriginEdge
                spectrumBarStyle: dockConfig.audioSpectrumStyle
                spectrumFlowDirection: dockConfig.audioSpectrumFlow
            }

            DockBackground {
                id: dockBackground
                anchors.fill: (!root.inPanel || !dockConfig.customDockThemeActive) ? parent : undefined

                readonly property var activeShadow: dockConfig.customDockThemeActive
                    && dockThemeRepository.theme && dockThemeRepository.theme.shadow
                    ? dockThemeRepository.theme.shadow : ({})
                readonly property real shadowSize: Number(activeShadow.size || 0)
                readonly property real shadowXOffset: Number(activeShadow.xOffset || 0)
                readonly property real shadowYOffset: Number(activeShadow.yOffset || 0)
                readonly property real shadowLeftReserve: shadowSize + Math.max(0, -shadowXOffset)
                readonly property real shadowRightReserve: shadowSize + Math.max(0, shadowXOffset)
                readonly property real shadowTopReserve: shadowSize + Math.max(0, -shadowYOffset)
                readonly property real shadowBottomReserve: shadowSize + Math.max(0, shadowYOffset)
                readonly property real customThemeVisualVerticalPadding: Math.max(2, Math.round(Kirigami.Units.smallSpacing * 0.5))
                readonly property real panelHoverExpansion: {
                    if (!root.inPanel || dockGeometry.panelFillLengthEnabled) {
                        return 0
                    }
                    return Math.round(dockLayout.hoverZoomProgress * (Kirigami.Units.gridUnit + Kirigami.Units.smallSpacing))
                }

                x: {
                    if (!root.inPanel || !dockConfig.customDockThemeActive) {
                        return 0
                    }
                    if (dockGeometry.verticalPanel) {
                        return dockLayout.x - customThemeVisualVerticalPadding - shadowLeftReserve
                    }
                    return -Math.round(panelHoverExpansion / 2)
                }
                y: {
                    if (!root.inPanel || !dockConfig.customDockThemeActive) {
                        return 0
                    }
                    if (dockGeometry.verticalPanel) {
                        return -Math.round(panelHoverExpansion / 2)
                    }
                    return dockLayout.y - customThemeVisualVerticalPadding - shadowTopReserve
                }
                width: {
                    if (!root.inPanel || !dockConfig.customDockThemeActive) {
                        return parent ? parent.width : 0
                    }
                    if (dockGeometry.verticalPanel) {
                        return dockLayout.width + (customThemeVisualVerticalPadding * 2) + shadowLeftReserve + shadowRightReserve
                    }
                    return (parent ? parent.width : 0) + panelHoverExpansion
                }
                height: {
                    if (!root.inPanel || !dockConfig.customDockThemeActive) {
                        return parent ? parent.height : 0
                    }
                    if (dockGeometry.verticalPanel) {
                        return (parent ? parent.height : 0) + panelHoverExpansion
                    }
                    return dockLayout.height + (customThemeVisualVerticalPadding * 2) + shadowTopReserve + shadowBottomReserve
                }

                preferOpaque: !!(Plasmoid.containmentDisplayHints
                    & PlasmaCore.Types.ContainmentPrefersOpaqueBackground)
                    || windowIntersectionController.touchingWindow
                // qmllint disable unqualified
                spectrumActive: !root.inPanel && audioSpectrumController.active
                spectrumLevels: audioSpectrumController.levels
                spectrumIntensity: dockConfig.audioSpectrumIntensity
                spectrumUsePlasmaTheme: dockConfig.audioSpectrumUsePlasmaTheme
                spectrumBarCount: dockConfig.audioSpectrumBarCount
                spectrumVertical: dockGeometry.verticalPanel
                dockVertical: dockGeometry.verticalPanel
                spectrumOriginEdge: dockGeometry.verticalPanel ? dockGeometry.spectrumOriginEdge
                    : (dockConfig.audioSpectrumOrigin === "top" ? Qt.TopEdge : Qt.BottomEdge)
                spectrumEdgeInset: dockGeometry.verticalPanel
                    ? dockGeometry.floatingExtraWidth / 2
                    : dockGeometry.floatingExtraHeight / 2
                spectrumBarStyle: dockConfig.audioSpectrumStyle
                spectrumFlowDirection: dockConfig.audioSpectrumFlow
                plasmaBackgroundVisible: !dockConfig.audioSpectrumConfigured
                    || dockConfig.audioSpectrumBackgroundMode === "plasma"
                customThemeEnabled: dockConfig.customDockThemeActive
                customTheme: dockThemeRepository.theme
                inPanel: root.inPanel
                panelLocation: dockGeometry.effectivePanelLocation
                // qmllint enable unqualified
                visible: (!root.inPanel || dockConfig.customDockThemeActive)
                    && !panelFlatBackground.aligned
            }

            // qmllint disable unqualified
            Item {
                id: panelSpectrumViewport

                readonly property real panelCrossAxisExtent: {
                    const extent = Number(dockGeometry.verticalPanel ? root.width : root.height)
                    return extent > 0
                        ? extent
                        : (dockGeometry.verticalPanel ? dockLayout.width : dockLayout.height)
                }

                // The applet allocation excludes Plasma's adaptive floating margin.
                x: dockGeometry.verticalPanel
                    ? Math.round((parent.width - width) / 2)
                    : dockLayout.x
                y: dockGeometry.verticalPanel
                    ? dockLayout.y
                    : Math.round((parent.height - height) / 2)
                width: dockGeometry.verticalPanel
                    ? Math.min(dockLayout.width, panelCrossAxisExtent)
                    : (dockGeometry.panelFillLengthEnabled
                        ? Math.max(0, parent.width - x
                            - dockGeometry.dockBackgroundHorizontalPadding)
                        : dockLayout.width)
                height: dockGeometry.verticalPanel
                    ? (dockGeometry.panelFillLengthEnabled
                        ? Math.max(0, parent.height - y
                            - dockGeometry.dockBackgroundVerticalPadding)
                        : dockLayout.height)
                    : Math.min(dockLayout.height, panelCrossAxisExtent)
                clip: true
                visible: root.inPanel && !panelFlatBackground.spectrumHosted

                AudioSpectrumLayer {
                    anchors.fill: parent
                    active: root.inPanel && audioSpectrumController.active
                    levels: audioSpectrumController.levels
                    intensity: dockConfig.audioSpectrumIntensity
                    usePlasmaTheme: dockConfig.audioSpectrumUsePlasmaTheme
                    barCount: dockConfig.audioSpectrumBarCount
                    barStyle: dockConfig.audioSpectrumStyle
                    flowDirection: dockConfig.audioSpectrumFlow
                    vertical: dockGeometry.verticalPanel
                    originEdge: dockGeometry.spectrumOriginEdge
                }
            }
            // qmllint enable unqualified

            GridLayout {
                id: dockLayout
                readonly property DockClickCollision clickCollision: DockClickCollision {
                    layoutItem: dockLayout
                    verticalPanel: dockGeometry.verticalPanel // qmllint disable unqualified
                    motionSpeedPercent: dockConfig.dockMotionSpeedPercent // qmllint disable unqualified
                    enabled: dockConfig.dockClickEffect === "collision" // qmllint disable unqualified
                        && !dockLayout.persistentDragActive
                }
                Binding {
                    target: dockGeometry // qmllint disable unqualified
                    property: "panelHoverAnimation"
                    value: dockLayout.effectiveHoverAnimationMode
                }
                Binding {
                    target: dockGeometry // qmllint disable unqualified
                    property: "panelIconGeometries"
                    value: {
                        // Mapping alone does not subscribe to ancestor geometry changes.
                        let geometryState = 0
                        for (let item = dockLayout; item; item = item.parent) {
                            geometryState += item.x + item.y + item.width + item.height
                                + item.scale + item.rotation + item.transformOrigin
                        }
                        const result = []
                        if (!Number.isFinite(geometryState)) {
                            return result
                        }
                        for (const child of dockLayout.children) {
                            if (!(child instanceof DockItem)) {
                                continue
                            }
                            const delegate = child as DockItem
                            if (delegate.mediaItem || delegate.separatorItem || delegate.spacerItem) {
                                continue
                            }
                            const delegateState = delegate.x + delegate.y + delegate.width
                                + delegate.height + delegate.scale + delegate.rotation
                                + delegate.transformOrigin
                            if (!Number.isFinite(delegateState)) {
                                continue
                            }
                            const size = delegate.iconSize
                            // Measure the resting icon box, before its own zoom/translation.
                            result.push(delegate.mapToItem(null, Qt.rect(
                                (delegate.width - size) / 2,
                                (delegate.visualAreaHeight - size) / 2, size, size)))
                        }
                        return result
                    }
                }
                // Auto-hide must not interrupt a move gesture; the root keeps
                // the panel visible until the gesture settles.
                readonly property bool pointerGestureActive:
                    persistentMoveModeActive || persistentDragActive
                onPointerGestureActiveChanged:
                    root.panelGestureActive = pointerGestureActive
                Component.onCompleted:
                    root.panelGestureActive = pointerGestureActive
                Component.onDestruction: root.panelGestureActive = false
                z: 10
                flow: dockGeometry.verticalPanel ? GridLayout.TopToBottom : GridLayout.LeftToRight
                columns: dockGeometry.verticalPanel ? 1 : -1
                rows: dockGeometry.verticalPanel ? -1 : 1
                rowSpacing: dockGeometry.dockSpacing
                columnSpacing: dockGeometry.dockSpacing
                x: {
                    if (!root.inPanel) {
                        return Math.round((parent.width - width) / 2)
                    }
                    if (dockGeometry.verticalPanel) {
                        // Plasma already recenters the containment while an
                        // adaptive panel moves between floating and attached.
                        // Preserve a centered overflow when Wave needs more
                        // width than the lateral panel can allocate.
                        return Math.round((parent.width - width) / 2)
                    }
                    if (dockGeometry.configuredPanelAlignmentMode === "center") {
                        return Math.round((parent.width - width) / 2)
                    }
                    if (dockGeometry.configuredPanelAlignmentMode === "end") {
                        return parent.width - width
                            - dockGeometry.dockBackgroundHorizontalPadding
                    }
                    return dockGeometry.dockBackgroundHorizontalPadding
                }
                y: {
                    if (!root.inPanel) {
                        return Math.round((parent.height - height) / 2)
                    }
                    if (!dockGeometry.verticalPanel) {
                        if (dockConfig.customDockThemeActive) {
                            if (dockGeometry.panelLocation === PlasmaCore.Types.TopEdge) {
                                return Kirigami.Units.smallSpacing
                            }
                            return parent ? Math.max(0, parent.height - height - Kirigami.Units.smallSpacing) : 0
                        }
                        return Math.round((parent.height - height) / 2)
                    }
                    if (dockGeometry.configuredPanelAlignmentMode === "center") {
                        return Math.round((parent.height - height) / 2)
                    }
                    if (dockGeometry.configuredPanelAlignmentMode === "end") {
                        return parent.height - height
                            - dockGeometry.dockBackgroundVerticalPadding
                    }
                    return dockGeometry.dockBackgroundVerticalPadding
                }
                
                property int hoveredIndex: -1
                property real mouseOffset: 0.0
                property real pointerPrimaryAxis: -1
                property real lastPointerPrimaryAxis: -1
                readonly property bool wavePointerInsideLayout:
                    dockWaveHover.hovered

                // State used for smooth transitions when entering or leaving the dock.
                property int lastHoveredIndex: -1
                property real lastMouseOffset: 0.0
                property real hoverZoomProgress: hoveredIndex >= 0 ? 1.0 : 0.0
                property bool mediaMorphActive: false
                property bool launcherDropTransitionActive: false
                property int persistentDragSourceIndex: -1
                property int persistentMoveModeIndex: -1
                property int persistentDragTargetIndex: -1
                property string persistentDragExpectedItemText: ""
                property var persistentDragSourceItem: null
                property string persistentDragIconName:
                    "application-x-executable"
                property bool persistentDragMovesDynamicApplications: false
                property bool persistentDragMovesRecentApplications: false
                // Visual-only preview of the final slots. The model still moves
                // once, on drop, so the gap travels as transforms and never
                // reflows the GridLayout while the pointer moves.
                property var persistentDragOffsets: ({})
                property bool persistentDragSettleInstant: false
                property int persistentDragTargetPosition: 0
                property int persistentDragVisibleItemCount: 0
                // Slot that receives the short settle after a successful drop.
                property int persistentDropSettleIndex: -1
                // Only a drop inside the dock may commit a reorder; a desktop
                // copy/link drop also reports MoveAction.
                property bool persistentDropAccepted: false
                readonly property bool persistentDragOffsetMotionEnabled:
                    persistentDragActive && !persistentDragSettleInstant
                // Platform drag threshold, sourced once from QStyleHints.
                readonly property int dragStartDistance:
                    runtimeService.dragStartDistance
                onPersistentDragTargetIndexChanged:
                    dockLayout.updatePersistentDragOffsets()
                onPersistentDragSourceIndexChanged:
                    dockLayout.updatePersistentDragOffsets()

                Timer {
                    id: persistentDropSettleTimer
                    interval: 120
                    repeat: false
                    onTriggered: dockLayout.persistentDropSettleIndex = -1
                }
                readonly property bool persistentDragActive:
                    persistentDragSourceIndex >= 0
                readonly property bool persistentMoveModeActive:
                    persistentMoveModeIndex >= 0
                readonly property string effectiveHoverAnimationMode:
                    persistentDragActive ? "none"
                        : dockConfig.dockHoverAnimation

                Timer {
                    id: persistentDragWatchdogTimer
                    interval: 3000
                    repeat: false
                    onTriggered: {
                        if (dockLayout.persistentDragActive) {
                            dockLayout.cancelPersistentDrag()
                        }
                    }
                }

                function cancelPersistentDrag() {
                    persistentDragWatchdogTimer.stop()
                    const sourceItem = persistentDragSourceItem
                    persistentDragSourceIndex = -1
                    persistentDragTargetIndex = -1
                    persistentDragExpectedItemText = ""
                    persistentDragSourceItem = null
                    persistentDragIconName = "application-x-executable"
                    persistentDragMovesDynamicApplications = false
                    persistentDragMovesRecentApplications = false
                    persistentDropAccepted = false
                    persistentMoveModeIndex = -1
                    hoveredIndex = -1
                    lastHoveredIndex = -1
                    mouseOffset = 0.0
                    lastMouseOffset = 0.0
                    pointerPrimaryAxis = -1
                    lastPointerPrimaryAxis = -1
                    if (sourceItem
                            && sourceItem.releasePersistentReorderInteraction) {
                        sourceItem.releasePersistentReorderInteraction()
                    }
                    dockLayout.forceActiveFocus(Qt.OtherFocusReason)
                }

                function desktopFileUrlFor(item) {
                    if (!item || item.type !== "app") {
                        return ""
                    }
                    return systemDiscovery.desktopFileUrl(
                        String(item.storageId || ""),
                        String(item.command || ""))
                }

                function persistentDragOffsetFor(visualIndex) {
                    return Number(persistentDragOffsets[Number(visualIndex)] || 0)
                }

                function persistentDragDelegateAt(modelIndex) {
                    const index = Number(modelIndex)
                    if (!Number.isInteger(index) || index < 0) {
                        return null
                    }
                    if (index === root.recentApplicationsMarkerIndex) {
                        return root.recentContainerVisible
                            ? recentContainer : recentApplicationsRepeater.itemAt(0)
                    }
                    return persistentDockItemsRepeater.itemAt(index)
                }

                // Every delegate between the source and its target slides one
                // source slot towards the source; the source travels the widths
                // it crosses. That is exactly the layout the model will produce
                // on drop, so the commit needs no second animation.
                function updatePersistentDragOffsets() {
                    const offsets = ({})
                    persistentDragTargetPosition = 0
                    persistentDragVisibleItemCount = 0
                    if (!persistentDragActive) {
                        persistentDragOffsets = offsets
                        return
                    }
                    let visibleCount = 0
                    for (const child of dockLayout.children) {
                        if (child && child.itemIndex !== undefined
                                && child.itemIndex >= 0 && child.visible) {
                            ++visibleCount
                        }
                    }
                    persistentDragVisibleItemCount = visibleCount

                    const sourceItem = persistentDragSourceItem
                    const targetItem = dockLayout.persistentDragDelegateAt(
                        persistentDragTargetIndex)
                    const sourceVisual = sourceItem
                        ? Number(sourceItem.itemIndex) : -1
                    const targetVisual = targetItem
                        ? Number(targetItem.itemIndex) : -1
                    if (!sourceItem || !targetItem
                            || !Number.isFinite(sourceVisual)
                            || !Number.isFinite(targetVisual)
                            || sourceVisual < 0 || targetVisual < 0) {
                        persistentDragOffsets = offsets
                        return
                    }
                    persistentDragTargetPosition = targetVisual + 1
                    if (sourceVisual === targetVisual) {
                        persistentDragOffsets = offsets
                        return
                    }

                    const vertical = dockGeometry.verticalPanel
                    const spacing = Math.max(0, Number(vertical
                        ? dockLayout.rowSpacing
                        : dockLayout.columnSpacing) || 0)
                    const sourceExtent
                        = (vertical ? sourceItem.height : sourceItem.width) + spacing
                    const forward = targetVisual > sourceVisual
                    let travelled = 0
                    for (const child of dockLayout.children) {
                        if (!child || child === sourceItem || !child.visible
                                || child.itemIndex === undefined
                                || child.itemIndex < 0) {
                            continue
                        }
                        const visualIndex = Number(child.itemIndex)
                        const crosses = forward
                            ? visualIndex > sourceVisual
                                && visualIndex <= targetVisual
                            : visualIndex >= targetVisual
                                && visualIndex < sourceVisual
                        if (!crosses) {
                            continue
                        }
                        offsets[visualIndex] = forward
                            ? -sourceExtent : sourceExtent
                        travelled += (vertical ? child.height : child.width)
                            + spacing
                    }
                    offsets[sourceVisual] = forward ? travelled : -travelled
                    // Reassign so every delegate binding re-evaluates once.
                    persistentDragOffsets = offsets
                }

                function enterDynamicApplicationsMoveMode() {
                    const index = root.dynamicApplicationsMarkerIndex
                    const items = dockItemsController.dockItems || []
                    if (!Number.isInteger(index) || index < 0
                            || index >= items.length || !items[index]
                            || items[index].type !== "dynamic-applications") {
                        return false
                    }
                    popupCoordinator.closeAllPopups(null)
                    persistentMoveModeIndex = index
                    Qt.callLater(function() {
                        const handle = persistentDockItemsRepeater.itemAt(index)
                        if (handle && handle.focusItem) {
                            handle.focusItem()
                        }
                    })
                    return true
                }

                function beginPersistentDrag(sourceIndex, sourceItem) {
                    const index = Number(sourceIndex)
                    const items = dockItemsController.dockItems || []
                    if (persistentDragActive || !sourceItem
                            || !Number.isInteger(index)
                            || index < 0 || index >= items.length
                            || !items[index]
                            || items[index].type === "media") {
                        return false
                    }
                    if (!root.inPanel
                            && !dockConfig.floatingItemDragReorderingEnabled
                            && persistentMoveModeIndex !== index) {
                        return false
                    }
                    popupCoordinator.closeAllPopups(null)
                    hoveredIndex = -1
                    lastHoveredIndex = -1
                    mouseOffset = 0.0
                    lastMouseOffset = 0.0
                    pointerPrimaryAxis = -1
                    lastPointerPrimaryAxis = -1
                    persistentDragSourceIndex = index
                    persistentDragTargetIndex = index
                    persistentDragExpectedItemText
                        = dockItemsController.canonicalJsonText(items[index])
                    persistentDragSourceItem = sourceItem
                    persistentDragIconName
                        = root.dockItemReorderIconName(items[index])
                    persistentDragMovesDynamicApplications
                        = items[index].type === "dynamic-applications"
                    persistentDragMovesRecentApplications
                        = items[index].type === "recent-applications"
                    persistentDropAccepted = false
                    persistentDragWatchdogTimer.restart()
                    dockLayout.updatePersistentDragOffsets()
                    return persistentDragExpectedItemText.length > 0
                }


                function updatePersistentDrag(sourceItem, x, y) {
                    if (!persistentDragActive
                            || sourceItem !== persistentDragSourceItem) {
                        return
                    }
                    dockLayout.updatePersistentDragAt(
                        sourceItem.mapToItem(dockLayout, x, y))
                }

                // The drag session reports positions in this area, which covers
                // dockLayout, so no source-item mapping is needed.
                function updatePersistentDragFromDock(x, y) {
                    if (!persistentDragActive) {
                        return
                    }
                    dockLayout.updatePersistentDragAt(Qt.point(x, y))
                }

                function updatePersistentDragAt(point) {
                    if (!persistentDragActive) {
                        return
                    }
                    persistentDragWatchdogTimer.restart()
                    const primaryPosition = dockGeometry.verticalPanel
                        ? point.y : point.x
                    const itemCount = persistentDockItemsRepeater.count
                    let beforeIndex = itemCount
                    for (let index = 0; index < itemCount; index++) {
                        if (index === persistentDragSourceIndex) {
                            continue
                        }
                        let candidate = persistentDockItemsRepeater.itemAt(index)
                        if (index === root.recentApplicationsMarkerIndex) {
                            candidate = root.recentContainerVisible ? recentContainer
                                : recentApplicationsRepeater.itemAt(0)
                            if (!candidate || !candidate.visible) { continue }
                        }
                        if (!candidate) {
                            continue
                        }
                        const candidateCenter = dockGeometry.verticalPanel
                            ? candidate.y + candidate.height / 2
                            : candidate.x + candidate.width / 2
                        if (primaryPosition < candidateCenter) {
                            beforeIndex = index
                            break
                        }
                    }
                    if (beforeIndex >= itemCount) {
                        persistentDragTargetIndex = itemCount - 1
                    } else if (beforeIndex > persistentDragSourceIndex) {
                        persistentDragTargetIndex = beforeIndex - 1
                    } else {
                        persistentDragTargetIndex = beforeIndex
                    }
                }

                function finishPersistentDrag() {
                    if (!persistentDragActive) {
                        return
                    }
                    persistentDragWatchdogTimer.stop()
                    const sourceIndex = persistentDragSourceIndex
                    const targetIndex = persistentDragTargetIndex
                    const expectedItemText = persistentDragExpectedItemText
                    // The offsets already hold every delegate in the slot the
                    // model is about to produce, so the commit must not animate
                    // positions a second time.
                    persistentDragSettleInstant = true
                    cancelPersistentDrag()
                    const moved = dockItemsController.movePersistentItem(
                        sourceIndex, targetIndex, expectedItemText)
                    Qt.callLater(function() {
                        dockLayout.persistentDragSettleInstant = false
                    })
                    if (!moved) {
                        console.warn("Punchi Dock: Persistent item reorder was canceled because the configuration changed or could not be saved.")
                        return
                    }
                    if (targetIndex !== sourceIndex) {
                        dockLayout.persistentDropSettleIndex = targetIndex
                        persistentDropSettleTimer.restart()
                    }
                }

                function movePersistentItemFromKeyboard(modelIndex, delta) {
                    const sourceIndex = Number(modelIndex)
                    const targetIndex = sourceIndex + Number(delta)
                    const items = dockItemsController.dockItems || []
                    if (!Number.isInteger(sourceIndex)
                            || !Number.isInteger(targetIndex)
                            || sourceIndex < 0 || sourceIndex >= items.length
                            || targetIndex < 0 || targetIndex >= items.length
                            || !items[sourceIndex]) {
                        return
                    }
                    const expectedItemText
                        = dockItemsController.canonicalJsonText(items[sourceIndex])
                    if (dockItemsController.movePersistentItem(
                            sourceIndex, targetIndex, expectedItemText)
                            && persistentMoveModeIndex === sourceIndex) {
                        persistentMoveModeIndex = targetIndex
                        Qt.callLater(function() {
                            const handle = persistentDockItemsRepeater.itemAt(targetIndex)
                            if (handle && handle.focusItem) {
                                handle.focusItem()
                            }
                        })
                    }
                }

                Connections {
                    target: dockItemsController

                    function onConfigurationChanged() {
                        if (dockLayout.persistentDragActive) {
                            dockLayout.cancelPersistentDrag()
                        }
                    }
                }

                Connections {
                    target: dockConfig

                    function onFloatingItemDragReorderingEnabledChanged() {
                        if (!root.inPanel
                                && !dockConfig.floatingItemDragReorderingEnabled
                                && dockLayout.persistentDragActive) {
                            dockLayout.cancelPersistentDrag()
                        }
                    }
                }

                Connections {
                    target: root

                    function onInPanelChanged() {
                        if (!root.inPanel
                                && !dockConfig.floatingItemDragReorderingEnabled
                                && dockLayout.persistentDragActive) {
                            dockLayout.cancelPersistentDrag()
                        }
                    }
                }

                HoverHandler {
                    id: dockWaveHover
                    // qmllint disable unqualified
                    enabled:
                        dockConfig.dockHoverAnimation === "wave"
                        && !dockLayout.persistentDragActive
                    // qmllint enable unqualified
                    readonly property point trackedPosition: point.position

                    function updateWavePointer() {
                        if (!hovered) {
                            return
                        }
                        const position = dockLayout.flow === GridLayout.TopToBottom
                            ? trackedPosition.y : trackedPosition.x
                        if (!Number.isFinite(position)) {
                            return
                        }
                        dockLayout.pointerPrimaryAxis = position
                        dockLayout.lastPointerPrimaryAxis = position
                    }

                    onTrackedPositionChanged: updateWavePointer()
                    onHoveredChanged: {
                        if (hovered) {
                            updateWavePointer()
                            return
                        }
                        dockLayout.hoveredIndex = -1
                        dockLayout.mouseOffset = 0.0
                    }
                }

                function beginMediaMorph(transitionDuration) {
                    mediaMorphActive = true
                    mediaMorphTimer.interval = Math.max(1, Number(transitionDuration) || 220)
                    mediaMorphTimer.restart()
                }

                Timer {
                    id: mediaMorphTimer
                    interval: 220
                    repeat: false
                    onTriggered: dockLayout.mediaMorphActive = false
                }

                onHoveredIndexChanged: {
                    if (hoveredIndex >= 0) {
                        lastHoveredIndex = hoveredIndex
                    }
                }
                onMouseOffsetChanged: {
                    if (hoveredIndex >= 0) {
                        lastMouseOffset = mouseOffset
                    }
                }

                Behavior on hoverZoomProgress {
                    enabled: Kirigami.Units.longDuration > 0
                    NumberAnimation {
                        duration: dockLayout.hoveredIndex >= 0
                            ? Math.max(80, Math.round(Kirigami.Units.shortDuration * 1.1))
                            : Math.max(60, Math.round(Kirigami.Units.shortDuration * 0.85))
                        easing.type: dockLayout.hoveredIndex >= 0 ? Easing.OutCubic : Easing.InQuad
                    }
                }

                signal trashUrlsDropped(var urls)
                onTrashUrlsDropped: function(urls) {
                    trashIntegration.trashUrls(urls)
                }

                Repeater {
                    id: persistentDockItemsRepeater
                    model: dockItemsController.dockItems
                    delegate: DockItem {
                        id: dockItemDelegate
                        required property var modelData
                        required property int index
                        layoutController: dockLayout
                        taskPopupCoordinator: popupCoordinator
                        clickCollisionController: dockLayout.clickCollision
                        Layout.column: dockGeometry.verticalPanel
                            ? 0 : root.persistentVisualIndex(dockItemDelegate.index)
                        Layout.row: dockGeometry.verticalPanel
                            ? root.persistentVisualIndex(dockItemDelegate.index) : 0
                        itemIndex: root.persistentVisualIndex(dockItemDelegate.index)
                        persistentModelIndex: dockItemDelegate.index
                        persistentReorderEnabled:
                            dockItemDelegate.modelData.type !== "media"
                        persistentPointerReorderEnabled:
                            dockItemDelegate.persistentReorderEnabled
                            && (dockItemDelegate.persistentMoveHandleVisible
                                || root.inPanel
                                || dockConfig.floatingItemDragReorderingEnabled)
                        persistentMoveHandleVisible:
                            dockItemDelegate.modelData.type
                                === "dynamic-applications"
                            && dockLayout.persistentMoveModeIndex
                                === dockItemDelegate.index
                        persistentDirectReorderEnabled:
                            dockItemDelegate.persistentMoveHandleVisible
                        persistentReorderActive: dockLayout.persistentDragActive
                        persistentReorderSource: dockLayout.persistentDragSourceIndex
                            === dockItemDelegate.index
                        dragLauncherUrl: dockLayout.desktopFileUrlFor(
                            dockItemDelegate.modelData)
                        persistentReorderOffset:
                            dockLayout.persistentDragOffsetFor(
                                dockItemDelegate.itemIndex)
                        persistentReorderOffsetMotionEnabled:
                            dockLayout.persistentDragOffsetMotionEnabled
                        persistentReorderPosition:
                            dockLayout.persistentDragTargetPosition
                        persistentReorderItemCount:
                            dockLayout.persistentDragVisibleItemCount
                        persistentDropSettle:
                            dockLayout.persistentDropSettleIndex >= 0
                            && dockItemDelegate.persistentModelIndex
                                === dockLayout.persistentDropSettleIndex
                        launcherModelInsertionIndex: dockItemDelegate.index
                        hoveredIndex: dockLayout.hoveredIndex
                        inPanel: root.inPanel
                        panelLocation: dockGeometry.effectivePanelLocation
                        iconSize: dockGeometry.effectiveIconSize
                        // The media item's text preference belongs to modelData.
                        // qmllint disable unqualified
                        mediaMainAxisLength: dockGeometry.mediaItemMainAxisLengthForItem(dockItemDelegate.modelData)
                        // qmllint enable unqualified
                        mediaController: dockItemDelegate.modelData.type === "media"
                            ? dockMediaController
                            : null
                        mediaLaunchAvailable: dockItemDelegate.modelData.type === "media"
                            && String(dockItemDelegate.modelData.defaultPlayerStorageId || "").length > 0
                        mediaDefaultPlayerName: dockItemDelegate.modelData.type === "media"
                            ? String(dockItemDelegate.modelData.defaultPlayerName || "")
                            : ""
                        mediaDefaultPlayerIcon: dockItemDelegate.modelData.type === "media"
                            ? String(dockItemDelegate.modelData.defaultPlayerIcon || "")
                            : ""
                        // The delegate model supplies modelData at runtime.
                        // qmllint disable unqualified
                        mediaTextMode: dockItemDelegate.modelData.type === "media"
                            ? String(dockItemDelegate.modelData.mediaTextMode || "automatic")
                            : "automatic"
                        mediaDisplayMode: dockItemDelegate.modelData.type === "media"
                            ? String(dockItemDelegate.modelData.mediaDisplayMode || "normal")
                            : "normal"
                        mediaAutoCollapseDelaySeconds: dockItemDelegate.modelData.type === "media"
                            ? Number(dockItemDelegate.modelData.mediaAutoCollapseDelaySeconds === undefined
                                ? 3 : dockItemDelegate.modelData.mediaAutoCollapseDelaySeconds)
                            : 3
                        dockMotionSpeedPercent: dockConfig.dockMotionSpeedPercent
                        mediaMotionEnabled: dockConfig.menuAnimationStyle !== "none"
                            && dockConfig.dockHoverAnimation !== "none"
                        hoverScaleSetting: dockGeometry.effectivePanelHoverScale
                        hoverAnimationMode:
                            dockLayout.effectiveHoverAnimationMode
                        clickEffect: dockConfig.dockClickEffect
                        windowMinimizeEffect: dockConfig.dockWindowMinimizeEffect
                        taskMinimizedCount: taskState.minimizedCount
                        minimizeReactionRevision: dockItemsController.minimizeReactionRevision
                        minimizeReactionTargetIndex: dockItemsController.minimizeReactionTargetIndex
                        showItemHoverBackground: dockConfig.dockShowItemHoverBackground
                        iconReflectionEnabled: dockConfig.dockIconReflectionsEnabled
                        iconReflectionOpacity: dockConfig.dockIconReflectionOpacity
                        iconReflectionAvailableExtent: dockGeometry.panelReflectionAvailableExtent
                        // qmllint enable unqualified
                        // The delegate is compiled as a nested component by
                        // qmllint; these bindings resolve the owning plasmoid at runtime.
                        // qmllint disable unqualified
                        positionTransitionEnabled: dockItemsController.itemTransitionActive
                        animateEntry: {
                            const appId = taskController.dockItemApplicationId(dockItemDelegate.modelData)
                            const launcherUrl = taskController.dockItemLauncherUrl(dockItemDelegate.modelData)
                            return (dockItemsController.recentlyTransitionedAppId.length > 0
                                    && appId === dockItemsController.recentlyTransitionedAppId)
                                || (dockItemsController.recentlyTransitionedLauncherUrl.length > 0
                                    && launcherUrl === dockItemsController.recentlyTransitionedLauncherUrl)
                        }
                        // qmllint enable unqualified
                        // qmllint disable unqualified
                        showPersistentLabel: dockConfig.dockShowLabels
                        textShadowsEnabled: dockConfig.dockTextShadowsEnabled
                        calendarTextShadowsEnabled: dockItemDelegate.modelData.calendarTextShadowsEnabled !== false
                        labelFontSize: dockConfig.dockLabelFontSize
                        indicatorType: dockConfig.dockIndicatorType
                        indicatorPosition: dockConfig.dockIndicatorPosition
                        indicatorColor: dockConfig.dockIndicatorColor
                        // qmllint disable unqualified
                        indicatorThickness: dockConfig.dockIndicatorThickness
                        indicatorOpacity: dockConfig.dockIndicatorOpacity
                        windowCountBadgeEnabled: dockConfig.windowCountBadgeEnabled
                        windowCountBadgePosition: dockConfig.windowCountBadgePosition
                        windowGroupingEnabled: taskController.groupingEnabled()
                        windowCountEmblemColor: dockConfig.windowCountEmblemColor
                        windowCountEmblemOpacity: dockConfig.windowCountEmblemOpacity
                        windowCountEmblemScale: dockConfig.windowCountEmblemScale
                        middleClickEnabled: dockConfig.middleClickEnabled
                        // qmllint enable unqualified
                        customSeparatorEnabled: dockConfig.customDockSeparatorActive
                        separatorTheme: dockConfig.customDockSeparatorTheme
                        // qmllint enable unqualified
                        
                        // Wave animation state.
                        hoverZoomProgress: dockLayout.hoverZoomProgress
                        lastHoveredIndex: dockLayout.lastHoveredIndex
                        lastMouseOffset: dockLayout.lastMouseOffset
                        readonly property int taskRevision: root.taskVisualRevision
                        readonly property var taskState: {
                            taskRevision
                            return taskController.taskStateForDockItem(dockItemDelegate.modelData)
                        }
                        
                        itemType: dockItemDelegate.modelData.type || "app"
                        visible: dockItemDelegate.modelData.type !== "recent-applications"
                            && !dockItemDelegate.dynamicApplicationsMarkerCollapsed
                        timeTextScale: dockItemDelegate.modelData.timeTextScale === undefined ? (dockItemDelegate.modelData.textScale === undefined ? 1.0 : dockItemDelegate.modelData.textScale) : dockItemDelegate.modelData.timeTextScale
                        dateTextScale: dockItemDelegate.modelData.dateTextScale === undefined ? (dockItemDelegate.modelData.textScale === undefined ? 1.0 : dockItemDelegate.modelData.textScale) : dockItemDelegate.modelData.dateTextScale
                        separatorStyleSetting: dockItemDelegate.modelData.separatorStyle || "line"
                        separatorThicknessSetting: dockItemDelegate.modelData.separatorThickness === undefined ? 2 : dockItemDelegate.modelData.separatorThickness
                        separatorLengthRatioSetting: dockItemDelegate.modelData.separatorLengthRatio === undefined ? 0.72 : dockItemDelegate.modelData.separatorLengthRatio
                        separatorOpacitySetting: dockItemDelegate.modelData.separatorOpacity === undefined ? 0.34 : dockItemDelegate.modelData.separatorOpacity
                        separatorGlowSetting: dockItemDelegate.modelData.separatorGlowEnabled === true
                        separatorAppearanceSourceSetting:
                            ConfigItemsJS.normalizedSeparatorAppearanceSource(
                                dockItemDelegate.modelData)
                        iconName: dockItemDelegate.modelData.type === "trash" && dockItemDelegate.modelData.showState !== false
                            ? (dockItemsController.trashHasItems ? (dockItemDelegate.modelData.fullIcon || "user-trash-full") : (dockItemDelegate.modelData.icon || "user-trash"))
                            : (dockItemDelegate.modelData.icon || "")
                        itemName: dockItemDelegate.modelData.name || ""
                        itemCommand: dockItemDelegate.modelData.command || ""
                        pinnedApplicationLauncher:
                            dockItemDelegate.modelData.type === "app"
                        taskIndicatorCount: taskState.count
                        taskIsActive: taskState.isActive
                        taskDemandsAttention: taskState.demandsAttention
                        // Popup ids belong to the owning full representation.
                        // qmllint disable unqualified
                        suppressTooltip: mainContainer.contextMenuVisible
                            || (taskWindowsDialog.visible && popupCoordinator.taskPopupVisualParent === dockItemDelegate)
                            || (folderPopupDialog.visible
                                && folderPopupDialog.sourceAnchor
                                    === dockItemDelegate.contextMenuAnchorItem)
                            || (calendarPopupDialog.visible && calendarPopupDialog.visualParent === dockItemDelegate)
                            || (notePopupDialog.visible && notePopupDialog.visualParent === dockItemDelegate)
                            || (trashMenuDialog.visible
                                && trashMenuDialog.sourceAnchor
                                    === dockItemDelegate.contextMenuAnchorItem)
                            || (appActionsDialog.visible
                                && appActionsDialog.sourceAnchor
                                    === dockItemDelegate.contextMenuAnchorItem)
                            || (root.punchiMenuDialogInstance && root.punchiMenuDialogInstance.visible && root.punchiMenuAnchorItem === dockItemDelegate)
                            || (root.controlCenterDialogInstance
                                && root.controlCenterDialogInstance.visible
                                && root.controlCenterAnchorItem
                                    === dockItemDelegate)
                        // qmllint enable unqualified
                        supportsContextMenu: dockContextActionsController.itemHasContextMenu(dockItemDelegate.modelData, taskState.rows, "pinned")
                        mediaHoverControlsEnabled: dockConfig.mediaControlsOnHover && taskState.count > 0
                        // qmllint disable unqualified
                        externalDropEnabled: dockItemDelegate.modelData.type === "app"
                            && dockConfig.appDragAndDropEnabled
                        launcherDropEnabled: dockItemDelegate.modelData.type !== "recent-applications"
                        launcherDropValidator: function(urls) {
                            return dockItemsController.validateApplicationLauncherDrop(urls)
                        }
                        launcherContainerDropTarget:
                            dockItemDelegate.modelData.type === "folder"
                        launcherContainerDropEnabled:
                            dockItemDelegate.launcherContainerDropTarget
                            && (dockItemDelegate.modelData.sourceType
                                || "manual") === "manual"
                        externalDropActivationEnabled: taskState.count > 0
                            && !taskState.isActive
                        externalDropActivator: function() {
                            return taskController.activateTaskRowsForExternalDrop(taskState.rows)
                        }
                        // qmllint enable unqualified

                        // The delegate is compiled separately and these handlers
                        // intentionally retain its owning plasmoid and model row.
                        // qmllint disable unqualified
                        Component.onCompleted: {
                            if (dockItemDelegate.modelData.type === "punchimenu") {
                                root.punchiMenuAnchorItem = dockItemDelegate
                            } else if (dockItemDelegate.modelData.type
                                    === "control-center") {
                                root.controlCenterAnchorItem = dockItemDelegate
                            }
                        }
                        Component.onDestruction: {
                            if (root.punchiMenuAnchorItem === dockItemDelegate) {
                                root.punchiMenuAnchorItem = null
                            }
                            if (root.controlCenterAnchorItem
                                    === dockItemDelegate) {
                                root.controlCenterAnchorItem = null
                            }
                        }
                        // qmllint enable unqualified

                        // qmllint disable unqualified
                        TaskDelegateGeometryPublisher {
                            taskModelController: taskController
                            targetItem: dockItemDelegate.taskGeometryItem
                            taskRows: dockItemDelegate.taskState.rows
                            publicationEnabled: taskGeometryOwnership.ownsTaskGeometry
                        }
                        // qmllint enable unqualified
                        
                        onItemClicked: function(cmd) {
                            if (dockItemDelegate.modelData.type === "folder") {
                                popupCoordinator.openFolderPopup(dockItemDelegate.modelData, dockItemDelegate)
                            } else if (dockItemDelegate.modelData.type === "calendar") {
                                popupCoordinator.openCalendarPopup(dockItemDelegate.modelData, dockItemDelegate)
                            } else if (dockItemDelegate.modelData.type === "note") {
                                popupCoordinator.openNotePopup(dockItemDelegate.modelData, dockItemDelegate, dockItemDelegate.index)
                            } else if (dockItemDelegate.modelData.type === "punchimenu") {
                                popupCoordinator.closeAllPopups(null)
                                root.togglePunchiMenu(dockItemDelegate)
                            } else if (dockItemDelegate.modelData.type
                                    === "control-center") {
                                popupCoordinator.closeAllPopups(null)
                                root.toggleControlCenter(dockItemDelegate)
                            } else {
                                const previewRows = taskState.rows || []
                                const activation = function() {
                                    if (popupCoordinator.activateTaskRowsForPreview(
                                            previewRows)) {
                                        return
                                    }
                                    dockItemsController.handleDockItemActivation(
                                        dockItemDelegate.modelData,
                                        dockItemDelegate)
                                }
                                if (popupCoordinator.closeTaskPopupThenActivate(activation)) {
                                    return
                                }
                                popupCoordinator.closeAllPopups(null)
                                activation()
                            }
                        }
                        onMiddleClicked: dockItemsController.handleDockItemMiddleClick(
                            dockItemDelegate.modelData)
                        // qmllint disable unqualified
                        onTaskMinimized: function(minimizedItemIndex) {
                            dockItemsController.triggerMinimizeReaction(minimizedItemIndex)
                        }
                        onExternalUrlsDropped: function(urls, visualParent) {
                            root.handleApplicationUrlsDrop(
                                dockItemDelegate.modelData, taskState.rows,
                                urls, visualParent, popupCoordinator)
                        }
                        onApplicationLauncherDropped: function(urls, insertionIndex) {
                            dockItemsController.pinApplicationLauncherAt(
                                urls, insertionIndex)
                        }
                        onApplicationLauncherContainerDropped: function(
                                urls, visualParent) {
                            root.handleContainerApplicationLauncherDrop(
                                urls, dockItemDelegate.index,
                                dockItemsController.canonicalJsonText(
                                    dockItemDelegate.modelData), visualParent,
                                popupCoordinator)
                        }
                        onPersistentReorderPressStarted: {
                            popupCoordinator.cancelTaskPopupForPointerReorder()
                        }
                        onPersistentReorderStarted: function(modelIndex, visualParent) {
                            dockLayout.beginPersistentDrag(modelIndex, visualParent)
                        }
                        onPersistentReorderMoved: function(x, y) {
                            dockLayout.updatePersistentDrag(dockItemDelegate, x, y)
                        }
                        onPersistentReorderFinished: dockLayout.finishPersistentDrag()
                        onPersistentReorderCanceled: dockLayout.cancelPersistentDrag()
                        onPersistentMoveModeCanceled: dockLayout.cancelPersistentDrag()
                        onPersistentKeyboardMoveRequested: function(modelIndex, delta) {
                            dockLayout.movePersistentItemFromKeyboard(modelIndex, delta)
                        }
                        onMediaLaunchRequested: {
                            root.launchConfiguredMediaPlayer(dockItemDelegate.modelData, false)
                        }
                        onMediaPlaybackLaunchRequested: {
                            root.launchConfiguredMediaPlayer(dockItemDelegate.modelData, true)
                        }
                        onMediaExpansionChanged: function(expanded, transitionDuration) {
                            root.mediaItemExpanded = expanded
                            dockLayout.beginMediaMorph(transitionDuration)
                        }
                        // qmllint enable unqualified
                        onContextMenuRequested: function(visualParent, keyboardInvoked) {
                            if (dockItemDelegate.modelData.type === "trash") {
                                popupCoordinator.openTrashMenu(dockItemDelegate.modelData, visualParent, keyboardInvoked)
                            } else if (dockContextActionsController.itemHasContextMenu(dockItemDelegate.modelData, taskState.rows, "pinned")) {
                                popupCoordinator.openAppContextMenu(dockItemDelegate.modelData, visualParent,
                                    taskState.rows, "pinned", dockItemDelegate.index)
                            }
                        }
                        onHoverEntered: function(visualParent) {
                            if (dockItemDelegate.suppressTaskPreviewUntilHoverExit) {
                                return
                            }
                            if ((dockConfig.mediaControlsOnHover || dockConfig.windowPreviewStyle !== "none")
                                    && taskState.count > 0) {
                                popupCoordinator.scheduleTaskWindowsPopup(dockItemDelegate.modelData.name || "",
                                    taskState.rows, visualParent, false,
                                    dockConfig.windowPreviewStyle !== "none")
                            }
                        }
                        onMediaControlsRequested: function(visualParent) {
                            popupCoordinator.scheduleTaskWindowsPopup(dockItemDelegate.modelData.name || "",
                                taskState.rows, visualParent, true, false)
                        }
                        onHoverExited: function(visualParent) {
                            popupCoordinator.cancelPendingTaskWindowsPopup(visualParent)
                        }
                    }
                }

                Repeater {
                    model: root.visibleTaskRows
                    delegate: DockItem {
                        id: taskDockItemDelegate
                        layoutController: dockLayout
                        taskPopupCoordinator: popupCoordinator
                        clickCollisionController: dockLayout.clickCollision
                        required property var modelData
                        required property int index
                        readonly property int taskRevision: root.taskVisualRevision
                        readonly property var taskData: {
                            taskRevision
                            return taskController.taskDataForEntry(modelData)
                        }

                        Component.onCompleted:
                            popupCoordinator.scheduleDynamicTaskPopupOwnerRestore(
                                taskDockItemDelegate, taskData.rows)

                        Layout.column: dockGeometry.verticalPanel
                            ? 0 : root.dynamicVisualIndex(taskDockItemDelegate.index)
                        Layout.row: dockGeometry.verticalPanel
                            ? root.dynamicVisualIndex(taskDockItemDelegate.index) : 0
                        itemIndex: root.dynamicVisualIndex(taskDockItemDelegate.index)
                        launcherModelInsertionIndex:
                            root.dynamicLauncherInsertionIndex()
                        hoveredIndex: dockLayout.hoveredIndex
                        inPanel: root.inPanel
                        panelLocation: dockGeometry.effectivePanelLocation
                        iconSize: dockGeometry.effectiveIconSize
                        hoverScaleSetting: dockGeometry.effectivePanelHoverScale
                        // qmllint disable unqualified
                        hoverAnimationMode:
                            dockLayout.effectiveHoverAnimationMode
                        persistentReorderActive:
                            dockLayout.persistentDragActive
                        persistentReorderGroupMember:
                            dockLayout.persistentDragMovesDynamicApplications
                        persistentReorderOffset:
                            dockLayout.persistentDragOffsetFor(
                                taskDockItemDelegate.itemIndex)
                        persistentReorderOffsetMotionEnabled:
                            dockLayout.persistentDragOffsetMotionEnabled
                        // qmllint enable unqualified
                        dockMotionSpeedPercent: dockConfig.dockMotionSpeedPercent
                        clickEffect: dockConfig.dockClickEffect
                        // qmllint disable unqualified
                        windowMinimizeEffect: dockConfig.dockWindowMinimizeEffect
                        taskMinimizedCount: taskData.minimizedCount
                        minimizeReactionRevision: dockItemsController.minimizeReactionRevision
                        minimizeReactionTargetIndex: dockItemsController.minimizeReactionTargetIndex
                        showItemHoverBackground: dockConfig.dockShowItemHoverBackground
                        iconReflectionEnabled: dockConfig.dockIconReflectionsEnabled
                        iconReflectionOpacity: dockConfig.dockIconReflectionOpacity
                        iconReflectionAvailableExtent: dockGeometry.panelReflectionAvailableExtent
                        // qmllint enable unqualified
                        // qmllint disable unqualified
                        positionTransitionEnabled: dockItemsController.itemTransitionActive
                        taskPopupTracksVisualArea: true
                        animateEntry: {
                            const appIds = modelData.appIds instanceof Array
                                ? modelData.appIds
                                : [String(modelData.appId || "")]
                            const launcherUrls = modelData.launcherUrls instanceof Array
                                ? modelData.launcherUrls
                                : [String(modelData.launcherUrl || "")]
                            return (dockItemsController.recentlyTransitionedAppId.length > 0
                                    && appIds.indexOf(dockItemsController.recentlyTransitionedAppId) >= 0)
                                || (dockItemsController.recentlyTransitionedLauncherUrl.length > 0
                                    && launcherUrls.indexOf(dockItemsController.recentlyTransitionedLauncherUrl) >= 0)
                        }
                        // qmllint enable unqualified
                        // qmllint disable unqualified
                        showPersistentLabel: dockConfig.dockShowLabels
                        textShadowsEnabled: dockConfig.dockTextShadowsEnabled
                        labelFontSize: dockConfig.dockLabelFontSize
                        indicatorType: dockConfig.dockIndicatorType
                        indicatorPosition: dockConfig.dockIndicatorPosition
                        indicatorColor: dockConfig.dockIndicatorColor
                        // qmllint disable unqualified
                        indicatorThickness: dockConfig.dockIndicatorThickness
                        indicatorOpacity: dockConfig.dockIndicatorOpacity
                        windowCountBadgeEnabled: dockConfig.windowCountBadgeEnabled
                        windowCountBadgePosition: dockConfig.windowCountBadgePosition
                        windowGroupingEnabled: taskController.groupingEnabled()
                        windowCountEmblemColor: dockConfig.windowCountEmblemColor
                        windowCountEmblemOpacity: dockConfig.windowCountEmblemOpacity
                        windowCountEmblemScale: dockConfig.windowCountEmblemScale
                        middleClickEnabled: dockConfig.middleClickEnabled
                        // qmllint enable unqualified
                        hoverZoomProgress: dockLayout.hoverZoomProgress
                        lastHoveredIndex: dockLayout.lastHoveredIndex
                        lastMouseOffset: dockLayout.lastMouseOffset

                        itemType: "app"
                        iconName: taskData.icon
                        itemName: taskData.name
                        taskIndicatorCount: taskData.count
                        taskIsActive: taskData.active
                        taskDemandsAttention: taskData.demandsAttention
                        // Popup ids belong to the owning full representation.
                        // qmllint disable unqualified
                        suppressTooltip: mainContainer.contextMenuVisible
                            || (taskWindowsDialog.visible && popupCoordinator.taskPopupVisualParent === taskDockItemDelegate)
                            || (folderPopupDialog.visible
                                && folderPopupDialog.sourceAnchor
                                    === taskDockItemDelegate.contextMenuAnchorItem)
                            || (calendarPopupDialog.visible && calendarPopupDialog.visualParent === taskDockItemDelegate)
                            || (notePopupDialog.visible && notePopupDialog.visualParent === taskDockItemDelegate)
                            || (trashMenuDialog.visible
                                && trashMenuDialog.sourceAnchor
                                    === taskDockItemDelegate.contextMenuAnchorItem)
                            || (appActionsDialog.visible
                                && appActionsDialog.sourceAnchor
                                    === taskDockItemDelegate.contextMenuAnchorItem)
                            || (root.punchiMenuDialogInstance && root.punchiMenuDialogInstance.visible && root.punchiMenuAnchorItem === taskDockItemDelegate)
                        // qmllint enable unqualified
                        supportsContextMenu: dockContextActionsController.itemHasContextMenu(modelData, taskData.rows, "dynamic")
                        mediaHoverControlsEnabled: dockConfig.mediaControlsOnHover && taskData.count > 0
                        externalDropEnabled: dockConfig.appDragAndDropEnabled
                        // qmllint disable unqualified
                        launcherDropEnabled: true
                        launcherDropValidator: function(urls) {
                            return dockItemsController.validateApplicationLauncherDrop(urls)
                        }
                        externalDropActivationEnabled: taskData.count > 0
                            && !taskData.active
                        externalDropActivator: function() {
                            return taskController.activateTaskRowsForExternalDrop(taskData.rows)
                        }
                        // qmllint enable unqualified

                        // qmllint disable unqualified
                        TaskDelegateGeometryPublisher {
                            taskModelController: taskController
                            targetItem: taskDockItemDelegate.taskGeometryItem
                            taskRows: taskDockItemDelegate.taskData.rows
                            publicationEnabled: taskGeometryOwnership.ownsTaskGeometry
                        }
                        // qmllint enable unqualified

                        onItemClicked: function() {
                            const taskCount = taskData.count
                            const firstRow = taskData.firstRow
                            const rows = taskData.rows || []
                            const activation = function() {
                                if (popupCoordinator.activateTaskRowsForPreview(rows)) {
                                    return
                                }
                                if (taskCount > 1) {
                                    taskController.activatePreferredTaskRow(rows)
                                } else if (firstRow >= 0) {
                                    taskController.activateTaskRow(firstRow)
                                }
                            }
                            if (popupCoordinator.closeTaskPopupThenActivate(activation)) {
                                return
                            }
                            popupCoordinator.closeAllPopups(null)
                            activation()
                        }
                        onMiddleClicked: dockItemsController.handleDockItemMiddleClick(
                            modelData)
                        // qmllint disable unqualified
                        onTaskMinimized: function(minimizedItemIndex) {
                            dockItemsController.triggerMinimizeReaction(minimizedItemIndex)
                        }
                        onExternalUrlsDropped: function(urls, visualParent) {
                            root.handleApplicationUrlsDrop(
                                modelData, taskData.rows, urls, visualParent)
                        }
                        onApplicationLauncherDropped: function(urls, insertionIndex) {
                            dockItemsController.pinApplicationLauncherAt(
                                urls, root.dynamicLauncherInsertionIndex())
                        }
                        // qmllint enable unqualified
                        onContextMenuRequested: function(visualParent) {
                            popupCoordinator.openAppContextMenu(modelData, visualParent,
                                taskData.rows, "dynamic", -1)
                        }
                        onHoverEntered: function(visualParent) {
                            if (taskDockItemDelegate.suppressTaskPreviewUntilHoverExit) {
                                return
                            }
                            if ((dockConfig.mediaControlsOnHover || dockConfig.windowPreviewStyle !== "none")
                                    && taskData.count > 0) {
                                popupCoordinator.scheduleTaskWindowsPopup(itemName,
                                    taskData.rows, visualParent, false,
                                    dockConfig.windowPreviewStyle !== "none")
                            }
                        }
                        onMediaControlsRequested: function(visualParent) {
                            popupCoordinator.scheduleTaskWindowsPopup(itemName,
                                taskData.rows, visualParent, true, false)
                        }
                        onHoverExited: function(visualParent) {
                            popupCoordinator.cancelPendingTaskWindowsPopup(visualParent)
                        }
                    }
                }

                // Overflow is a synthetic entry. It participates in
                // the same layout as regular dock items but never enters the
                // persistent or reorderable dock-items model.
                // qmllint disable unqualified
                DockItem {
                    id: taskOverflowDockItem
                    visible: root.overflowTaskRows.length > 0
                    layoutController: dockLayout
                    clickCollisionController: dockLayout.clickCollision
                    Layout.column: dockGeometry.verticalPanel
                        ? 0 : root.dynamicVisualIndex(root.visibleTaskRows.length)
                    Layout.row: dockGeometry.verticalPanel
                        ? root.dynamicVisualIndex(root.visibleTaskRows.length) : 0
                    Layout.preferredWidth: root.inPanel
                        ? dockGeometry.panelItemWidth : implicitWidth
                    Layout.preferredHeight: root.inPanel
                        ? dockGeometry.panelItemHeight : implicitHeight
                    itemIndex: root.dynamicVisualIndex(root.visibleTaskRows.length)
                    launcherModelInsertionIndex:
                        root.dynamicLauncherInsertionIndex()
                    hoveredIndex: dockLayout.hoveredIndex
                    inPanel: root.inPanel
                    panelLocation: dockGeometry.effectivePanelLocation
                    iconSize: dockGeometry.effectiveIconSize
                    hoverScaleSetting: dockGeometry.effectivePanelHoverScale
                    hoverAnimationMode:
                        dockLayout.effectiveHoverAnimationMode
                    persistentReorderActive:
                        dockLayout.persistentDragActive
                    persistentReorderGroupMember:
                        dockLayout.persistentDragMovesDynamicApplications
                    persistentReorderOffset:
                        dockLayout.persistentDragOffsetFor(
                            taskOverflowDockItem.itemIndex)
                    persistentReorderOffsetMotionEnabled:
                        dockLayout.persistentDragOffsetMotionEnabled
                    dockMotionSpeedPercent: dockConfig.dockMotionSpeedPercent
                    clickEffect: dockConfig.dockClickEffect
                    windowMinimizeEffect: dockConfig.dockWindowMinimizeEffect
                    taskMinimizedCount: {
                        root.taskVisualRevision
                        return taskController.minimizedCountForRows(
                            taskController.taskRowsForEntries(root.overflowTaskRows))
                    }
                    minimizeReactionRevision: dockItemsController.minimizeReactionRevision
                    minimizeReactionTargetIndex: dockItemsController.minimizeReactionTargetIndex
                    showItemHoverBackground: dockConfig.dockShowItemHoverBackground
                    iconReflectionEnabled: false
                    positionTransitionEnabled: dockItemsController.itemTransitionActive
                    hoverZoomProgress: dockLayout.hoverZoomProgress
                    lastHoveredIndex: dockLayout.lastHoveredIndex
                    lastMouseOffset: dockLayout.lastMouseOffset
                    itemType: "overflow"
                    iconName: "view-grid"
                    itemName: i18np("%1 more window group", "%1 more window groups",
                        root.overflowTaskRows.length)
                    taskIndicatorCount: root.overflowTaskRows.length
                    launcherDropEnabled: true
                    launcherDropValidator: function(urls) {
                        return dockItemsController.validateApplicationLauncherDrop(urls)
                    }

                    TaskDelegateGeometryPublisher {
                        taskModelController: taskController
                        targetItem: taskOverflowDockItem.taskGeometryItem
                        taskRows: taskController.taskRowsForEntries(root.overflowTaskRows)
                        publicationEnabled: taskGeometryOwnership.ownsTaskGeometry
                    }

                    onItemClicked: popupCoordinator.openTaskOverflowPopup(taskOverflowDockItem)
                    onTaskMinimized: function(minimizedItemIndex) {
                        dockItemsController.triggerMinimizeReaction(minimizedItemIndex)
                    }
                    onApplicationLauncherDropped: function(urls, insertionIndex) {
                        dockItemsController.pinApplicationLauncherAt(
                            urls, root.dynamicLauncherInsertionIndex())
                    }
                }
                RecentApplicationDockItem {
                    id: recentContainer
                    objectName: "recentApplicationsContainer"
                    visible: root.recentContainerVisible
                    descriptor: root.recentContainerDescriptor
                    persistentModelIndex: root.recentApplicationsMarkerIndex
                    persistentReorderEnabled: root.recentApplicationsMarkerIndex >= 0
                    persistentPointerReorderEnabled: persistentReorderEnabled
                        && (root.inPanel || dockConfig.floatingItemDragReorderingEnabled)
                    launcherModelInsertionIndex: root.recentApplicationsMarkerIndex
                    persistentReorderActive: dockLayout.persistentDragActive
                    persistentReorderSource: dockLayout.persistentDragActive
                        && dockLayout.persistentDragSourceItem === recentContainer
                    persistentReorderOffset:
                        dockLayout.persistentDragOffsetFor(
                            root.recentVisualIndex(0))
                    persistentReorderOffsetMotionEnabled:
                        dockLayout.persistentDragOffsetMotionEnabled
                    persistentReorderPosition:
                        dockLayout.persistentDragTargetPosition
                    persistentReorderItemCount:
                        dockLayout.persistentDragVisibleItemCount
                    persistentDropSettle:
                        dockLayout.persistentDropSettleIndex >= 0
                        && recentContainer.persistentModelIndex
                            === dockLayout.persistentDropSettleIndex
                    sectionBeingReordered: dockLayout.persistentDragMovesRecentApplications
                    configState: dockConfig
                    geometryState: dockGeometry
                    layoutController: dockLayout
                    clickCollisionController: dockLayout.clickCollision
                    itemIndex: root.recentVisualIndex(0)
                    Layout.column: dockGeometry.verticalPanel ? 0 : itemIndex
                    Layout.row: dockGeometry.verticalPanel ? itemIndex : 0
                    hoveredIndex: dockLayout.hoveredIndex
                    hoverAnimationMode: dockLayout.effectiveHoverAnimationMode
                    hoverZoomProgress: dockLayout.hoverZoomProgress
                    lastHoveredIndex: dockLayout.lastHoveredIndex
                    lastMouseOffset: dockLayout.lastMouseOffset
                    supportsContextMenu: dockContextActionsController.itemHasContextMenu(
                        descriptor, [], "recent-container")
                    suppressTooltip: mainContainer.contextMenuVisible
                    onItemClicked: popupCoordinator.openFolderPopup(descriptor, recentContainer)
                    onContextMenuRequested: function(visualParent) {
                        popupCoordinator.openAppContextMenu(descriptor, visualParent,
                            [], "recent-container", -1)
                    }
                    onPersistentReorderPressStarted: popupCoordinator.cancelTaskPopupForPointerReorder()
                    onPersistentReorderStarted: function(modelIndex, visualParent) {
                        dockLayout.beginPersistentDrag(modelIndex, visualParent)
                    }
                    onPersistentReorderMoved: function(x, y) {
                        dockLayout.updatePersistentDrag(recentContainer, x, y)
                    }
                    onPersistentReorderFinished: dockLayout.finishPersistentDrag()
                    onPersistentReorderCanceled: dockLayout.cancelPersistentDrag()
                    onPersistentKeyboardMoveRequested: function(modelIndex, delta) {
                        dockLayout.movePersistentItemFromKeyboard(modelIndex, delta)
                    }
                    onVisibleChanged: {
                        if (!visible && popupCoordinator.activeFolderData.entryRole === "recent-container") {
                            popupCoordinator.hidePopupDialog(folderPopupDialog)
                        }
                    }
                }
                Repeater {
                    id: recentApplicationsRepeater
                    model: dockConfig.showRecentApplications ? dockConfig.recentApplicationsCount : 0
                    delegate: RecentApplicationDockItem {
                        id: recentItem
                        required property int index
                        objectName: "recentApplication-" + index
                        visible: !root.recentContainerVisible && index < root.visibleRecentApplicationCount
                        descriptor: root.recentApplications[index] || ({})
                        persistentReorderActive: dockLayout.persistentDragActive
                        persistentReorderOffset:
                            dockLayout.persistentDragOffsetFor(
                                root.recentVisualIndex(index))
                        persistentReorderOffsetMotionEnabled:
                            dockLayout.persistentDragOffsetMotionEnabled
                        sectionBeingReordered: dockLayout.persistentDragMovesRecentApplications
                        configState: dockConfig
                        geometryState: dockGeometry
                        layoutController: dockLayout
                        clickCollisionController: dockLayout.clickCollision
                        itemIndex: root.recentVisualIndex(index)
                        Layout.column: dockGeometry.verticalPanel ? 0 : itemIndex
                        Layout.row: dockGeometry.verticalPanel ? itemIndex : 0
                        hoveredIndex: dockLayout.hoveredIndex
                        hoverAnimationMode: dockLayout.effectiveHoverAnimationMode
                        hoverZoomProgress: dockLayout.hoverZoomProgress
                        lastHoveredIndex: dockLayout.lastHoveredIndex
                        lastMouseOffset: dockLayout.lastMouseOffset
                        supportsContextMenu: true
                        suppressTooltip: mainContainer.contextMenuVisible
                        onItemClicked: dockItemsController.handleDockItemActivation(descriptor)
                        onContextMenuRequested: function(visualParent) {
                            popupCoordinator.openAppContextMenu(descriptor, visualParent, [], "recent", -1)
                        }
                    }
                }
                // qmllint enable unqualified

            }

            // The gesture itself is a platform drag session, like the native
            // task manager: the compositor owns the icon, so it is never
            // clipped by the panel surface. This area only echoes the drag
            // position into the reorder state.
            DropArea {
                objectName: "dockReorderDropArea"
                anchors.fill: dockLayout
                z: 20
                keys: ["application/x-punchi-dock-item"]

                onEntered: function(drag) {
                    drag.accept(Qt.MoveAction)
                    dockLayout.updatePersistentDragFromDock(drag.x, drag.y)
                }
                onPositionChanged: function(drag) {
                    drag.accept(Qt.MoveAction)
                    dockLayout.updatePersistentDragFromDock(drag.x, drag.y)
                }
                onDropped: function(drag) {
                    if (drag.keys.indexOf("application/x-punchi-dock-item") < 0) {
                        return
                    }
                    dockLayout.persistentDropAccepted = true
                    drag.accept(Qt.MoveAction)
                }
            }
        }

        GuardedPopupDialog {
            id: folderPopupDialog
            location: dockGeometry.effectivePanelLocation
            hideOnWindowDeactivate: true
            onBlurReapplyRequested: folderPopupBlurController.reapply()

            property Item sourceAnchor: null
            readonly property NativePopupSpacing popupSpacing: NativePopupSpacing {
                sourceAnchor: folderPopupDialog.sourceAnchor
                popup: folderPopupDialog
                gap: dockGeometry.folderPopupGap
                location: folderPopupDialog.location
                preserveHorizontalAnchorCenter: true
                preserveVerticalAnchorCenter: true
                targetSurface: folderSurfaceStack
                targetTranslationX: folderPopupAnimatedContent.contentTranslationX
                targetTranslationY: folderPopupAnimatedContent.contentTranslationY
                horizontalAnchorOffset:
                    folderPopupContent.layoutMode === "fan"
                    ? folderSurfaceStack.width / 2
                        - (folderSurfaceStack.contentFramePadding
                            + folderPopupContent.fanOriginIconCenterX)
                    : 0
            }

            function setPopupAnchor(anchor) {
                folderPopupDialog.sourceAnchor = anchor
                // Keep the click-time icon rect so the popup and its callout
                // do not chase the icon magnification in either orientation.
                folderPopupDialog.popupSpacing.captureSourceGeometry()
                folderPopupDialog.popupSpacing.refreshAnchor()
            }

            readonly property Punchi.BlurBehindController folderPopupBlurController:
                Punchi.BlurBehindController {
                    window: folderPopupDialog
                    restoreAfterFrame: true
                    fullWindow: false
                    maskSource: folderSurfaceStack.backgroundBlurMaskSource
                    useMaskSourceInsets: true
                    maskOffset: folderSurfaceStack.backgroundBlurMaskOffset
                    additionalMaskPolygon:
                        folderSurfaceStack.backgroundBlurAdditionalMaskPolygon
                    enabled: folderPopupDialog.visible
                        && folderSurfaceStack.backgroundBlurEnabled
                        && folderSurfaceStack.backgroundBlurMaskPresent
                        && dockConfig.popupBackgroundBlurEnabled
                        && systemDiscovery.kwinBlurSafe
                }

            mainItem: PopupAnimatedContent {
                id: folderPopupAnimatedContent
                popupVisible: folderPopupDialog.visible
                // qmllint disable unqualified
                animationStyle: dockConfig.popupAnimationStyle
                animationSpeedPercent: dockConfig.popupAnimationSpeedPercent
                animationIntensityPercent: dockConfig.popupAnimationIntensity
                popupDirection: popupCoordinator.popupDirection
                // qmllint enable unqualified

                ContextSurfaceStack {
                    id: folderSurfaceStack
                    blurTransformSurface: folderPopupAnimatedContent.transformSurfaceItem
                    blurTranslationX: folderPopupAnimatedContent.contentTranslationX
                    blurTranslationY: folderPopupAnimatedContent.contentTranslationY
                    maximumAvailableHeight: dockGeometry.taskPopupAvailableHeight
                    showMedia: false
                    // Folder profiles use different widths. Resolve the final
                    // geometry before mapping the dialog so Plasma can center
                    // it against visualParent without an intermediate width.
                    contentGeometryTransitionsEnabled: false
                    drawContentBackground:
                        folderPopupContent.layoutMode !== "fan"
                    // Comic-style callout for the three classic presentations of
                    // the folder popup — grid, list and detailed. They draw one
                    // continuous balloon silhouette; the themed frame remains in
                    // the tree as the authoritative blur mask source but is not
                    // painted. The fan stays out, because it draws no card
                    // background of its own and its alignment belongs to its
                    // arc. The accepted layouts are listed one by one on purpose:
                    // a layout added later must not inherit the silhouette
                    // without a review. The side is the dock edge: popupDirection
                    // is the edge the popup grows away from and would put the
                    // tail at the far side of the popup.
                    edgeTailEnabled: ["grid", "list", "detailed"].indexOf(folderPopupContent.layoutMode) >= 0
                    edgeTailLocation: dockGeometry.spectrumOriginEdge
                    // Replace the frame only while the tail is actually present;
                    // otherwise the themed background must stay visible.
                    integratedBalloonSurface: folderSurfaceStack.edgeTailPresent
                    // Vertical screen clamping can move the popup away from the
                    // icon center, so map the tip only on that axis.
                    constrainEdgeTailTip: !folderSurfaceStack.edgeTailHorizontal
                    edgeTailTipOffset: !folderSurfaceStack.edgeTailHorizontal
                        ? folderPopupDialog.popupSpacing.sourceCenterInTarget.y : NaN
                    // Keep the callout base on its stable theme-derived size;
                    // the captured icon rect can include hover magnification.
                    backgroundBlurEnabled:
                        folderPopupContent.layoutMode !== "fan"
                    backgroundImagePath: "widgets/background"
                    backgroundOpacity: dockConfig.folderPopupBackgroundOpacity
                    contentFramePaddingPercent: 2
                    minimumSurfaceWidth: Kirigami.Units.smallSpacing
                    minimumSurfaceHeight: Kirigami.Units.smallSpacing

                    FolderPopup {
                        id: folderPopupContent
                        objectName: "folderPopupContent"
                        sessionActive: folderPopupDialog.visible
                        folderItem: popupCoordinator.activeFolderData.entryRole === "recent-container"
                            ? root.recentContainerDescriptor : popupCoordinator.activeFolderData
                        animationStyle: folderPopupAnimatedContent.animationStyle
                        animationIntensityPercent:
                            folderPopupAnimatedContent.animationIntensityPercent
                        popupDirection: folderPopupAnimatedContent.popupDirection
                        revealProgress: folderPopupAnimatedContent.openingProgress
                        layoutMode: ConfigItemsJS.effectiveFolderLayout(
                            folderPopupContent.folderItem.layout,
                            dockGeometry.verticalPanel)
                        // qmllint disable unqualified
                        profileIconSize: folderPopupContent.layoutMode === "fan"
                            ? dockConfig.folderFanIconSize
                            : (folderPopupContent.layoutMode === "list"
                            ? dockConfig.folderListIconSize
                            : (folderPopupContent.layoutMode === "detailed"
                                ? dockConfig.folderDetailedIconSize
                                : dockConfig.folderGridIconSize))
                        profileAutoLayout: dockConfig.folderGridAutoLayout
                        profileColumns: dockConfig.folderGridColumns
                        profileRows: folderPopupContent.layoutMode === "fan"
                            ? ConfigItemsJS.fanRowLimitFor(
                                folderPopupContent.folderItem,
                                dockConfig.folderFanRows)
                            : (folderPopupContent.layoutMode === "list"
                            ? dockConfig.folderListRows
                            : (folderPopupContent.layoutMode === "detailed"
                                ? dockConfig.folderDetailedRows
                                : dockConfig.folderGridRows))
                        profileShowLabels: folderPopupContent.layoutMode === "fan"
                            ? dockConfig.folderFanShowLabels
                            : (folderPopupContent.layoutMode === "list"
                            ? dockConfig.folderListShowLabels
                            : (folderPopupContent.layoutMode === "detailed"
                                ? dockConfig.folderDetailedShowLabels
                                : dockConfig.folderGridShowLabels))
                        profileFontFamily: folderPopupContent.layoutMode === "fan"
                            ? dockConfig.folderFanFontFamily
                            : (folderPopupContent.layoutMode === "list"
                            ? dockConfig.folderListFontFamily
                            : (folderPopupContent.layoutMode === "detailed"
                                ? dockConfig.folderDetailedFontFamily
                                : dockConfig.folderGridFontFamily))
                        profileFontSize: folderPopupContent.layoutMode === "fan"
                            ? dockConfig.folderFanFontSize
                            : (folderPopupContent.layoutMode === "list"
                            ? dockConfig.folderListFontSize
                            : (folderPopupContent.layoutMode === "detailed"
                                ? dockConfig.folderDetailedFontSize
                                : dockConfig.folderGridFontSize))
                        // The dock value is the fallback; a container may
                        // choose its own scrolling instead.
                        profileFanScrollEnabled: ConfigItemsJS.fanScrollFor(
                            folderPopupContent.folderItem,
                            dockConfig.folderFanScrollEnabled)
                        profileScale: dockConfig.folderPopupScale
                        showHeaderLabel: dockConfig.folderPopupShowHeader
                        textShadowsEnabled: dockConfig.popupTextShadowsEnabled
                        textShadowPercent: dockConfig.folderPopupTextShadowPercent
                        maximumAvailableWidth: dockGeometry.taskPopupAvailableWidth
                        maximumAvailableHeight: dockGeometry.taskPopupAvailableHeight
                        // The fan sizes its arc from the height the display
                        // really offers, so its invisible frame never grows past
                        // the screen and it shows the rows that fit.
                        maximumSurfaceHeight: dockGeometry.folderFanAvailableHeight
                        folderOpenerName: dockItemsController.folderOpenerName
                        // qmllint enable unqualified

                        onAppLaunched: function(app) {
                            folderPopupDialog.closeSafely()
                            dockItemsController.launchDockItem(app)
                        }

                        onAppContextMenuRequested: function(app) {
                            popupCoordinator.openAppContextMenu(app,
                                folderPopupDialog.sourceAnchor, undefined,
                                app.entryRole === "recent" ? "recent" : "folder", -1)
                        }

                        // The container opens its own folder in the file manager.
                        // The popup closes first, exactly like a launch.
                        onOpenLocationRequested: function(path) {
                            folderPopupDialog.closeSafely()
                            dockItemsController.openLocation(path)
                        }

                        onCloseRequested: folderPopupDialog.closeSafely()
                    }
                }
            }
        }

        // Calendar popup.
        PlasmaCore.AppletPopup {
            id: calendarPopupDialog
            popupDirection: popupCoordinator.popupDirection
            margin: dockGeometry.popupMargin
            floating: !root.inPanel
            // The RemoveBorders enum type is not exported in Plasma 6.3 qmllint
            // metadata; the property exists and works at runtime.
            removeBorderStrategy: root.inPanel // qmllint disable missing-type
                ? PlasmaCore.AppletPopup.AtScreenEdges | PlasmaCore.AppletPopup.AtPanelEdges
                : PlasmaCore.AppletPopup.AtScreenEdges
            visible: false
            hideOnWindowDeactivate: true
            // The calendar always uses the native KDE theme background, like Kickoff.
            backgroundHints: PlasmaCore.AppletPopup.StandardBackground

            mainItem: PopupAnimatedContent {
                popupVisible: calendarPopupDialog.visible
                // qmllint disable unqualified
                animationStyle: dockConfig.popupAnimationStyle
                animationSpeedPercent: dockConfig.popupAnimationSpeedPercent
                animationIntensityPercent: dockConfig.popupAnimationIntensity
                popupDirection: popupCoordinator.popupDirection
                // qmllint enable unqualified

                CalendarPopup {
                    showWeekNumbers: popupCoordinator.activeCalendarData.showWeekNumbers === undefined
                        ? true
                        : popupCoordinator.activeCalendarData.showWeekNumbers
                    popupScale: popupCoordinator.activeCalendarData.popupScale === undefined
                        ? 1.0
                        : Number(popupCoordinator.activeCalendarData.popupScale || 1.0)
                    // Reset the popup to the current date whenever it opens.
                    Component.onCompleted: {
                        displayedDate = new Date()
                        updateGrid()
                    }
                    onCloseRequested: {
                        calendarPopupDialog.visible = false
                    }
                }
            }
        }

        // Trash context menu popup.
        GuardedPopupDialog {
            id: trashMenuDialog
            location: dockGeometry.effectivePanelLocation
            hideOnWindowDeactivate: true
            onBlurReapplyRequested: trashMenuBlurController.reapply()

            property Item sourceAnchor: null
            readonly property NativePopupSpacing popupSpacing: NativePopupSpacing {
                sourceAnchor: trashMenuDialog.sourceAnchor
                popup: trashMenuDialog
                gap: dockGeometry.contextMenuGap
                location: trashMenuDialog.location
                preserveHorizontalAnchorCenter: true
                preserveVerticalAnchorCenter: true
                targetSurface: trashSurfaceStack
                targetTranslationX: trashMenuAnimatedContent.contentTranslationX
                targetTranslationY: trashMenuAnimatedContent.contentTranslationY
            }

            function setPopupAnchor(anchor) {
                trashMenuDialog.sourceAnchor = anchor
                trashMenuDialog.popupSpacing.captureSourceGeometry()
                trashMenuDialog.popupSpacing.refreshAnchor()
            }

            readonly property Punchi.BlurBehindController trashMenuBlurController:
                Punchi.BlurBehindController {
                    window: trashMenuDialog
                    restoreAfterFrame: true
                    fullWindow: false
                    maskSource: trashSurfaceStack.backgroundBlurMaskSource
                    useMaskSourceInsets: true
                    maskOffset: trashSurfaceStack.backgroundBlurMaskOffset
                    additionalMaskPolygon:
                        trashSurfaceStack.backgroundBlurAdditionalMaskPolygon
                    enabled: trashMenuDialog.visible
                        && trashSurfaceStack.backgroundBlurEnabled
                        && trashSurfaceStack.backgroundBlurMaskPresent
                        && dockConfig.contextMenuBackgroundBlurEnabled
                }

            mainItem: PopupAnimatedContent {
                id: trashMenuAnimatedContent
                popupVisible: trashMenuDialog.visible
                // qmllint disable unqualified
                animationStyle: dockConfig.menuAnimationStyle
                animationSpeedPercent: dockConfig.menuAnimationSpeedPercent
                animationIntensityPercent: dockConfig.menuAnimationIntensity
                popupDirection: popupCoordinator.popupDirection
                // qmllint enable unqualified

                ContextSurfaceStack {
                    id: trashSurfaceStack
                    blurTransformSurface: trashMenuAnimatedContent.transformSurfaceItem
                    blurTranslationX: trashMenuAnimatedContent.contentTranslationX
                    blurTranslationY: trashMenuAnimatedContent.contentTranslationY
                    showMedia: false
                    maximumAvailableHeight: dockGeometry.taskPopupAvailableHeight
                    drawContentBackground: true
                    backgroundImagePath: "widgets/background"
                    backgroundOpacity: dockConfig.contextMenuBackgroundOpacity
                    integratedBalloonSurface: true
                    // Draw a continuous balloon silhouette while retaining the
                    // themed frame as the blur mask source.
                    edgeTailEnabled: true
                    edgeTailLocation: dockGeometry.spectrumOriginEdge
                    constrainEdgeTailTip: !trashSurfaceStack.edgeTailHorizontal
                    edgeTailTipOffset: !trashSurfaceStack.edgeTailHorizontal
                        ? trashMenuDialog.popupSpacing.sourceCenterInTarget.y : NaN
                    // Keep the callout base on the stable theme default. The
                    // source anchor follows the icon zoom; deriving the tail
                    // from it would make the figure grow with magnification.
                    contentFramePaddingPercent: 0
                    minimumSurfaceWidth: Kirigami.Units.smallSpacing
                    minimumSurfaceHeight: Kirigami.Units.smallSpacing

                    TrashContextPopup {
                        id: trashContextContent
                        // qmllint disable unqualified
                        operationState: trashIntegration.operationState
                        progressPercent: trashIntegration.progressPercent
                        progressDeterminate: trashIntegration.progressDeterminate
                        processedItems: trashIntegration.processedItems
                        totalItems: trashIntegration.totalItems
                        errorMessage: trashIntegration.errorMessage
                        transitionSpeedPercent: dockConfig.contextMenuTransitionSpeed
                        menuWidth: dockConfig.contextMenuWidth
                        menuRowHeight: dockConfig.contextMenuRowHeight
                        menuIconSize: dockConfig.contextMenuIconSize
                        autoSize: dockConfig.contextMenuAutoSize
                        minimumAnchorWidth: trashMenuDialog.sourceAnchor
                            ? trashMenuDialog.sourceAnchor.width : 0
                        canEmptyTrash: trashIntegration.hasItems
                            && !trashIntegration.emptying
                        surfaceMarginLeft: trashSurfaceStack.backgroundMarginLeft
                        surfaceMarginTop: trashSurfaceStack.backgroundMarginTop
                        surfaceMarginRight: trashSurfaceStack.backgroundMarginRight
                        surfaceMarginBottom: trashSurfaceStack.backgroundMarginBottom
                        menuTextShadowsEnabled: dockConfig.menuTextShadowsEnabled
                        maximumAvailableWidth: dockGeometry.taskPopupAvailableWidth
                        maximumAvailableHeight: dockGeometry.taskPopupAvailableHeight
                        onOpenTrashRequested: {
                            trashMenuDialog.closeSafely()
                            trashIntegration.openTrash()
                        }
                        onEmptyTrashRequested: {
                            trashIntegration.resetOperationState()
                            popupCoordinator.closeAllPopups(trashConfirmationDialog)
                            trashMenuDialog.closeSafely()
                            trashConfirmationDialog.positionInScreen()
                            popupCoordinator.showPopupDialog(trashConfirmationDialog)
                            Qt.callLater(function() {
                                trashConfirmationSurface.confirmationContent.focusPrimaryAction()
                            })
                        }
                        onCloseRequested: {
                            trashMenuDialog.closeSafely()
                            if (!trashIntegration.emptying) {
                                trashIntegration.resetOperationState()
                                trashContextContent.showMenu()
                            }
                        }
                        // qmllint enable unqualified
                    }
                }
            }
        }

        GuardedPopupDialog {
            id: trashConfirmationDialog
            visualParent: null
            location: PlasmaCore.Types.Floating
            type: PlasmaCore.Dialog.PopupMenu
            flags: isX11Session
                ? Qt.Popup | Qt.FramelessWindowHint
                : Qt.Dialog | Qt.FramelessWindowHint | Qt.WindowStaysOnTopHint
            hideOnWindowDeactivate:
                trashConfirmationSurface.confirmationContent.operationState === "idle"
            mainItem: TrashConfirmationSurface {
                id: trashConfirmationSurface
                maximumWidth: Math.max(320,
                    root.availableScreenRect.width
                        - Kirigami.Units.largeSpacing * 2)

                confirmationContent.operationState: trashIntegration.operationState
                confirmationContent.progressPercent: trashIntegration.progressPercent
                confirmationContent.progressDeterminate:
                    trashIntegration.progressDeterminate
                confirmationContent.processedItems: trashIntegration.processedItems
                confirmationContent.totalItems: trashIntegration.totalItems
                confirmationContent.canConfirm: trashIntegration.hasItems
                    && !trashIntegration.emptying
                confirmationContent.rowHeight: dockConfig.contextMenuRowHeight
                confirmationContent.iconSize: dockConfig.contextMenuIconSize
                confirmationContent.onConfirmRequested:
                    trashIntegration.emptyTrash()
                confirmationContent.onCancelRequested: {
                    trashConfirmationDialog.closeSafely()
                    trashIntegration.resetOperationState()
                }
            }

            function positionInScreen() {
                const screenGeometry = Plasmoid.containment
                    && Plasmoid.containment.screenGeometry
                    ? Plasmoid.containment.screenGeometry
                    : Qt.rect(Screen.virtualX, Screen.virtualY,
                        Screen.width, Screen.height)
                const availableGeometry = root.availableScreenRect
                const hasAvailableGeometry = Number.isFinite(availableGeometry.x)
                    && Number.isFinite(availableGeometry.y)
                    && Number.isFinite(availableGeometry.width)
                    && Number.isFinite(availableGeometry.height)
                    && availableGeometry.width > 0
                    && availableGeometry.height > 0
                const left = screenGeometry.x + (hasAvailableGeometry
                    ? availableGeometry.x : 0)
                const top = screenGeometry.y + (hasAvailableGeometry
                    ? availableGeometry.y : 0)
                const availableWidth = hasAvailableGeometry
                    ? availableGeometry.width : screenGeometry.width
                const availableHeight = hasAvailableGeometry
                    ? availableGeometry.height : screenGeometry.height
                x = Math.round(Math.max(left, Math.min(left + availableWidth - width,
                    left + (availableWidth - width) / 2)))
                y = Math.round(Math.max(top, Math.min(top + availableHeight - height,
                    top + (availableHeight - height) / 2)))
            }

            onWidthChanged: {
                if (visible) {
                    Qt.callLater(positionInScreen)
                }
            }
            onHeightChanged: {
                if (visible) {
                    Qt.callLater(positionInScreen)
                }
            }
            onVisibleChanged: {
                if (visible) {
                    positionInScreen()
                    Qt.callLater(function() {
                        trashConfirmationSurface.confirmationContent.focusPrimaryAction()
                    })
                } else if (!trashIntegration.emptying) {
                    trashIntegration.resetOperationState()
                }
            }
            onOpenFailed: {
                trashIntegration.resetOperationState()
                trashContextContent.showMenu(false)
                popupCoordinator.showPopupDialog(trashMenuDialog)
            }
        }

        GuardedPopupDialog {
            id: appActionsDialog
            location: dockGeometry.effectivePanelLocation
            hideOnWindowDeactivate: !popupCoordinator.contextMenuOpening
            onOpenFailed: popupCoordinator.contextMenuOpening = false
            onBlurReapplyRequested: appActionsBlurController.reapply()

            property Item sourceAnchor: null
            readonly property NativePopupSpacing popupSpacing: NativePopupSpacing {
                sourceAnchor: appActionsDialog.sourceAnchor
                popup: appActionsDialog
                gap: dockGeometry.contextMenuGap
                location: appActionsDialog.location
                preserveHorizontalAnchorCenter: true
                preserveVerticalAnchorCenter: true
                targetSurface: appActionsSurfaceStack
                targetTranslationX: appActionsAnimatedContent.contentTranslationX
                targetTranslationY: appActionsAnimatedContent.contentTranslationY
            }

            function setPopupAnchor(anchor) {
                appActionsDialog.sourceAnchor = anchor
                appActionsDialog.popupSpacing.captureSourceGeometry()
                appActionsDialog.popupSpacing.refreshAnchor()
            }

            readonly property Punchi.BlurBehindController appActionsBlurController:
                Punchi.BlurBehindController {
                    window: appActionsDialog
                    restoreAfterFrame: true
                    fullWindow: false
                    maskSource: appActionsSurfaceStack.backgroundBlurMaskSource
                    useMaskSourceInsets: true
                    maskOffset: appActionsSurfaceStack.backgroundBlurMaskOffset
                    additionalMaskPolygon:
                        appActionsSurfaceStack.backgroundBlurAdditionalMaskPolygon
                    enabled: appActionsDialog.visible
                        && appActionsSurfaceStack.backgroundBlurEnabled
                        && appActionsSurfaceStack.backgroundBlurMaskPresent
                        && dockConfig.contextMenuBackgroundBlurEnabled
                }

            mainItem: PopupAnimatedContent {
                id: appActionsAnimatedContent
                popupVisible: appActionsDialog.visible
                // qmllint disable unqualified
                animationStyle: dockConfig.menuAnimationStyle
                animationSpeedPercent: dockConfig.menuAnimationSpeedPercent
                animationIntensityPercent: dockConfig.menuAnimationIntensity
                popupDirection: popupCoordinator.popupDirection
                // qmllint enable unqualified

                ContextSurfaceStack {
                    id: appActionsSurfaceStack
                    blurTransformSurface: appActionsAnimatedContent.transformSurfaceItem
                    blurTranslationX: appActionsAnimatedContent.contentTranslationX
                    blurTranslationY: appActionsAnimatedContent.contentTranslationY
                    showMedia: false
                    maximumAvailableHeight: dockGeometry.taskPopupAvailableHeight
                    drawContentBackground: true
                    backgroundImagePath: "widgets/background"
                    backgroundOpacity: dockConfig.contextMenuBackgroundOpacity
                    integratedBalloonSurface: true
                    // Draw a continuous balloon silhouette while retaining the
                    // themed frame as the blur mask source.
                    edgeTailEnabled: true
                    edgeTailLocation: dockGeometry.spectrumOriginEdge
                    constrainEdgeTailTip: !appActionsSurfaceStack.edgeTailHorizontal
                    edgeTailTipOffset: !appActionsSurfaceStack.edgeTailHorizontal
                        ? appActionsDialog.popupSpacing.sourceCenterInTarget.y : NaN
                    // Keep the callout base on the stable theme default. The
                    // source anchor follows the icon zoom; deriving the tail
                    // from it would make the figure grow with magnification.
                    contentFramePaddingPercent: 0
                    minimumSurfaceWidth: Kirigami.Units.smallSpacing
                    minimumSurfaceHeight: Kirigami.Units.smallSpacing

                    AppActionsPopup {
                        id: appActionsContent
                        itemName: popupCoordinator.activeAppContextMenuData.name || ""
                        actions: popupCoordinator.activeAppContextMenuData.actions || []
                        // qmllint disable unqualified
                        maxVisibleRows: Number(
                            popupCoordinator.activeAppContextMenuData.maxVisibleRows) > 0
                            ? Number(popupCoordinator.activeAppContextMenuData.maxVisibleRows)
                            : dockConfig.contextMenuVisibleRows
                        rowHeight: dockConfig.contextMenuRowHeight
                        iconSize: dockConfig.contextMenuIconSize
                        targetWidth: dockConfig.contextMenuWidth
                        autoSize: dockConfig.contextMenuAutoSize
                        minimumAnchorWidth: appActionsDialog.sourceAnchor
                            ? appActionsDialog.sourceAnchor.width : 0
                        surfaceMargins: ({
                            "left": appActionsSurfaceStack.backgroundMarginLeft,
                            "top": appActionsSurfaceStack.backgroundMarginTop,
                            "right": appActionsSurfaceStack.backgroundMarginRight,
                            "bottom": appActionsSurfaceStack.backgroundMarginBottom
                        })
                        textShadowsEnabled: dockConfig.menuTextShadowsEnabled
                        maximumAvailableWidth: dockGeometry.taskPopupAvailableWidth
                        maximumAvailableHeight: dockGeometry.taskPopupAvailableHeight
                        // qmllint enable unqualified

                        onActionTriggered: function(action) {
                            if (action && action.kind === "showAllPlaces") {
                                dockContextActionsController.triggerAction(action)
                                return
                            }
                            appActionsDialog.closeSafely()
                            dockContextActionsController.triggerAction(action)
                        }
                        onCloseRequested: {
                            appActionsDialog.closeSafely()
                        }
                    }
                }
            }
        }

        GuardedPopupDialog {
            id: notePopupDialog
            location: dockGeometry.effectivePanelLocation
            hideOnWindowDeactivate: true
            onBlurReapplyRequested: notePopupBlurController.reapply()
            onVisibleChanged: {
                if (!visible && !root.deletingActiveNote
                        && notePopupContent.currentText !== notePopupContent.initialText) {
                    const updatedNote = dockItemsController.updateNoteItem(popupCoordinator.activeNoteData,
                        notePopupContent.currentText, notePopupContent.activeWidth,
                        notePopupContent.activeHeight, popupCoordinator.activeNoteIndex)
                    if (updatedNote) {
                        popupCoordinator.activeNoteData = updatedNote
                        notePopupContent.markSaved(notePopupContent.currentText)
                    }
                }
            }

            readonly property Punchi.BlurBehindController notePopupBlurController:
                Punchi.BlurBehindController {
                    window: notePopupDialog
                    restoreAfterFrame: true
                    fullWindow: false
                    maskSource: noteSurfaceStack.backgroundBlurMaskSource
                    useMaskSourceInsets: true
                    maskOffset: noteSurfaceStack.backgroundBlurMaskOffset
                    enabled: notePopupDialog.visible
                        && noteSurfaceStack.backgroundBlurEnabled
                        && noteSurfaceStack.backgroundBlurMaskPresent
                        && dockConfig.popupBackgroundBlurEnabled
                }

            mainItem: PopupAnimatedContent {
                id: notePopupAnimatedContent
                popupVisible: notePopupDialog.visible
                // qmllint disable unqualified
                animationStyle: dockConfig.popupAnimationStyle
                animationSpeedPercent: dockConfig.popupAnimationSpeedPercent
                animationIntensityPercent: dockConfig.popupAnimationIntensity
                popupDirection: popupCoordinator.popupDirection
                // qmllint enable unqualified

                ContextSurfaceStack {
                    id: noteSurfaceStack
                    blurTransformSurface: notePopupAnimatedContent.transformSurfaceItem
                    blurTranslationX: notePopupAnimatedContent.contentTranslationX
                    blurTranslationY: notePopupAnimatedContent.contentTranslationY
                    showMedia: false
                    maximumAvailableHeight: dockGeometry.taskPopupAvailableHeight
                    drawContentBackground: true
                    backgroundImagePath: "widgets/background"
                    backgroundOpacity:
                        root.configuredPunchiMenuNormalBackgroundOpacity
                    contentFramePaddingPercent: 2
                    contentFramePaddingScale: 1.5
                    minimumSurfaceWidth: Kirigami.Units.smallSpacing
                    minimumSurfaceHeight: Kirigami.Units.smallSpacing

                    NotePopup {
                        id: notePopupContent
                        noteItem: popupCoordinator.activeNoteData
                        textShadowsEnabled: dockConfig.popupTextShadowsEnabled
                        // qmllint disable unqualified
                        onNoteChanged: function(noteText, popupWidth, popupHeight) {
                            const updatedNote = dockItemsController.updateNoteItem(
                                popupCoordinator.activeNoteData, noteText, popupWidth,
                                popupHeight, popupCoordinator.activeNoteIndex)
                            if (updatedNote) {
                                popupCoordinator.activeNoteData = updatedNote
                                notePopupContent.markSaved(noteText)
                            }
                        }
                        // qmllint enable unqualified
                        onCloseRequested: notePopupDialog.closeSafely()
                        onClearRequested: function(noteText, popupWidth, popupHeight) {
                            notePopupContent.initialText = noteText
                            popupCoordinator.activeNoteData = dockItemsController.updateNoteItem(
                                popupCoordinator.activeNoteData, noteText, popupWidth,
                                popupHeight, popupCoordinator.activeNoteIndex)
                        }
                        onDeleteRequested: {
                            root.deletingActiveNote = true
                            notePopupDialog.closeSafely()
                            if (dockItemsController.removeNoteItemAtIndex(popupCoordinator.activeNoteIndex)) {
                                popupCoordinator.activeNoteData = ({})
                                popupCoordinator.activeNoteIndex = -1
                            }
                            root.deletingActiveNote = false
                        }
                    }
                }
            }
        }

        PlasmaCore.Dialog {
            id: taskWindowsDialog

            readonly property bool isX11Session: KWindowSystem.isPlatformX11
            property bool preparingToShow: false
            property int openRequestSerial: 0
            property bool anchorExtentRefreshPending: false

            location: dockGeometry.effectivePanelLocation
            type: PlasmaCore.Dialog.AppletPopup
            flags: isX11Session
                ? Qt.Popup | Qt.FramelessWindowHint
                : Qt.Dialog | Qt.FramelessWindowHint | Qt.WindowStaysOnTopHint
                    | (popupCoordinator.taskPopupAcceptsFocus
                        ? 0 : Qt.WindowDoesNotAcceptFocus)
            visible: false
            hideOnWindowDeactivate: true
            backgroundHints: PlasmaCore.Dialog.NoBackground

            // qmllint disable unqualified
            function configureStableAnchorExtent(reposition) {
                if (!popupCoordinator.taskPopupUsesStableAnchor) {
                    return
                }
                const popupWidth = Math.max(Number(width || 0),
                    Number(taskPopupAnimatedContent.width || 0))
                const popupHeight = Math.max(Number(height || 0),
                    Number(taskPopupAnimatedContent.height || 0))
                popupCoordinator.configureStableTaskPopupAnchor(
                    popupWidth, popupHeight,
                    location === PlasmaCore.Types.TopEdge
                        || location === PlasmaCore.Types.BottomEdge)
                if (reposition && visible) {
                    popupCoordinator.refreshDynamicTaskPopupAnchor()
                }
            }

            function scheduleStableAnchorExtentRefresh() {
                if (anchorExtentRefreshPending
                        || !popupCoordinator.taskPopupUsesStableAnchor
                        || (!visible && !preparingToShow)) {
                    return
                }
                anchorExtentRefreshPending = true
                Qt.callLater(function() {
                    taskWindowsDialog.anchorExtentRefreshPending = false
                    if (taskWindowsDialog.visible
                            || taskWindowsDialog.preparingToShow) {
                        taskWindowsDialog.configureStableAnchorExtent(true)
                    }
                })
            }

            function finishPreparedOpen(requestSerial, remainingAttempts) {
                if (requestSerial !== openRequestSerial || !preparingToShow) {
                    return
                }
                const widthReady = Number(taskPopupAnimatedContent.implicitWidth) > 0
                    && Number(taskPopupAnimatedContent.width) > 0
                const heightReady = Number(taskPopupAnimatedContent.implicitHeight) > 0
                    && Number(taskPopupAnimatedContent.height) > 0
                const surfaceReady = taskPopupSurface.geometryReady
                if (!surfaceReady || !widthReady || !heightReady) {
                    if (remainingAttempts > 0) {
                        Qt.callLater(function() {
                            taskWindowsDialog.finishPreparedOpen(requestSerial,
                                remainingAttempts - 1)
                        })
                    } else {
                        preparingToShow = false
                        popupCoordinator.resetTaskPopupState()
                    }
                    return
                }
                configureStableAnchorExtent(false)
                visible = true
                preparingToShow = false
            }

            function openSafely() {
                openRequestSerial += 1
                const requestSerial = openRequestSerial
                preparingToShow = true
                Qt.callLater(function() {
                    taskWindowsDialog.finishPreparedOpen(requestSerial, 3)
                })
            }

            function closeSafely() {
                openRequestSerial += 1
                preparingToShow = false
                anchorExtentRefreshPending = false
                visible = false
            }
            // qmllint enable unqualified

            onWidthChanged: scheduleStableAnchorExtentRefresh()
            onHeightChanged: scheduleStableAnchorExtentRefresh()
            onLocationChanged: scheduleStableAnchorExtentRefresh()

            onVisibleChanged: {
                if (!visible) {
                    taskWindowsPopupContent.showPreviews()
                    popupCoordinator.resetTaskPopupState()
                    popupCoordinator.completePendingTaskActivation()
                }
            }

            mainItem: PopupAnimatedContent {
                id: taskPopupAnimatedContent
                spatialBounceEnabled: true
                popupVisible: taskWindowsDialog.visible
                // qmllint disable unqualified
                animationStyle: dockConfig.windowPreviewAnimationStyle
                animationSpeedPercent: dockConfig.windowPreviewAnimationSpeedPercent
                animationIntensityPercent: dockConfig.windowPreviewAnimationIntensity
                popupDirection: popupCoordinator.popupDirection
                // qmllint enable unqualified
                onCloseAnimationFinished: {
                    taskWindowsDialog.closeSafely()
                    popupCoordinator.completePendingTaskActivation()
                    popupCoordinator.completePendingContextMenuAfterTaskPopupClose()
                }

                TaskPopupSurface {
                    id: taskPopupSurface
                    visible: taskWindowsDialog.visible
                        || taskWindowsDialog.preparingToShow
                    enabled: visible
                    presentationMode: popupCoordinator.activeTaskPopupPresentation
                    mediaController: mprisController
                    taskControllerRef: taskController
                    mediaWindows: popupCoordinator.activeTaskPopupData.windows || []
                    mediaIcon: popupCoordinator.activeTaskPopupData.icon || "emblem-music-symbolic"
                    mediaActionsComposed: taskWindowsPopupContent.mediaActionsComposed
                    // qmllint disable unqualified
                    backgroundOpacity: taskPopupSurface.replacementMediaPresentation
                        ? dockConfig.mediaCardBackgroundOpacity
                        : dockConfig.windowPreviewBackgroundOpacity
                    // qmllint enable unqualified
                    contentFramePaddingPercent: 2
                    contentFramePaddingScale: dockConfig.windowPreviewFrameScale
                    minimumSurfaceWidth: Kirigami.Units.smallSpacing
                    minimumSurfaceHeight: Kirigami.Units.smallSpacing
                    maximumSurfaceWidth: dockGeometry.taskPopupAvailableWidth
                        - Math.min(taskPopupAnimatedContent.bounceHorizontalMargin,
                            dockGeometry.taskPopupAvailableWidth - 1)
                    maximumSurfaceHeight: dockGeometry.taskPopupAvailableHeight
                        - Math.min(taskPopupAnimatedContent.bounceVerticalMargin,
                            dockGeometry.taskPopupAvailableHeight - 1)
                    onContainsMouseChanged: {
                        popupCoordinator.setTaskPopupHovered(containsMouse)
                    }
                    onMediaCloseRequested: popupCoordinator.closeMediaHoverFromKeyboard()

                    TaskContextPopup {
                        id: taskWindowsPopupContent
                        windows: popupCoordinator.activeTaskPopupData.windows || []
                        taskControllerRef: taskController
                        taskRevision: root.taskVisualRevision
                        applicationId: popupCoordinator.activeTaskPopupData.applicationId || ""
                        windowUuids: popupCoordinator.activeTaskPopupData.windowUuids || []
                        previewStyle: dockConfig.windowPreviewStyle
                        presentationMode: popupCoordinator.activeTaskPopupPresentation
                        mprisControllerRef: mprisController
                        previewScale: dockConfig.windowPreviewScale
                        previewInfoMode: dockConfig.windowPreviewInfoMode
                        windowPreviewTextShadowsEnabled: dockConfig.windowPreviewTextShadowsEnabled
                        menuTextShadowsEnabled: dockConfig.menuTextShadowsEnabled
                        maxVisibleRows: dockConfig.maxPopupRows
                        maximumAvailableWidth: taskPopupSurface.maximumContentWidth
                        maximumAvailableHeight: taskPopupSurface.maximumContentHeight
                        actionItemName: popupCoordinator.activeAppContextMenuData.name || ""
                        actions: popupCoordinator.activeAppContextMenuData.actions || []
                        // qmllint disable unqualified
                        maxVisibleActionRows: Number(
                            popupCoordinator.activeAppContextMenuData.maxVisibleRows) > 0
                            ? Number(popupCoordinator.activeAppContextMenuData.maxVisibleRows)
                            : dockConfig.contextMenuVisibleRows
                        actionRowHeight: dockConfig.contextMenuRowHeight
                        actionIconSize: dockConfig.contextMenuIconSize
                        actionMenuWidth: dockConfig.contextMenuWidth
                        actionAutoSize: dockConfig.contextMenuAutoSize
                        transitionDirection: dockConfig.contextMenuTransitionDirection
                        // qmllint enable unqualified
                        previewsEnabled: (taskWindowsDialog.visible
                                || taskWindowsDialog.preparingToShow)
                            && (popupCoordinator.activeTaskPopupPresentation === "preview"
                                || popupCoordinator.activeTaskPopupPresentation === "overlay")
                        returnToMedia: popupCoordinator.mediaHoverActive
                        transitionsEnabled: dockConfig.menuAnimationStyle !== "none"
                        // qmllint disable unqualified
                        transitionSpeedPercent: dockConfig.contextMenuTransitionSpeed
                        // qmllint enable unqualified

                        onActivateRequested: function(taskRow) {
                            const activation = function() {
                                taskController.activateTaskRow(taskRow)
                            }
                            if (!popupCoordinator.closeTaskPopupThenActivate(activation)) {
                                taskWindowsDialog.closeSafely()
                                activation()
                            }
                        }
                        onMinimizeWindowRequested: function(taskRow) {
                            taskController.minimizeTaskRow(taskRow)
                        }
                        onMaximizeWindowRequested: function(taskRow) {
                            taskController.toggleMaximizedTaskRow(taskRow)
                        }
                        onCloseWindowRequested: function(taskRow) {
                            if (taskController.closeTaskRow(taskRow)) {
                                popupCoordinator.removeTaskPopupWindow(taskRow)
                            }
                        }
                        onMediaCloseRequested: popupCoordinator.closeMediaHoverFromKeyboard()
                        onActionTriggered: function(action) {
                            if (action && action.kind === "showAllPlaces") {
                                dockContextActionsController.triggerAction(action)
                                return
                            }
                            taskWindowsDialog.closeSafely()
                            dockContextActionsController.triggerAction(action)
                        }
                    }
                }
            }
        }

        GuardedPopupDialog {
            id: taskOverflowDialog
            location: dockGeometry.effectivePanelLocation
            hideOnWindowDeactivate: true

            mainItem: PopupAnimatedContent {
                popupVisible: taskOverflowDialog.visible
                // qmllint disable unqualified
                animationStyle: dockConfig.popupAnimationStyle
                animationSpeedPercent: dockConfig.popupAnimationSpeedPercent
                animationIntensityPercent: dockConfig.popupAnimationIntensity
                popupDirection: popupCoordinator.popupDirection
                // qmllint enable unqualified

                ContextSurfaceStack {
                    showMedia: false
                    maximumAvailableHeight: dockGeometry.taskPopupAvailableHeight
                    drawContentBackground: true
                    backgroundImagePath: "widgets/background"
                    backgroundOpacity: dockConfig.contextMenuBackgroundOpacity
                    contentFramePaddingPercent: 2
                    minimumSurfaceWidth: Kirigami.Units.smallSpacing
                    minimumSurfaceHeight: Kirigami.Units.smallSpacing

                    TaskOverflowPopup {
                        id: taskOverflowPopupContent
                        entries: root.overflowTaskRows
                        taskControllerRef: taskController
                        maxVisibleRows: dockConfig.maxPopupRows
                        textShadowsEnabled:
                            dockConfig.windowPreviewTextShadowsEnabled

                        onEntryActivated: function(entry) {
                            taskOverflowDialog.closeSafely()
                            if (entry.count > 1) {
                                popupCoordinator.openTaskWindowsPopup(entry.name,
                                    entry.rows, taskOverflowDockItem)
                            } else if (entry.firstRow >= 0) {
                                taskOverflowPopupContent.taskControllerRef
                                    .activateTaskRow(entry.firstRow)
                            }
                        }
                        onMinimizeWindowRequested: function(taskRow) {
                            taskOverflowPopupContent.taskControllerRef
                                .minimizeTaskRow(taskRow)
                        }
                        onMaximizeWindowRequested: function(taskRow) {
                            taskOverflowPopupContent.taskControllerRef
                                .toggleMaximizedTaskRow(taskRow)
                        }
                        onCloseWindowRequested: function(taskRow) {
                            taskOverflowPopupContent.taskControllerRef
                                .closeTaskRow(taskRow)
                        }
                        onCloseRequested: taskOverflowDialog.closeSafely()
                    }
                }
            }
        }

    }

}
