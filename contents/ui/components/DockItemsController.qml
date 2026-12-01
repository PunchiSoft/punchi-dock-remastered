import QtQuick
import org.kde.plasma.plasmoid
import "../../code/logic.js" as Logic
import "../../code/recentApplicationsPlacement.js" as RecentPlacement
import "../config/code/configItems.js" as ConfigItemsJS

Item {
    id: root

    width: 0
    height: 0
    visible: false

    property var runtimeService: null
    property var persistenceAdapter: null
    property var systemDiscovery: null
    property var taskController: null
    property var trashIntegration: null
    property string minimizeEffect: "none"
    property bool dynamicApplicationsEnabled: false
    property bool recentApplicationsEnabled: false
    property string recentApplicationsPosition: ""

    property var dockItems: []
    property bool dockItemsLoaded: false
    // Set while a freeze waits for the folder listing it will store as snapshot.
    property var pendingFolderFreeze: null
    property string recentlyTransitionedAppId: ""
    property string recentlyTransitionedLauncherUrl: ""
    property int minimizeReactionRevision: 0
    property int minimizeReactionTargetIndex: -1
    property bool trashHasItems: false
    readonly property bool itemTransitionActive: itemTransitionTimer.running
    // Name of the file manager the desktop uses, so a container popup can say
    // where it opens instead of naming one application.
    readonly property string folderOpenerName: systemDiscovery
        ? String(systemDiscovery.folderOpenerName || "") : ""

    signal configurationChanged()

    Timer {
        id: itemTransitionTimer
        interval: 500
        repeat: false
        onTriggered: {
            root.recentlyTransitionedAppId = ""
            root.recentlyTransitionedLauncherUrl = ""
        }
    }

    Connections {
        target: root.systemDiscovery
        ignoreUnknownSignals: true

        function onFolderEntriesReady(entries) {
            root.completePendingFolderFreeze(entries)
        }

        function onOperationFailed(operation, message) {
            if (String(operation) === "folder") {
                root.cancelPendingFolderFreeze()
            }
        }
    }

    Timer {
        id: dynamicApplicationsMarkerTimer
        interval: 0
        repeat: false
        onTriggered: root.ensureDynamicApplicationsMarker()
    }

    onDynamicApplicationsEnabledChanged: root.scheduleDynamicApplicationsMarker()

    Timer {
        id: recentPlacementTimer
        interval: 0
        repeat: false
        onTriggered: root.synchronizeRecentApplicationsPlacement()
    }

    onRecentApplicationsEnabledChanged: {
        // Turning the feature off must remove its item in the same transition
        // as its presentation. Other writes are coalesced after the KCM batch.
        if (!root.recentApplicationsEnabled && root.dockItemsLoaded) {
            root.synchronizeRecentApplicationsPlacement()
        } else {
            root.scheduleRecentApplicationsPlacement()
        }
    }
    onRecentApplicationsPositionChanged: root.scheduleRecentApplicationsPlacement()

    Connections {
        target: Plasmoid.configuration

        function onDockItemsJsonChanged() {
            const raw = Plasmoid.configuration.dockItemsJson || ""
            // A write that already matches the loaded items must not rebuild
            // the dock with an identical list.
            if (raw !== JSON.stringify(root.dockItems)) {
                root.dockItems = root.withResolvedDefaultApplications(Logic.loadItems(raw))
            }
            root.scheduleDynamicApplicationsMarker()
            root.scheduleRecentApplicationsPlacement()
            if (root.runtimeService) {
                root.runtimeService.persistDockItemsJson(raw, root.configInstanceId())
            }
            if (root.trashIntegration) {
                root.trashIntegration.refresh()
            }
            root.configurationChanged()
        }
    }

    Connections {
        target: root.trashIntegration

        function onStateChanged(hasItems) {
            root.trashHasItems = hasItems
        }
    }

    Component.onCompleted: {
        const raw = Plasmoid.configuration.dockItemsJson || ""
        // Category containers shipped with the defaults are filled from the
        // installed launchers once, on the first install, so the end user sees
        // the capability working with the applications of their own machine.
        // Everything resolves before the items are exposed, because replacing
        // an already loaded list would rebuild the whole dock.
        const seed = root.seedCategoryItems(Logic.loadItems(raw), raw)
        root.dockItems = seed.items
        root.dockItemsLoaded = true
        root.scheduleDynamicApplicationsMarker()
        root.scheduleRecentApplicationsPlacement()
        if (root.trashIntegration) {
            root.trashIntegration.refresh()
        }
        if (seed.changed) {
            root.persistItems(root.dockItems)
        }
    }

    // Seeding is only valid while the stored configuration is still empty,
    // which is what marks a first install. An empty answer keeps the shipped
    // fallback list, so a container is never left blank, and the seeded list
    // becomes a normal editable container.
    //
    // This is also the single place where a launcher role is resolved: the
    // items are exposed once, so resolving them here keeps the dock from
    // rebuilding its delegates with an identical list.
    function seedCategoryItems(items, storedJson) {
        const resolvedItems = root.withResolvedDefaultApplications(items)
        const result = { "items": resolvedItems, "changed": false }
        if (String(storedJson || "").length > 0 || !root.systemDiscovery
                || !(resolvedItems instanceof Array)) {
            return result
        }

        const seeded = []
        for (let index = 0; index < resolvedItems.length; index++) {
            const item = resolvedItems[index]
            if (!item || item.type !== "folder"
                    || item.sourceType !== "category"
                    || String(item.sourceCategory || "").length === 0) {
                seeded.push(item)
                continue
            }

            const resolved = root.systemDiscovery.applicationsForCategory(
                String(item.sourceCategory))
            if (!(resolved instanceof Array) || resolved.length === 0) {
                seeded.push(item)
                continue
            }

            const next = JSON.parse(JSON.stringify(item))
            next.apps = resolved
            next.sourceType = "manual"
            seeded.push(next)
            result.changed = true
        }

        result.items = seeded
        return result
    }

    function configInstanceId() {
        let value = ""
        try {
            if (Plasmoid && Plasmoid.id !== undefined && Plasmoid.id !== null) {
                value = String(Plasmoid.id)
            }
        } catch (error) {
            value = ""
        }
        if (value.length === 0 || value === "undefined" || value === "null") {
            return "default"
        }
        return value.replace(/[^A-Za-z0-9_.-]/g, "_")
    }

    function runCommand(command) {
        if (root.runtimeService) {
            root.runtimeService.launchCommand(command)
        }
    }

    // Opens a folder with the user's file manager. The path may carry a leading
    // tilde, which the native side resolves against the home directory.
    function openLocation(path) {
        const requestedPath = String(path || "").trim()
        if (requestedPath.length === 0 || !root.systemDiscovery) {
            return
        }
        root.systemDiscovery.openLocation(requestedPath)
    }

    function launchDockItem(item) {
        if (item && item.type === "trash") {
            if (root.trashIntegration) {
                root.trashIntegration.openTrash()
            } else {
                console.warn("Punchi Dock: Trash integration is unavailable.")
            }
            return
        }

        const roleApplication = root.defaultApplicationRole(item)
        if (roleApplication) {
            if (roleApplication.storageId) {
                root.systemDiscovery.launchApplication(roleApplication.storageId)
            } else {
                console.warn("Punchi Dock: No application handles this launcher type.")
            }
            return
        }

        if (item && item.storageId && root.systemDiscovery) {
            root.systemDiscovery.launchApplication(item.storageId)
        } else if (item && item.type === "app" && item.command
                && root.systemDiscovery
                && root.systemDiscovery.launchApplicationByCommand(item.command)) {
            return
        } else if (item && item.url && root.systemDiscovery) {
            root.systemDiscovery.openUrl(item.url)
        } else {
            Logic.launchItem(item, root.runCommand)
        }
    }

    function handleDockItemActivation(item) {
        if (!item || item.type !== "app" || !root.taskController) {
            root.launchDockItem(item)
            return
        }

        const taskState = root.taskController.taskStateForDockItem(item)
        if (taskState.count > 1) {
            root.taskController.activatePreferredTaskRow(taskState.rows)
            return
        }
        if (taskState.firstRow >= 0) {
            root.taskController.activateTaskRow(taskState.firstRow)
            return
        }

        root.launchDockItem(item)
    }

    function handleDockItemMiddleClick(item) {
        if (!item || item.type !== "app" || !root.taskController) {
            return
        }

        const taskState = root.taskController.taskStateForDockItem(item)
        if (taskState.firstRow < 0) {
            return
        }

        // The Icons-only Task Manager default: a middle click opens a new window.
        root.taskController.requestNewInstanceForTaskRow(taskState.firstRow)
    }

    function validateDroppedUrls(urls) {
        if (!root.systemDiscovery) {
            return {
                "accepted": false,
                "errorCode": "applicationUnavailable",
                "urls": []
            }
        }
        return root.systemDiscovery.validateDroppedUrls(urls || [])
    }

    function validateApplicationLauncherDrop(urls) {
        if (!root.systemDiscovery
                || typeof root.systemDiscovery.validateApplicationLauncherDrop
                    !== "function") {
            return {
                "accepted": false,
                "errorCode": "applicationUnavailable"
            }
        }
        return root.systemDiscovery.validateApplicationLauncherDrop(urls || [])
    }

    function handleApplicationUrlsDrop(item, taskRows, urls) {
        const validation = root.validateDroppedUrls(urls)
        if (!validation.accepted) {
            return validation
        }

        const rows = taskRows || []
        if (rows.length > 0) {
            if (root.taskController
                    && root.taskController.openUrlsWithTaskRows(rows, validation.urls)) {
                return {
                    "accepted": true,
                    "errorCode": "",
                    "urls": validation.urls
                }
            }
            return {
                "accepted": false,
                "errorCode": "applicationUnavailable",
                "urls": []
            }
        }

        if (!item || !root.systemDiscovery) {
            return {
                "accepted": false,
                "errorCode": "applicationUnavailable",
                "urls": []
            }
        }

        const applicationId = String(item.storageId || item.appId || "")
        const command = String(item.command || "")
        const launcherUrl = String(item.url || "")
        if (!root.systemDiscovery.launchApplicationWithUrls(
                applicationId, command, launcherUrl, validation.urls)) {
            return {
                "accepted": false,
                "errorCode": "applicationUnavailable",
                "urls": []
            }
        }
        return {
            "accepted": true,
            "errorCode": "",
            "urls": validation.urls
        }
    }

    function persistItems(items) {
        const raw = JSON.stringify(items)
        if (raw.length > Logic.maximumDockItemsJsonLength) {
            console.warn("Punchi Dock: Refused to persist an oversized dock configuration.")
            return false
        }
        Plasmoid.configuration.dockItemsJson = raw
        if (root.runtimeService) {
            return root.runtimeService.persistDockItemsJson(raw, root.configInstanceId())
        }
        return true
    }

    function syncDockItemsConfiguration() {
        if (!root.persistItems(root.dockItems)) { return false }
        root.rememberRecentApplicationsPosition()
        return true
    }

    function rememberRecentApplicationsPosition() {
        const position = RecentPlacement.capture(root.dockItems)
        if (position && position !== root.recentApplicationsPosition) {
            Plasmoid.configuration.recentApplicationsPosition = position
            const writeConfig = Plasmoid.configuration.writeConfig
            writeConfig()
        }
    }

    function scheduleRecentApplicationsPlacement() {
        if (root.dockItemsLoaded) { recentPlacementTimer.restart() }
    }

    function synchronizeRecentApplicationsPlacement() {
        if (!root.dockItemsLoaded) { return false }
        const previousItems = root.dockItems
        const update = RecentPlacement.reconcile(previousItems,
            root.recentApplicationsEnabled, root.recentApplicationsPosition,
            Logic.maximumDockItemCount)
        if (update.changed) {
            root.dockItems = update.items
            if (!root.persistItems(root.dockItems)) {
                root.dockItems = previousItems
                console.warn("Punchi Dock: Failed to persist the recent-applications position.")
                return false
            }
        }
        if (update.position !== root.recentApplicationsPosition) {
            Plasmoid.configuration.recentApplicationsPosition = update.position
            const writeConfig = Plasmoid.configuration.writeConfig
            writeConfig()
        }
        return update.errorCode.length === 0
    }

    function scheduleDynamicApplicationsMarker() {
        if (root.dockItemsLoaded && root.dynamicApplicationsEnabled) {
            dynamicApplicationsMarkerTimer.restart()
        }
    }

    function ensureDynamicApplicationsMarker() {
        if (!root.dockItemsLoaded || !root.dynamicApplicationsEnabled) {
            return false
        }

        const previousItems = root.dockItems
        const update = Logic.dynamicApplicationsMarkerUpdate(previousItems)
        if (!update.changed) {
            if (update.errorCode === "maximumItemCount") {
                console.warn("Punchi Dock: Cannot add the open-applications marker because the dock item limit was reached.")
            }
            return false
        }

        root.dockItems = update.items
        if (!root.syncDockItemsConfiguration()) {
            root.dockItems = previousItems
            console.warn("Punchi Dock: Failed to persist the open-applications marker.")
            return false
        }
        return true
    }

    function movePersistentItem(sourceIndex, targetIndex, expectedItemText) {
        const source = Number(sourceIndex)
        const target = Number(targetIndex)
        if (!Number.isInteger(source) || !Number.isInteger(target)
                || source < 0 || source >= root.dockItems.length
                || target < 0 || target >= root.dockItems.length) {
            return false
        }
        const expected = String(expectedItemText || "")
        if (expected.length === 0
                || root.canonicalJsonText(root.dockItems[source]) !== expected) {
            return false
        }
        if (source === target) {
            return true
        }

        const previousItems = root.dockItems
        const result = ConfigItemsJS.moveItem(previousItems, source, target)
        if (!result || !(result.items instanceof Array)) {
            return false
        }
        root.dockItems = result.items
        if (!root.syncDockItemsConfiguration()) {
            root.dockItems = previousItems
            return false
        }
        itemTransitionTimer.restart()
        return true
    }

    function punchiMenuLayoutPersistenceResult(success, errorCode, currentJson) {
        return {
            "success": success,
            "errorCode": String(errorCode || ""),
            "currentJson": String(currentJson || ""),
            "changed": false,
            "rolledBack": false
        }
    }

    function emptyPunchiMenuApplicationLayout() {
        return {
            "version": 1,
            "nodes": []
        }
    }

    function clonedJsonObject(value) {
        if (!value || typeof value !== "object" || Array.isArray(value)) {
            return null
        }
        try {
            return JSON.parse(JSON.stringify(value))
        } catch (error) {
            return null
        }
    }

    function sortedJsonValue(value, depth) {
        if (depth > 8) {
            throw new Error("nested-json-limit")
        }
        if (value instanceof Array) {
            const result = []
            for (let index = 0; index < value.length; index++) {
                result.push(root.sortedJsonValue(value[index], depth + 1))
            }
            return result
        }
        if (value && typeof value === "object") {
            const keys = Object.keys(value).sort()
            if (keys.length > 2048) {
                throw new Error("object-key-limit")
            }
            const result = {}
            for (let index = 0; index < keys.length; index++) {
                const key = keys[index]
                result[key] = root.sortedJsonValue(value[key], depth + 1)
            }
            return result
        }
        return value
    }

    function canonicalJsonText(value) {
        try {
            return JSON.stringify(root.sortedJsonValue(value, 0))
        } catch (error) {
            return ""
        }
    }

    function punchiMenuItemIndex(items) {
        const source = items instanceof Array ? items : []
        for (let index = 0; index < source.length; index++) {
            if (source[index] && source[index].type === "punchimenu") {
                return index
            }
        }
        return -1
    }

    function controlCenterItemIndex(items) {
        const source = items instanceof Array ? items : []
        for (let index = 0; index < source.length; index++) {
            if (source[index] && source[index].type === "control-center") {
                return index
            }
        }
        return -1
    }

    function setControlCenterMode(mode) {
        const itemIndex = root.controlCenterItemIndex(root.dockItems)
        if (itemIndex < 0) {
            return false
        }
        const nextItem = root.clonedJsonObject(root.dockItems[itemIndex])
        if (nextItem === null) {
            return false
        }
        nextItem.controlCenterMode =
            ConfigItemsJS.normalizedControlCenterMode(mode)
        ConfigItemsJS.pruneControlCenter(nextItem)

        const currentText = root.canonicalJsonText(root.dockItems[itemIndex])
        const nextText = root.canonicalJsonText(nextItem)
        if (nextText.length === 0) {
            return false
        }
        if (currentText === nextText) {
            return true
        }

        const previousItems = root.dockItems
        const nextItems = root.dockItems.slice()
        nextItems[itemIndex] = nextItem
        root.dockItems = nextItems
        if (!root.syncDockItemsConfiguration()) {
            root.dockItems = previousItems
            return false
        }
        return true
    }

    function setPunchiMenuValue(fieldName, value) {
        const allowedFields = {
            "menuMode": true,
            "normalBlurEnabled": true,
            "normalBackgroundOpacityPercent": true,
            "normalFloatingLabelShorteningEnabled": true,
            "normalFloatingLabelVisibleCharacters": true,
            "normalFloatingTextShadowsEnabled": true,
            "normalFloatingTextShadowPercent": true,
            "fullScreenBlurEnabled": true,
            "fullScreenBackgroundOpacityPercent": true,
            "showDistributionName": true,
            "showPageNavigationArrows": true,
            "showApplicationLabels": true,
            "hoverAnimation": true,
            "sortApplicationsAlphabetically": true,
            "fullScreenApplicationOrder": true,
            "fullScreenCloseButtonPosition": true,
            "gridIconScalePercent": true,
            "favoriteIconScalePercent": true,
            "normalFolderMaximumColumns": true,
            "normalFolderMaximumRows": true,
            "normalPlacementMode": true,
            "normalPanelDistancePercent": true,
            "normalWidthPercent": true,
            "normalHeightPercent": true,
            "normalShowCategories": true,
            "normalCategoryGrouping": true,
            "compactBlurEnabled": true,
            "compactBackgroundOpacityPercent": true,
            "compactShowQuickLaunchers": true,
            "fullScreenFolderMaximumColumns": true,
            "fullScreenFolderMaximumRows": true,
            "fullScreenGridColumns": true,
            "fullScreenGridRows": true
        }
        const normalizedFieldName = String(fieldName || "")
        if (allowedFields[normalizedFieldName] !== true) {
            return false
        }

        const itemIndex = root.punchiMenuItemIndex(root.dockItems)
        if (itemIndex < 0) {
            return false
        }
        const nextItem = root.clonedJsonObject(root.dockItems[itemIndex])
        if (nextItem === null) {
            return false
        }
        nextItem[normalizedFieldName] = value
        ConfigItemsJS.prunePunchiMenu(nextItem)

        const currentText = root.canonicalJsonText(root.dockItems[itemIndex])
        const nextText = root.canonicalJsonText(nextItem)
        if (nextText.length === 0) {
            return false
        }
        if (currentText === nextText) {
            return true
        }

        const previousItems = root.dockItems
        const nextItems = root.dockItems.slice()
        nextItems[itemIndex] = nextItem
        root.dockItems = nextItems
        if (!root.syncDockItemsConfiguration()) {
            root.dockItems = previousItems
            return false
        }
        return true
    }

    function setFolderLayout(targetIndex, layout, expectedFolderText) {
        const index = Number(targetIndex)
        if (!Number.isInteger(index) || index < 0
                || index >= root.dockItems.length) {
            return false
        }

        const expectedText = String(expectedFolderText || "")
        const currentFolder = root.dockItems[index]
        if (expectedText.length === 0
                || root.canonicalJsonText(currentFolder) !== expectedText) {
            return false
        }

        const update = ConfigItemsJS.setFolderLayout(
            root.dockItems, index, String(layout || ""))
        if (!update.changed) {
            return update.status === "unchanged"
        }

        if (!root.persistenceAdapter
                || typeof root.persistenceAdapter.commitDockItemsJson
                    !== "function") {
            return false
        }

        let candidateRaw = ""
        try {
            candidateRaw = JSON.stringify(update.items)
        } catch (error) {
            return false
        }
        if (candidateRaw.length > Logic.maximumDockItemsJsonLength) {
            return false
        }

        const expectedRaw = String(Plasmoid.configuration.dockItemsJson || "")
        const persistenceResult = root.persistenceAdapter.commitDockItemsJson(
            expectedRaw, candidateRaw)
        if (!persistenceResult || !persistenceResult.success) {
            return false
        }

        root.dockItems = update.items
        if (root.runtimeService) {
            root.runtimeService.persistDockItemsJson(
                candidateRaw, root.configInstanceId())
        }
        root.configurationChanged()
        return true
    }

    function setFolderSortMode(targetIndex, sortMode, expectedFolderText) {
        const index = Number(targetIndex)
        if (!Number.isInteger(index) || index < 0
                || index >= root.dockItems.length) {
            return false
        }

        const expectedText = String(expectedFolderText || "")
        const currentFolder = root.dockItems[index]
        if (expectedText.length === 0
                || root.canonicalJsonText(currentFolder) !== expectedText) {
            return false
        }

        const update = ConfigItemsJS.setFolderSortMode(
            root.dockItems, index, String(sortMode || ""))
        if (!update.changed) {
            return update.status === "unchanged"
        }

        if (!root.persistenceAdapter
                || typeof root.persistenceAdapter.commitDockItemsJson
                    !== "function") {
            return false
        }

        let candidateRaw = ""
        try {
            candidateRaw = JSON.stringify(update.items)
        } catch (error) {
            return false
        }
        if (candidateRaw.length > Logic.maximumDockItemsJsonLength) {
            return false
        }

        const expectedRaw = String(Plasmoid.configuration.dockItemsJson || "")
        const persistenceResult = root.persistenceAdapter.commitDockItemsJson(
            expectedRaw, candidateRaw)
        if (!persistenceResult || !persistenceResult.success) {
            return false
        }

        root.dockItems = update.items
        if (root.runtimeService) {
            root.runtimeService.persistDockItemsJson(
                candidateRaw, root.configInstanceId())
        }
        root.configurationChanged()
        return true
    }

    function commitDockItemsUpdate(update) {
        if (!update || !update.changed) {
            return !!update && update.status === "unchanged"
        }

        if (!root.persistenceAdapter
                || typeof root.persistenceAdapter.commitDockItemsJson
                    !== "function") {
            return false
        }

        let candidateRaw = ""
        try {
            candidateRaw = JSON.stringify(update.items)
        } catch (error) {
            return false
        }
        if (candidateRaw.length > Logic.maximumDockItemsJsonLength) {
            return false
        }

        const expectedRaw = String(Plasmoid.configuration.dockItemsJson || "")
        const persistenceResult = root.persistenceAdapter.commitDockItemsJson(
            expectedRaw, candidateRaw)
        if (!persistenceResult || !persistenceResult.success) {
            return false
        }

        root.dockItems = update.items
        if (root.runtimeService) {
            root.runtimeService.persistDockItemsJson(
                candidateRaw, root.configInstanceId())
        }
        root.configurationChanged()
        return true
    }

    // The menu row carries `sync: true` when the choice has to freeze the
    // listing the container shows right now, and `sync: false` when the
    // container follows the folder again. The flag is named `freeze` here
    // because the payload name does not describe what the value means.
    function setFolderSyncFolder(targetIndex, freeze, expectedFolderText) {
        const index = Number(targetIndex)
        if (!Number.isInteger(index) || index < 0
                || index >= root.dockItems.length) {
            return false
        }

        const expectedText = String(expectedFolderText || "")
        const currentFolder = root.dockItems[index]
        if (expectedText.length === 0
                || root.canonicalJsonText(currentFolder) !== expectedText) {
            return false
        }

        if (freeze !== true) {
            return root.commitDockItemsUpdate(
                ConfigItemsJS.setFolderSyncFolder(root.dockItems, index, true))
        }

        // Freezing keeps what the folder shows right now, so the listing is read
        // before the choice is stored. A failed read leaves the container synced.
        const folderPath = String(currentFolder.sourcePath || "").trim()
        if (folderPath.length === 0 || !root.systemDiscovery
                || typeof root.systemDiscovery.requestFolderEntries
                    !== "function") {
            return false
        }
        root.pendingFolderFreeze = {
            "index": index,
            "expectedFolderText": expectedText
        }
        root.systemDiscovery.requestFolderEntries(folderPath)
        return true
    }

    function completePendingFolderFreeze(entries) {
        const pending = root.pendingFolderFreeze
        if (!pending) {
            return
        }
        root.pendingFolderFreeze = null
        const target = root.dockItems[pending.index]
        if (!target
                || root.canonicalJsonText(target) !== pending.expectedFolderText) {
            return
        }
        root.commitDockItemsUpdate(ConfigItemsJS.freezeFolderWithSnapshot(
            root.dockItems, pending.index, entries))
    }

    function cancelPendingFolderFreeze() {
        root.pendingFolderFreeze = null
    }

    function setFolderBrowseSubfolders(targetIndex, enabled, expectedFolderText) {
        const index = Number(targetIndex)
        if (!Number.isInteger(index) || index < 0
                || index >= root.dockItems.length) {
            return false
        }

        const expectedText = String(expectedFolderText || "")
        const currentFolder = root.dockItems[index]
        if (expectedText.length === 0
                || root.canonicalJsonText(currentFolder) !== expectedText) {
            return false
        }

        const update = ConfigItemsJS.setFolderBrowseSubfolders(
            root.dockItems, index, enabled === true)
        if (!update.changed) {
            return update.status === "unchanged"
        }

        if (!root.persistenceAdapter
                || typeof root.persistenceAdapter.commitDockItemsJson
                    !== "function") {
            return false
        }

        let candidateRaw = ""
        try {
            candidateRaw = JSON.stringify(update.items)
        } catch (error) {
            return false
        }
        if (candidateRaw.length > Logic.maximumDockItemsJsonLength) {
            return false
        }

        const expectedRaw = String(Plasmoid.configuration.dockItemsJson || "")
        const persistenceResult = root.persistenceAdapter.commitDockItemsJson(
            expectedRaw, candidateRaw)
        if (!persistenceResult || !persistenceResult.success) {
            return false
        }

        root.dockItems = update.items
        if (root.runtimeService) {
            root.runtimeService.persistDockItemsJson(
                candidateRaw, root.configInstanceId())
        }
        root.configurationChanged()
        return true
    }

    // `rows` is how many entries the fan shows before its opening row. Zero
    // removes the container override, so it follows the dock value again.
    function setFolderFanVisibleRows(targetIndex, rows, expectedFolderText) {
        const index = Number(targetIndex)
        if (!Number.isInteger(index) || index < 0
                || index >= root.dockItems.length) {
            return false
        }

        const expectedText = String(expectedFolderText || "")
        const currentFolder = root.dockItems[index]
        if (expectedText.length === 0
                || root.canonicalJsonText(currentFolder) !== expectedText) {
            return false
        }

        return root.commitDockItemsUpdate(ConfigItemsJS.setFolderFanVisibleRows(
            root.dockItems, index, rows))
    }

    // `value` is `true` or `false` for a container choice, or `null` to follow
    // the dock value again.
    function setFolderFanScroll(targetIndex, value, expectedFolderText) {
        const index = Number(targetIndex)
        if (!Number.isInteger(index) || index < 0
                || index >= root.dockItems.length) {
            return false
        }

        const expectedText = String(expectedFolderText || "")
        const currentFolder = root.dockItems[index]
        if (expectedText.length === 0
                || root.canonicalJsonText(currentFolder) !== expectedText) {
            return false
        }

        return root.commitDockItemsUpdate(ConfigItemsJS.setFolderFanScroll(
            root.dockItems, index, value))
    }

    function punchiMenuApplicationLayout() {
        const itemIndex = root.punchiMenuItemIndex(root.dockItems)
        if (itemIndex < 0) {
            return root.emptyPunchiMenuApplicationLayout()
        }
        const item = root.dockItems[itemIndex]
        if (item.applicationLayout === undefined) {
            return root.emptyPunchiMenuApplicationLayout()
        }
        const layout = root.clonedJsonObject(item.applicationLayout)
        return layout === null
            ? { "version": -1, "nodes": [] }
            : layout
    }

    function commitPunchiMenuApplicationLayout(expectedDocument, nextDocument) {
        if (!root.persistenceAdapter) {
            return root.punchiMenuLayoutPersistenceResult(
                false, "persistence-adapter-unavailable", "")
        }

        const expectedLayout = root.clonedJsonObject(expectedDocument)
        const candidateLayout = root.clonedJsonObject(nextDocument)
        if (expectedLayout === null || candidateLayout === null) {
            return root.punchiMenuLayoutPersistenceResult(
                false, "invalid-application-layout", "")
        }

        const expectedRaw = String(Plasmoid.configuration.dockItemsJson || "")
        let sourceItems = null
        if (expectedRaw.trim().length === 0) {
            try {
                sourceItems = JSON.parse(JSON.stringify(root.dockItems))
            } catch (error) {
                sourceItems = null
            }
        } else {
            try {
                sourceItems = JSON.parse(expectedRaw)
            } catch (error) {
                sourceItems = null
            }
        }
        if (!(sourceItems instanceof Array) || sourceItems.length > 512) {
            return root.punchiMenuLayoutPersistenceResult(
                false, "invalid-dock-configuration", expectedRaw)
        }

        const itemIndex = root.punchiMenuItemIndex(sourceItems)
        if (itemIndex < 0) {
            return root.punchiMenuLayoutPersistenceResult(
                false, "punchimenu-item-unavailable", expectedRaw)
        }

        const currentItem = sourceItems[itemIndex]
        let currentLayout = root.emptyPunchiMenuApplicationLayout()
        if (currentItem.applicationLayout !== undefined) {
            currentLayout = root.clonedJsonObject(currentItem.applicationLayout)
            if (currentLayout === null) {
                return root.punchiMenuLayoutPersistenceResult(
                    false, "invalid-application-layout", expectedRaw)
            }
        }
        const currentLayoutText = root.canonicalJsonText(currentLayout)
        const expectedLayoutText = root.canonicalJsonText(expectedLayout)
        if (currentLayoutText.length === 0
                || currentLayoutText !== expectedLayoutText) {
            return root.punchiMenuLayoutPersistenceResult(
                false, "layout-conflict", expectedRaw)
        }

        const nextItem = root.clonedJsonObject(currentItem)
        if (nextItem === null) {
            return root.punchiMenuLayoutPersistenceResult(
                false, "invalid-punchimenu-item", expectedRaw)
        }
        nextItem.applicationLayout = candidateLayout
        sourceItems[itemIndex] = nextItem

        let candidateRaw = ""
        try {
            candidateRaw = JSON.stringify(sourceItems)
        } catch (error) {
            return root.punchiMenuLayoutPersistenceResult(
                false, "invalid-dock-configuration", expectedRaw)
        }
        if (candidateRaw.length > Logic.maximumDockItemsJsonLength) {
            return root.punchiMenuLayoutPersistenceResult(
                false, "dock-configuration-too-large", expectedRaw)
        }

        return root.persistenceAdapter.commitDockItemsJson(
            expectedRaw, candidateRaw)
    }

    function normalizedPunchiMenuHiddenApplicationId(value) {
        const storageId = String(value || "").trim()
        if (storageId.length === 0 || storageId.length > 512
                || /[\u0000-\u001f\u007f]/.test(storageId)) {
            return ""
        }
        return storageId
    }

    function punchiMenuHiddenApplicationIds(item) {
        const source = item && item.hiddenApplicationIds instanceof Array
            ? item.hiddenApplicationIds
            : []
        const result = []
        const seen = {}
        for (let index = 0; index < source.length && result.length < 512; index++) {
            const storageId = root.normalizedPunchiMenuHiddenApplicationId(source[index])
            const comparisonKey = "#" + storageId
            if (storageId.length === 0 || seen[comparisonKey] === true) {
                continue
            }
            seen[comparisonKey] = true
            result.push(storageId)
        }
        return result
    }

    function setPunchiMenuApplicationHidden(storageId, hidden) {
        const normalizedId = root.normalizedPunchiMenuHiddenApplicationId(storageId)
        if (normalizedId.length === 0) {
            return false
        }

        let punchiMenuIndex = -1
        for (let index = 0; index < root.dockItems.length; index++) {
            if (root.dockItems[index] && root.dockItems[index].type === "punchimenu") {
                punchiMenuIndex = index
                break
            }
        }
        if (punchiMenuIndex < 0) {
            return false
        }

        const currentItem = root.dockItems[punchiMenuIndex]
        const currentIds = root.punchiMenuHiddenApplicationIds(currentItem)
        const comparisonKey = normalizedId
        const nextIds = []
        let alreadyHidden = false
        for (let index = 0; index < currentIds.length; index++) {
            const currentId = currentIds[index]
            if (currentId === comparisonKey) {
                alreadyHidden = true
                if (!hidden) {
                    continue
                }
            }
            nextIds.push(currentId)
        }
        if (hidden && !alreadyHidden) {
            if (nextIds.length >= 512) {
                return false
            }
            nextIds.push(normalizedId)
        }
        if ((hidden && alreadyHidden) || (!hidden && !alreadyHidden)) {
            return true
        }

        const nextItem = JSON.parse(JSON.stringify(currentItem))
        if (nextIds.length > 0) {
            nextItem.hiddenApplicationIds = nextIds
        } else {
            delete nextItem.hiddenApplicationIds
        }
        const previousItems = root.dockItems
        const nextItems = root.dockItems.slice()
        nextItems[punchiMenuIndex] = nextItem
        root.dockItems = nextItems
        if (!root.syncDockItemsConfiguration()) {
            root.dockItems = previousItems
            return false
        }
        return true
    }

    function pinTaskToDock(descriptor) {
        if (!root.taskController || !descriptor
                || String(descriptor.storageId || "").trim().length === 0
                || root.taskController.dockContainsPinDescriptor(descriptor)) {
            return false
        }

        const pinnedItem = {
            "type": "app",
            // qmllint disable unqualified
            "name": String(descriptor.name || i18n("Application")),
            // qmllint enable unqualified
            "icon": String(descriptor.icon || "application-x-executable"),
            "storageId": String(descriptor.storageId),
            "appId": String(descriptor.appId || "")
        }
        const command = String(descriptor.command || "").trim()
        if (command.length > 0) {
            pinnedItem.command = command
        }
        root.recentlyTransitionedAppId = root.taskController.normalizeApplicationId(
            descriptor.appId || descriptor.storageId || "")
        root.recentlyTransitionedLauncherUrl = root.taskController.normalizeLauncherUrl(
            "applications:" + descriptor.storageId)
        itemTransitionTimer.restart()
        root.dockItems = root.dockItems.concat([pinnedItem])
        root.syncDockItemsConfiguration()
        return true
    }

    // Translation functions are provided by the plasmoid context.
    // qmllint disable unqualified
    function operationResult(success, status, applicationName) {
        const name = String(applicationName || "").trim()
        let message = ""
        switch (status) {
        case "pinned":
            message = i18nc("@info:status", "%1 was pinned to the Dock.", name)
            break
        case "moved":
            message = i18nc("@info:status", "%1 was moved on the Dock.", name)
            break
        case "unpinned":
            message = i18nc("@info:status", "%1 was removed from the Dock.", name)
            break
        case "created":
            message = i18nc("@info:status", "A desktop shortcut for %1 was created.", name)
            break
        case "already-exists":
            message = i18nc("@info:status", "A desktop shortcut for %1 already exists.", name)
            break
        case "ambiguous":
            message = i18nc("@info:status", "The application identity is ambiguous.")
            break
        case "not-found":
            message = i18nc("@info:status", "The application could not be resolved.")
            break
        case "persist-failed":
            message = i18nc("@info:status", "The Dock configuration could not be saved.")
            break
        case "invalid-source":
        case "invalid-target":
            message = i18nc("@info:status", "The desktop shortcut source is not safe.")
            break
        case "desktop-unavailable":
            message = i18nc("@info:status", "The desktop folder is not available.")
            break
        case "permissions-failed":
            message = i18nc("@info:status", "The desktop shortcut permissions could not be set.")
            break
        case "read-failed":
        case "write-failed":
            message = i18nc("@info:status", "The desktop shortcut could not be written.")
            break
        default:
            message = i18nc("@info:status", "The requested application action could not be completed.")
            break
        }
        return { "success": !!success, "status": String(status || "failed"), "message": message }
    }

    function containerApplicationDropResult(success, status, applicationName,
            containerName, container) {
        const appName = String(applicationName || "").trim()
        const targetName = String(containerName || "").trim().length > 0
            ? String(containerName).trim()
            : i18nc("@title", "Container")
        let message = ""
        switch (status) {
        case "added":
            message = i18nc("@info:status", "%1 was added to %2.",
                appName, targetName)
            break
        case "duplicate":
            message = i18nc("@info:status", "%1 is already in %2.",
                appName, targetName)
            break
        case "managed-container":
            message = i18nc("@info:status",
                "%1 is updated automatically. Change its content source to Manual before adding applications.",
                targetName)
            break
        case "invalid-application":
            message = i18nc("@info:status",
                "The dropped launcher could not be resolved safely.")
            break
        case "invalid-target":
            message = i18nc("@info:status",
                "The target container changed before the application could be added.")
            break
        case "persist-failed":
            message = i18nc("@info:status",
                "The Dock configuration could not be saved.")
            break
        default:
            message = i18nc("@info:status",
                "The application could not be added to the container.")
            break
        }
        return {
            "success": !!success,
            "status": String(status || "failed"),
            "message": message,
            "container": container || null
        }
    }
    // qmllint enable unqualified

    function resolveApplication(storageId, command) {
        if (!root.systemDiscovery || typeof root.systemDiscovery.resolveApplication !== "function") {
            return { "resolved": false, "status": "unavailable" }
        }
        return root.systemDiscovery.resolveApplication(
            String(storageId || ""), String(command || ""), "")
    }

    function mimeTypeList(value) {
        const entries = value instanceof Array ? value : String(value || "").split(/\s+/)
        const types = []
        for (let index = 0; index < entries.length; index++) {
            const entry = String(entries[index] || "").trim()
            if (entry.length > 0) {
                types.push(entry)
            }
        }
        return types
    }

    // A Dock item that declares `defaultMimeTypes` is a role, not an
    // application: the session decides which application fills it, so a first
    // run never pins a browser the distribution did not choose.
    function defaultApplicationRole(item) {
        if (!item || item.type !== "app" || !root.systemDiscovery
                || typeof root.systemDiscovery.defaultApplicationForMimeTypes !== "function") {
            return null
        }
        const mimeTypes = root.mimeTypeList(item.defaultMimeTypes)
        if (mimeTypes.length === 0) {
            return null
        }
        const resolved = root.systemDiscovery.defaultApplicationForMimeTypes(mimeTypes)
        return resolved && resolved.resolved ? resolved : null
    }

    // Resolves the role in memory only. The stored item keeps its MIME types,
    // so the launcher follows a later change of the system default instead of
    // freezing the application that happened to be preferred at first run.
    function withResolvedDefaultApplications(items) {
        if (!(items instanceof Array)) {
            return items
        }
        let changed = false
        const resolvedItems = items.map(function(item) {
            const resolved = root.defaultApplicationRole(item)
            if (!resolved) {
                return item
            }
            changed = true
            const role = JSON.parse(JSON.stringify(item))
            if (!role.name || role.name === "Browser") {
                role.name = String(resolved.name || role.name || "")
            }
            if (!role.icon || role.icon === "internet-web-browser") {
                role.icon = String(resolved.icon || role.icon || "")
            }
            role.storageId = String(resolved.storageId || "")
            role.appId = String(resolved.appId || "")
            role.launcherUrl = String(resolved.launcherUrl || "")
            return role
        })
        return changed ? resolvedItems : items
    }

    function findDockItemIndexForResolvedApplication(resolved) {
        if (!resolved || !resolved.resolved) {
            return -1
        }
        const targetStorageId = String(resolved.storageId || "").toLowerCase()
        const targetAppId = String(resolved.appId || "").toLowerCase()
        for (let i = 0; i < root.dockItems.length; i++) {
            const item = root.dockItems[i]
            if (!item || (item.type && item.type !== "app")) {
                continue
            }
            const itemResolution = root.resolveApplication(
                item.storageId || item.appId || "", item.command || "")
            if (!itemResolution || !itemResolution.resolved) {
                continue
            }
            const itemStorageId = String(itemResolution.storageId || "").toLowerCase()
            const itemAppId = String(itemResolution.appId || "").toLowerCase()
            if ((targetStorageId.length > 0 && itemStorageId === targetStorageId)
                    || (targetAppId.length > 0 && itemAppId === targetAppId)) {
                return i
            }
        }
        return -1
    }

    function isAppPinnedToDock(storageId, command) {
        return root.findDockItemIndexForResolvedApplication(
            root.resolveApplication(storageId, command)) >= 0
    }

    function togglePinAppToDock(storageId, name, icon, command) {
        const resolved = root.resolveApplication(storageId, command)
        if (!resolved || !resolved.resolved) {
            return root.operationResult(false, resolved ? resolved.status : "unavailable", name)
        }

        const appName = String(resolved.name || name || resolved.storageId || "")
        const existingIndex = root.findDockItemIndexForResolvedApplication(resolved)
        const previousItems = root.dockItems
        if (existingIndex >= 0) {
            root.dockItems = root.dockItems.slice(0, existingIndex)
                .concat(root.dockItems.slice(existingIndex + 1))
            if (!root.syncDockItemsConfiguration()) {
                root.dockItems = previousItems
                return root.operationResult(false, "persist-failed", appName)
            }
            return root.operationResult(true, "unpinned", appName)
        }

        const pinDescriptor = {
            "type": "app",
            "name": appName,
            "icon": String(resolved.icon || icon || "application-x-executable"),
            "storageId": String(resolved.storageId || ""),
            "appId": String(resolved.appId || ""),
            "command": String(resolved.command || command || ""),
            "launcherUrl": String(resolved.launcherUrl || "")
        }

        root.dockItems = root.dockItems.concat([pinDescriptor])
        if (!root.syncDockItemsConfiguration()) {
            root.dockItems = previousItems
            return root.operationResult(false, "persist-failed", appName)
        }
        return root.operationResult(true, "pinned", appName)
    }

    function pinAppToDockAt(storageId, targetIndex) {
        const resolved = root.resolveApplication(storageId, "")
        if (!resolved || !resolved.resolved) {
            return root.operationResult(false,
                resolved ? resolved.status : "unavailable", storageId)
        }

        const appName = String(resolved.name || resolved.storageId || "")
        const existingIndex = root.findDockItemIndexForResolvedApplication(resolved)
        const boundedTarget = Math.max(0, Math.min(root.dockItems.length,
            Number.isFinite(Number(targetIndex)) ? Math.round(Number(targetIndex)) : root.dockItems.length))
        const previousItems = root.dockItems
        let nextItems = root.dockItems.slice()
        let pinDescriptor = null
        let adjustedTarget = boundedTarget

        if (existingIndex >= 0) {
            pinDescriptor = nextItems[existingIndex]
            nextItems.splice(existingIndex, 1)
            if (existingIndex < adjustedTarget) {
                adjustedTarget--
            }
        } else {
            pinDescriptor = {
                "type": "app",
                "name": appName,
                "icon": String(resolved.icon || "application-x-executable"),
                "storageId": String(resolved.storageId || ""),
                "appId": String(resolved.appId || ""),
                "command": String(resolved.command || ""),
                "launcherUrl": String(resolved.launcherUrl || "")
            }
        }

        adjustedTarget = Math.max(0, Math.min(nextItems.length, adjustedTarget))
        if (existingIndex >= 0 && adjustedTarget === existingIndex) {
            return root.operationResult(true, "moved", appName)
        }
        nextItems.splice(adjustedTarget, 0, pinDescriptor)
        root.dockItems = nextItems
        if (!root.syncDockItemsConfiguration()) {
            root.dockItems = previousItems
            return root.operationResult(false, "persist-failed", appName)
        }

        root.recentlyTransitionedAppId = root.taskController
            ? root.taskController.normalizeApplicationId(
                resolved.appId || resolved.storageId || "")
            : String(resolved.appId || resolved.storageId || "")
        root.recentlyTransitionedLauncherUrl = root.taskController
            ? root.taskController.normalizeLauncherUrl(
                "applications:" + String(resolved.storageId || ""))
            : String(resolved.launcherUrl || "")
        itemTransitionTimer.restart()
        return root.operationResult(true,
            existingIndex >= 0 ? "moved" : "pinned", appName)
    }

    function pinApplicationLauncherAt(urls, targetIndex) {
        const validation = root.validateApplicationLauncherDrop(urls)
        if (!validation.accepted) {
            return root.operationResult(false,
                validation.errorCode || "invalid-source", "")
        }
        return root.pinAppToDockAt(validation.storageId, targetIndex)
    }

    function addApplicationLauncherToContainer(urls, targetIndex,
            expectedContainerText) {
        const validation = root.validateApplicationLauncherDrop(urls)
        if (!validation.accepted) {
            return root.containerApplicationDropResult(false,
                "invalid-application", "", "", null)
        }

        const index = Number(targetIndex)
        const appName = String(validation.name || validation.storageId || "")
        if (!Number.isInteger(index) || index < 0
                || index >= root.dockItems.length) {
            return root.containerApplicationDropResult(false,
                "invalid-target", appName, "", null)
        }

        const currentContainer = root.dockItems[index]
        const containerName = String(currentContainer
            ? currentContainer.name || "" : "")
        const expectedText = String(expectedContainerText || "")
        if (expectedText.length === 0
                || root.canonicalJsonText(currentContainer) !== expectedText) {
            return root.containerApplicationDropResult(false,
                "invalid-target", appName, containerName, currentContainer)
        }

        const update = ConfigItemsJS.addApplicationToManualContainer(
            root.dockItems, index, validation)
        if (!update.changed) {
            return root.containerApplicationDropResult(false,
                update.status, appName, containerName, update.container)
        }
        if (!root.persistenceAdapter
                || typeof root.persistenceAdapter.commitDockItemsJson
                    !== "function") {
            return root.containerApplicationDropResult(false,
                "persist-failed", appName, containerName, currentContainer)
        }

        let candidateRaw = ""
        try {
            candidateRaw = JSON.stringify(update.items)
        } catch (error) {
            return root.containerApplicationDropResult(false,
                "persist-failed", appName, containerName, currentContainer)
        }
        if (candidateRaw.length > Logic.maximumDockItemsJsonLength) {
            return root.containerApplicationDropResult(false,
                "persist-failed", appName, containerName, currentContainer)
        }

        const expectedRaw = String(
            Plasmoid.configuration.dockItemsJson || "")
        const persistenceResult = root.persistenceAdapter.commitDockItemsJson(
            expectedRaw, candidateRaw)
        if (!persistenceResult || !persistenceResult.success) {
            return root.containerApplicationDropResult(false,
                persistenceResult && persistenceResult.errorCode === "conflict"
                    ? "invalid-target" : "persist-failed",
                appName, containerName, currentContainer)
        }
        root.dockItems = update.items
        if (root.runtimeService) {
            root.runtimeService.persistDockItemsJson(
                candidateRaw, root.configInstanceId())
        }
        root.configurationChanged()
        return root.containerApplicationDropResult(true, "added", appName,
            containerName, update.container)
    }

    function pinAppToDesktop(storageId, command) {
        if (root.systemDiscovery && typeof root.systemDiscovery.createDesktopShortcut === "function") {
            const result = root.systemDiscovery.createDesktopShortcut(
                String(storageId || ""), String(command || ""))
            return root.operationResult(!!result.success, result.status,
                result.name || storageId || command)
        }
        return root.operationResult(false, "unavailable", storageId || command)
    }

    function unpinItemFromDock(targetIndex, expectedApplicationId, expectedLauncherUrl) {
        const index = Number(targetIndex)
        if (!Number.isInteger(index) || index < 0 || index >= root.dockItems.length) {
            return false
        }

        const dockItem = root.dockItems[index]
        const actualApplicationId = root.taskController
            ? root.taskController.dockItemApplicationId(dockItem)
            : ""
        const actualLauncherUrl = root.taskController
            ? root.taskController.dockItemLauncherUrl(dockItem)
            : ""
        const normalizedExpectedApplicationId = root.taskController
            ? root.taskController.normalizeApplicationId(expectedApplicationId || "")
            : String(expectedApplicationId || "")
        const normalizedExpectedLauncherUrl = root.taskController
            ? root.taskController.normalizeLauncherUrl(expectedLauncherUrl || "")
            : String(expectedLauncherUrl || "")
        if (normalizedExpectedApplicationId.length > 0
                && actualApplicationId !== normalizedExpectedApplicationId) {
            return false
        }
        if (normalizedExpectedLauncherUrl.length > 0
                && actualLauncherUrl !== normalizedExpectedLauncherUrl) {
            return false
        }

        root.recentlyTransitionedAppId = actualApplicationId
        root.recentlyTransitionedLauncherUrl = actualLauncherUrl
        itemTransitionTimer.restart()
        root.dockItems = root.dockItems.slice(0, index)
            .concat(root.dockItems.slice(index + 1))
        root.syncDockItemsConfiguration()
        return true
    }

    function addQuickNote() {
        const noteItem = {
            "type": "note",
            // qmllint disable unqualified
            "name": i18nc("@title", "Quick Note"),
            // qmllint enable unqualified
            "icon": "knotes",
            "note": "",
            "popupWidth": 380,
            "popupHeight": 260
        }
        root.dockItems = root.dockItems.concat([noteItem])
        root.syncDockItemsConfiguration()
        return noteItem
    }

    function addQuickSeparator() {
        const separatorItem = {
            "type": "separator"
        }
        root.dockItems = root.dockItems.concat([separatorItem])
        root.syncDockItemsConfiguration()
        return separatorItem
    }

    function triggerMinimizeReaction(itemIndex) {
        if (root.minimizeEffect === "none" || itemIndex < 0) {
            return
        }

        root.minimizeReactionTargetIndex = itemIndex
        root.minimizeReactionRevision += 1
    }

    function updateNoteItem(noteItem, noteText, popupWidth, popupHeight, targetIndex) {
        if (!noteItem) {
            return null
        }

        const requestedIndex = Number(targetIndex)
        const hasValidIndex = Number.isInteger(requestedIndex)
            && requestedIndex >= 0
            && requestedIndex < root.dockItems.length
            && root.dockItems[requestedIndex]
            && root.dockItems[requestedIndex].type === "note"
        const updatedItems = []
        let updatedNoteItem = null
        let changed = false
        for (let index = 0; index < root.dockItems.length; index++) {
            let item = root.dockItems[index]
            if ((!changed && hasValidIndex && index === requestedIndex)
                    || (!changed && !hasValidIndex && item === noteItem)) {
                item = Object.assign({}, item, {
                    "note": noteText,
                    "popupWidth": popupWidth,
                    "popupHeight": popupHeight
                })
                updatedNoteItem = item
                changed = true
            }
            updatedItems.push(item)
        }

        if (changed) {
            root.dockItems = updatedItems
            root.syncDockItemsConfiguration()
        }
        return updatedNoteItem
    }

    function removeNoteItemAtIndex(targetIndex) {
        const index = Number(targetIndex)
        if (!Number.isInteger(index) || index < 0 || index >= root.dockItems.length
                || !root.dockItems[index] || root.dockItems[index].type !== "note") {
            return false
        }

        root.dockItems = root.dockItems.slice(0, index)
            .concat(root.dockItems.slice(index + 1))
        root.syncDockItemsConfiguration()
        return true
    }
}
