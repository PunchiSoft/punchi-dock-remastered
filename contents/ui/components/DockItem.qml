pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls as Controls
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.extras as PlasmaExtras
import "../../code/dockDropState.js" as DockDropState
import "../../code/separatorAppearance.js" as SeparatorAppearance
import "punchimenu" as PunchiMenuComponents

Item {
    id: dockItemContainer
    
    property var iconName: ""
    property string itemName: ""
    property string itemCommand: ""
    property int iconSize: 48
    property real timeTextScale: 1.0
    property real dateTextScale: 1.0
    property string separatorStyleSetting: "line"
    property real separatorThicknessSetting: 2
    property real separatorLengthRatioSetting: 0.72
    property real separatorOpacitySetting: 0.34
    property bool separatorGlowSetting: false
    property string separatorAppearanceSourceSetting: "theme"

    readonly property string effectiveIndicatorPosition:
        indicatorPosition === "top" ? "top" : "bottom"

    // qmllint disable unqualified
    readonly property string localizedItemName: {
        if (itemType === "trash" && itemName === "Trash") {
            return i18n("Trash")
        }
        if (itemType === "calendar"
                && (itemName === "Calendar" || itemName === "Calendar/Clock")) {
            return i18n("Calendar/Clock")
        }
        if (itemType === "note" && itemName === "Quick Note") {
            return i18nc("@title", "Quick Note")
        }
        if (itemType === "punchimenu" && (itemName === "PunchiMenu" || !itemName)) {
            return i18nc("@title", "PunchiMenu")
        }
        if (itemType === "control-center"
                && (itemName === "Control Center" || !itemName)) {
            return i18nc("@title", "Control Center")
        }
        if (itemType === "dynamic-applications") {
            return i18nc("@title", "Open applications")
        }
        if (itemType === "recent-applications") {
            return i18nc("@title", "Recent applications")
        }
        return itemName
    }
    // qmllint enable unqualified

    property int itemIndex: -1
    property int hoveredIndex: -1
    
    // Wave animation state.
    property real hoverZoomProgress: 0.0
    property int lastHoveredIndex: -1
    property real lastMouseOffset: 0.0
    property real selectionPulseScale: 1.0
    // Wave geometry follows the original project while preserving smooth transitions.
    property real hoverScaleSetting: 1.65
    property string hoverAnimationMode: "wave"
    property string clickEffect: "none"
    property var clickCollisionController: null
    readonly property bool clickCollisionEligible: visible && enabled
        && !structuralWaveItem && !persistentReorderActive
    readonly property real clickCollisionOffset: !clickCollisionController ? 0
        : clickCollisionController.originItem === dockItemContainer
            ? clickCollisionController.originOffset
        : clickCollisionController.positiveItem === dockItemContainer
            ? clickCollisionController.positiveOffset
        : clickCollisionController.negativeItem === dockItemContainer
            ? clickCollisionController.negativeOffset : 0
    property string windowMinimizeEffect: "none"
    property int taskMinimizedCount: 0
    property int minimizeReactionRevision: 0
    property int minimizeReactionTargetIndex: -1
    property int observedTaskCount: 0
    property int observedTaskMinimizedCount: 0
    property bool taskMinimizedTrackingReady: false
    property bool showItemHoverBackground: true
    property bool iconReflectionEnabled: false
    property real iconReflectionOpacity: 0.22
    property real iconReflectionAvailableExtent: -1
    property bool animateEntry: false
    property bool positionTransitionEnabled: false
    property bool persistentReorderEnabled: false
    property bool persistentPointerReorderEnabled: false
    property bool persistentDirectReorderEnabled: false
    property bool persistentMoveHandleVisible: false
    property bool persistentReorderActive: false
    property bool persistentReorderSource: false
    property bool persistentReorderGroupMember: false
    // Main-axis distance, in pixels, that this delegate travels to preview the
    // slot it will occupy when the dragged item is dropped.
    property real persistentReorderOffset: 0
    property bool persistentReorderOffsetMotionEnabled: false
    property int persistentReorderPosition: 0
    property int persistentReorderItemCount: 0
    property bool persistentDropSettle: false
    property real dropSettleScale: 1.0
    property bool persistentReorderDragActive: false
    property bool persistentReorderDragPending: false
    property string persistentReorderDragImage: ""
    property real persistentReorderPressX: 0
    property real persistentReorderPressY: 0
    // File URL of the launcher, so dropping on the desktop offers copy/link.
    property string dragLauncherUrl: ""
    readonly property var persistentReorderDragMimeData: {
        const data = {
            "application/x-punchi-dock-item":
                String(dockItemContainer.persistentModelIndex)
        }
        if (dockItemContainer.dragLauncherUrl.length > 0) {
            data["text/uri-list"] = dockItemContainer.dragLauncherUrl
        }
        return data
    }
    readonly property int persistentReorderDragThreshold:
        dockItemContainer.layoutController
            && dockItemContainer.layoutController.dragStartDistance > 0
            ? dockItemContainer.layoutController.dragStartDistance : 10
    property int persistentModelIndex: -1
    property bool suppressClickAfterReorder: false
    property bool suppressClickAfterTaskPressActivation: false
    property bool suppressTaskPreviewUntilHoverExit: false
    property bool taskPreviewWasOpenForItem: false
    readonly property bool taskPreviewOpenForItem: {
        const coordinator = taskPopupCoordinator
        return !!(coordinator && coordinator.taskWindowsDialogRef
            && (coordinator.taskWindowsDialogRef.visible
                || coordinator.taskWindowsDialogRef.preparingToShow)
            && coordinator.taskPopupVisualParent === dockItemContainer)
    }
    onTaskPreviewOpenForItemChanged: {
        if (taskPreviewOpenForItem) {
            dockItemContainer.taskPreviewWasOpenForItem = true
        }
    }
    property bool persistentReorderInteractionResetPending: false
    property bool taskPopupTracksVisualArea: false
    property real entryOpacity: 1.0
    property real entryScale: 1.0
    property bool positionAnimationReady: false
    property bool showPersistentLabel: false
    property bool textShadowsEnabled: true
    property bool calendarTextShadowsEnabled: true
    property int labelFontSize: Math.max(10, Math.round(iconSize * 0.22))
    property string indicatorType: "line"
    property string indicatorPosition: "bottom"
    property string indicatorColor: ""
    property int indicatorThickness: 4
    property real indicatorOpacity: 1.0
    property bool windowCountBadgeEnabled: false
    property string windowCountBadgePosition: "top-right"
    property bool middleClickEnabled: false
    readonly property bool middleClickActive: middleClickEnabled
        && itemType === "app"
    property bool windowGroupingEnabled: false
    property string windowCountEmblemColor: ""
    property real windowCountEmblemOpacity: 1.0
    property real windowCountEmblemScale: 1.0
    property var mediaController: null
    property int mediaMainAxisLength: Math.round(Math.max(120,
        Math.min(320, iconSize * 4.2)))
    property bool mediaMotionEnabled: true
    property bool mediaLaunchAvailable: false
    property string mediaDefaultPlayerName: ""
    property string mediaDefaultPlayerIcon: ""
    property string mediaTextMode: "automatic"
    property string mediaDisplayMode: "normal"
    property int mediaAutoCollapseDelaySeconds: 3
    property int dockMotionSpeedPercent: 100
    readonly property int resolvedDockMotionSpeedPercent: Math.max(50,
        Math.min(150, Number.isFinite(dockMotionSpeedPercent)
            ? Math.round(dockMotionSpeedPercent)
            : 100))
    readonly property int dockMotionDuration: Math.round(
        Kirigami.Units.longDuration * 100 / resolvedDockMotionSpeedPercent)
    readonly property int selectionPulseDuration: Math.max(1,
        Math.round(dockMotionDuration * 2.25))
    readonly property real selectionPulsePeakScale:
        Math.max(1.0, hoverScaleSetting)
    readonly property int resolvedMediaAutoCollapseDelaySeconds: Math.max(0,
        Math.min(30, Number.isFinite(mediaAutoCollapseDelaySeconds)
            ? Math.round(mediaAutoCollapseDelaySeconds)
            : 3))
    readonly property real mediaCurrentMainAxisLength: mediaItem
        ? mediaDockItem.currentMainAxisLength
        : mediaMainAxisLength
    property var layoutController: parent
    property var taskPopupCoordinator: null
    property int highQualityIconSize: {
        const targetSize = Math.ceil(iconSize * Math.max(1.0, hoverScaleSetting))
        if (targetSize <= iconSize) {
            return iconSize
        }
        if (targetSize <= 64 && iconSize < 64) return 64
        if (targetSize <= 96) return 96
        if (targetSize <= 128) return 128
        if (targetSize <= 256) return 256
        return Math.min(512, targetSize)
    }
    property real highQualityIconScale: highQualityIconSize > 0 ? iconSize / highQualityIconSize : 1
    readonly property real hoverScaleDelta: Math.max(0.0001, hoverScaleSetting - 1.0)
    readonly property real waveSharedScaleDelta: Math.min(0.50,
        Math.max(0.0, hoverScaleSetting - 1.0))
    readonly property real wavePrimaryScaleDelta: Math.max(0.0,
        hoverScaleSetting - 1.0 - waveSharedScaleDelta)
    readonly property real waveLayoutSpacing: {
        if (!layoutController) {
            return Kirigami.Units.smallSpacing
        }
        const value = verticalPanelMode
            ? Number(layoutController.rowSpacing)
            : Number(layoutController.columnSpacing)
        return Number.isFinite(value) && value >= 0
            ? value : Kirigami.Units.smallSpacing
    }
    readonly property real waveCanonicalItemExtent: verticalPanelMode
        ? iconSize + 12 + (showPersistentLabel ? labelFontSize + 12 : 0)
        : Math.max(iconSize + 12,
            showPersistentLabel ? Math.round(iconSize * 1.85) : 0)
    readonly property real waveItemPitch: Math.max(1,
        (structuralWaveItem
            ? waveCanonicalItemExtent
            : (verticalPanelMode ? height : width)) + waveLayoutSpacing)
    readonly property point waveMappedCenter: {
        // Mapping also depends on the delegate position inside its layout.
        dockItemContainer.x
        dockItemContainer.y
        return layoutController
            ? mapToItem(layoutController, width / 2, height / 2)
            : Qt.point(0, 0)
    }
    readonly property real waveItemCenter: verticalPanelMode
        ? waveMappedCenter.y : waveMappedCenter.x
    readonly property real waveInfluenceRadius: Math.max(iconSize * 3.0,
        waveItemPitch * 2.75)
    readonly property real iconReflectionMaximumVisibleRatio: 0.26
    readonly property real iconReflectionDisplaySize: iconSize * waveScale
    readonly property real iconReflectionContainerScale:
        clickAnimationScale * entryScale
    readonly property real iconReflectionBottomDisplacement:
        (((iconReflectionDisplaySize / 2) + hoverOffsetY)
            * iconReflectionContainerScale) - (iconSize / 2)
    readonly property real iconReflectionUsableExtent:
        iconReflectionAvailableExtent < 0
            ? iconReflectionDisplaySize * iconReflectionMaximumVisibleRatio
            : Math.max(0, iconReflectionAvailableExtent
                - iconReflectionBottomDisplacement)
    readonly property real iconReflectionVisibleRatio: Math.max(0,
        Math.min(iconReflectionMaximumVisibleRatio,
            iconReflectionUsableExtent / Math.max(1,
                iconReflectionDisplaySize * iconReflectionContainerScale)))
    readonly property real labelAreaHeight: showPersistentLabel
        && !separatorItem && !spacerItem && !mediaItem
        ? (labelFontSize + 12)
        : 0
    // Use direct values for separators/spacers in vertical mode to avoid
    // a circular binding (implicitHeight depends on visualAreaHeight).
    readonly property real visualAreaHeight: {
        if (mediaItem && verticalPanelMode) {
            return mediaCurrentMainAxisLength + 12
        }
        if ((separatorItem || spacerItem) && verticalPanelMode) {
            if (dynamicApplicationsMarkerCollapsed) {
                return 0
            }
            return separatorItem
                ? Math.max(10, Math.ceil(separatorThickness + 4))
                : Math.max(12, iconSize * 0.5)
        }
        return iconSize + 12
    }
    property real clickAnimationScale: clickFeedback.visualScale
    property bool keyboardFeedbackPressed: false

    function activateItem() {
        if (separatorItem || spacerItem) {
            return
        }
        playClickFeedback()
        itemClicked(itemCommand)
    }

    function playClickFeedback() {
        if (clickEffect === "collision" && clickCollisionController) {
            clickCollisionController.play(dockItemContainer)
        } else {
            clickFeedback.play()
        }
    }

    function collisionVisualBounds() {
        if (mediaItem) {
            return mediaDockItem.mapToItem(layoutController,
                Qt.rect(0, 0, mediaDockItem.width, mediaDockItem.height))
        }
        const size = iconSize * waveScale
        return visualArea.mapToItem(layoutController, Qt.rect(
            (visualArea.width - size) / 2 + hoverOffsetX,
            (visualArea.height - size) / 2 + hoverOffsetY, size, size))
    }

    onClickCollisionEligibleChanged: {
        if (!clickCollisionEligible && clickCollisionController) {
            clickCollisionController.cancelFor(dockItemContainer)
        }
    }
    onClickEffectChanged: {
        if (clickCollisionController) {
            clickCollisionController.cancelFor(dockItemContainer)
        }
    }
    function mediaAdjustedWaveScale(candidateScale) {
        if (!mediaItem) {
            return candidateScale
        }
        return 1.0 + (candidateScale - 1.0) * mediaDockItem.collapseProgress
    }
    property real waveScale: {
        if (itemType === "calendar" || structuralWaveItem
                || (mediaItem && !mediaDockItem.compactMode)) {
            return 1.0
        }

        if (hoverAnimationMode === "none") {
            return 1.0
        }

        if (hoverAnimationMode === "selectionPulse") {
            return mediaAdjustedWaveScale(selectionPulseScale)
        }

        var activeIndex = hoveredIndex >= 0 ? hoveredIndex : lastHoveredIndex
        var pointerPosition = hoveredIndex >= 0
            ? Number(dockItemContainer.layoutController.pointerPrimaryAxis)
            : Number(dockItemContainer.layoutController.lastPointerPrimaryAxis)

        if (activeIndex === -1 || hoverZoomProgress <= 0.0) {
            return 1.0
        }

        if (Kirigami.Units.longDuration === 0) {
            // Under Reduce Motion, restrict wave zoom to subtle instant scale on active item only
            if (itemIndex === activeIndex) {
                return mediaAdjustedWaveScale(1.0
                    + Math.min(0.08, (hoverScaleSetting - 1.0) * 0.25))
            }
            return 1.0
        }

        if (hoverAnimationMode === "single" || hoverAnimationMode === "axisZoom") {
            const singleScale = itemIndex === activeIndex
                ? 1.0 + (hoverScaleSetting - 1.0) * hoverZoomProgress
                : 1.0
            return mediaAdjustedWaveScale(singleScale)
        }

        if (!Number.isFinite(pointerPosition) || pointerPosition < 0) {
            return 1.0
        }

        // Keep the original cosine wave, extending its reach by one item.
        var radius = waveInfluenceRadius
        var itemCenterPoint = dockItemContainer.mapToItem(
            dockItemContainer.layoutController,
            dockItemContainer.width / 2,
            dockItemContainer.height / 2)
        var itemCenter = verticalPanelMode ? itemCenterPoint.y : itemCenterPoint.x
        var distance = Math.abs(itemCenter - pointerPosition)
        if (distance >= radius) return 1.0

        // Organic smooth cosine wave curve (0.5 * (1 + cos(pi * d / r)))
        var normalizedDistance = distance / radius
        var influence = 0.5 * (1.0 + Math.cos(Math.PI * normalizedDistance))
        var scale = 1.0 + waveSharedScaleDelta
            * influence * hoverZoomProgress

        // Values above 150% reinforce only the item directly under the
        // pointer. The compact cosine reaches zero at half a cell, so the
        // extra peak transfers continuously without enlarging neighbours.
        const primaryRadius = waveItemPitch * 0.5
        if (wavePrimaryScaleDelta > 0.0 && distance < primaryRadius) {
            const primaryDistance = distance / primaryRadius
            const primaryInfluence = 0.5
                * (1.0 + Math.cos(Math.PI * primaryDistance))
            scale += wavePrimaryScaleDelta
                * primaryInfluence * hoverZoomProgress
        }
        return mediaAdjustedWaveScale(scale)
    }

    readonly property real waveMainAxisShift: {
        if (hoverAnimationMode !== "wave" || hoverZoomProgress <= 0.0
                || !layoutController) {
            return 0.0
        }

        if (Kirigami.Units.longDuration === 0) {
            return 0.0
        }

        const pointerPosition = hoveredIndex >= 0
            ? Number(layoutController.pointerPrimaryAxis)
            : Number(layoutController.lastPointerPrimaryAxis)
        if (!Number.isFinite(pointerPosition) || pointerPosition < 0) {
            return 0.0
        }

        const signedDistance = waveItemCenter - pointerPosition
        const distance = Math.abs(signedDistance)
        if (distance < 0.001) {
            return 0.0
        }

        const normalizedDistance = Math.min(1.0,
            distance / waveInfluenceRadius)
        const integratedInfluence = waveInfluenceRadius
            * (0.5 * normalizedDistance
                + Math.sin(Math.PI * normalizedDistance) / (2.0 * Math.PI))
        const maximumExpansion = iconSize
            * waveSharedScaleDelta * hoverZoomProgress
        const shift = maximumExpansion * integratedInfluence / waveItemPitch
        const directionalShift = signedDistance < 0.0 ? -shift : shift
        return directionalShift
    }

    function updateWavePointer(localX, localY) {
        if (!layoutController || !Number.isFinite(Number(localX))
                || !Number.isFinite(Number(localY))) {
            return
        }
        const point = mapToItem(layoutController, Number(localX), Number(localY))
        const position = verticalPanelMode ? point.y : point.x
        layoutController.pointerPrimaryAxis = position
        layoutController.lastPointerPrimaryAxis = position
    }

    function shouldKeepWaveActiveAcrossLayoutGap() {
        if (hoverAnimationMode !== "wave" || !layoutController) {
            return false
        }
        try {
            return !!layoutController.wavePointerInsideLayout
        } catch (error) {
            return false
        }
    }

    function restartSelectionPulse() {
        selectionPulseAnimation.stop()
        selectionPulseScale = 1.0
        if (hoverAnimationMode !== "selectionPulse"
                || selectionPulsePeakScale <= 1.0
                || Kirigami.Units.longDuration === 0) {
            return
        }
        selectionPulseAnimation.start()
    }

    function resetSelectionPulse() {
        selectionPulseAnimation.stop()
        selectionPulseScale = 1.0
    }

    property bool inPanel: false
    property int panelLocation: PlasmaCore.Types.BottomEdge
    readonly property int tooltipLocation: {
        return panelLocation
    }
    readonly property real hoverTravel: {
        if (waveScale <= 1.0 || hoverAnimationMode === "axisZoom"
                || hoverAnimationMode === "selectionPulse") {
            return 0.0
        }
        if (hoverAnimationMode === "wave") {
            // Scaling is centered, so offset by exactly half of the growth to
            // keep the icon attached to the dock edge on either orientation.
            return iconSize * 0.5 * (waveScale - 1.0)
        }
        return Math.round(iconSize * 0.32
            * ((waveScale - 1.0) / hoverScaleDelta))
    }
    readonly property real hoverOffsetX: {
        if (!verticalPanelMode || hoverTravel <= 0.0) {
            return 0.0
        }
        if (panelLocation === PlasmaCore.Types.LeftEdge) {
            return hoverTravel
        }
        if (panelLocation === PlasmaCore.Types.RightEdge) {
            return -hoverTravel
        }
        return 0.0
    }
    readonly property real hoverOffsetY: {
        if (hoverTravel <= 0.0) {
            return 0.0
        }
        if (panelLocation === PlasmaCore.Types.TopEdge) {
            return hoverTravel
        }
        if (panelLocation === PlasmaCore.Types.BottomEdge) {
            return -hoverTravel
        }
        return !inPanel && !verticalPanelMode ? -hoverTravel : 0.0
    }

    property string itemType: "app"
    property string currentTime: "00:00"
    property string currentDate: "01/01"
    property int taskIndicatorCount: 0
    property bool taskIsActive: false
    property bool taskDemandsAttention: false
    property bool pinnedApplicationLauncher: false
    property bool recentApplicationLauncher: false
    property bool suppressTooltip: false
    property bool supportsContextMenu: false
    property bool mediaHoverControlsEnabled: false
    property bool externalDropEnabled: false
    property bool launcherDropEnabled: false
    property var launcherDropValidator: null
    property bool launcherContainerDropTarget: false
    property bool launcherContainerDropEnabled: false
    property bool launcherDropInsertAfter: false
    property int launcherModelInsertionIndex: -1
    property string launcherDropApplicationName: ""
    property bool externalDropActivationEnabled: false
    property int externalDropActivationDelay: 250
    property var externalDropActivator: null
    property string externalDropState: "none"
    property real externalDropActivationProgress: 0
    property bool customSeparatorEnabled: false
    property var separatorTheme: ({})
    readonly property var effectiveSeparatorAppearance:
        SeparatorAppearance.resolvedAppearance(
            separatorAppearanceSourceSetting,
            {
                "separatorStyle": separatorStyleSetting,
                "separatorThickness": separatorThicknessSetting,
                "separatorLengthRatio": separatorLengthRatioSetting,
                "separatorOpacity": separatorOpacitySetting,
                "separatorGlowEnabled": separatorGlowSetting
            },
            customSeparatorEnabled,
            separatorTheme)
    readonly property Item taskGeometryItem: taskGeometryProxy
    readonly property bool containsMouse: mouseArea.containsMouse
    readonly property bool separatorItem: itemType === "separator"
        || itemType === "dynamic-applications"
        || itemType === "recent-applications"
    readonly property bool spacerItem: itemType === "spacer"
    readonly property bool mediaItem: itemType === "media"
    readonly property bool overflowItem: itemType === "overflow"
    readonly property bool structuralWaveItem: separatorItem || spacerItem
    // The dynamic-applications marker only keeps its layout slot while it shows
    // something functional: its move handle or the launcher drop placeholder.
    // It no longer draws a separator, so the resting dock leaves no gap there.
    readonly property bool dynamicApplicationsMarkerCollapsed:
        itemType === "dynamic-applications"
        && !persistentMoveHandleVisible
        && !launcherDropPlaceholderVisible
    readonly property bool isAnyPopupOrMenuOpen: {
        if (layoutController && layoutController.popupCoordinator) {
            const coordinator = layoutController.popupCoordinator
            const targetActive = coordinator.isPopupActiveForVisualParent
                && coordinator.isPopupActiveForVisualParent(dockItemContainer)
            const globalActive = !!coordinator.isAnyPopupActiveGlobally
            return targetActive || globalActive
        }
        return false
    }
    // Pinned and recent launchers use the floating label only while they have
    // no open windows. Once a task exists, its hover preview owns that space.
    readonly property bool tooltipEligibleItem: ((pinnedApplicationLauncher
            || recentApplicationLauncher)
            && itemType === "app"
            && taskIndicatorCount === 0)
        || itemType === "folder"
        || itemType === "trash"
        || itemType === "punchimenu"
        || itemType === "control-center"
        || itemType === "note"
        || itemType === "calendar"
    // The community report #3 showed this label painting over open popups, so it
    // stays off while any surface or context menu of the dock is on screen.
    // `suppressTooltip` carries the item's own context menu and
    // `isAnyPopupOrMenuOpen` covers every popup, including another item's window
    // preview, whichever item it belongs to.
    readonly property bool showAnyTooltip: tooltipEligibleItem
        && !suppressTooltip
        && !isAnyPopupOrMenuOpen
        && !persistentReorderActive
        && !persistentReorderInteractionResetPending
    readonly property real requestedSeparatorThickness:
        Number(effectiveSeparatorAppearance.thickness)
    readonly property real separatorThickness: Math.min(iconSize,
        requestedSeparatorThickness)
    Timer {
        id: clockTimer
        interval: 1000
        running: dockItemContainer.itemType === "calendar"
        repeat: true
        triggeredOnStart: true
        onTriggered: {
            var date = new Date()
            var hh = String(date.getHours()).padStart(2, '0')
            var mm = String(date.getMinutes()).padStart(2, '0')
            var dd = String(date.getDate()).padStart(2, '0')
            var mo = String(date.getMonth() + 1).padStart(2, '0')
            dockItemContainer.currentTime = hh + ":" + mm
            dockItemContainer.currentDate = dd + "/" + mo
        }
    }

    Timer {
        id: minimizeStateEvaluationTimer
        interval: 0
        repeat: false
        onTriggered: {
            if (dockItemContainer.taskMinimizedTrackingReady
                    && dockItemContainer.taskIndicatorCount
                        === dockItemContainer.observedTaskCount
                    && dockItemContainer.taskMinimizedCount
                        > dockItemContainer.observedTaskMinimizedCount) {
                dockItemContainer.taskMinimized(dockItemContainer.itemIndex)
            }
            dockItemContainer.observedTaskCount = dockItemContainer.taskIndicatorCount
            dockItemContainer.observedTaskMinimizedCount
                = dockItemContainer.taskMinimizedCount
        }
    }

    signal itemClicked(string cmd)
    signal middleClicked()
    signal contextMenuRequested(var visualParent, bool keyboardInvoked)
    signal mediaControlsRequested(var visualParent)
    signal mediaExpansionChanged(bool expanded, int transitionDuration)
    signal hoverEntered(var visualParent)
    signal hoverExited(var visualParent)
    signal taskMinimized(int itemIndex)
    signal externalUrlsDropped(var urls, var visualParent)
    signal applicationLauncherDropped(var urls, int insertionIndex, var visualParent)
    signal applicationLauncherContainerDropped(var urls, var visualParent)
    signal persistentReorderPressStarted(var visualParent)
    signal persistentReorderStarted(int modelIndex, var visualParent)
    signal persistentReorderMoved(real x, real y)
    signal persistentReorderFinished()
    signal persistentReorderCanceled()
    signal persistentMoveModeCanceled()
    signal persistentKeyboardMoveRequested(int modelIndex, int delta)
    signal mediaLaunchRequested()
    signal mediaPlaybackLaunchRequested()

    function focusItem() {
        if (dockItemContainer.mediaItem) {
            mediaDockItem.focusFirstControl()
        } else {
            mouseArea.forceActiveFocus(Qt.OtherFocusReason)
        }
    }

    function releasePersistentReorderInteraction() {
        suppressClickAfterReorder = false
        resetSelectionPulse()
        keyboardFeedbackPressed = false
        persistentReorderDragPending = false
        persistentReorderDragImage = ""
        persistentReorderDragActive = false
        setRequestedInhibitDnd(false)
        persistentReorderInteractionResetPending = true
        persistentReorderInteractionResetTimer.restart()
    }

    // The drag icon belongs to the platform drag session, exactly like the
    // native task manager, so the compositor draws it beyond the panel surface.
    Drag.dragType: Drag.Automatic
    // Applications carry a launcher URL, so the desktop can offer copy/link.
    // Containers have no file representation yet: they only move inside the
    // dock, and any other target rejects them, which is what makes the
    // compositor show the "cannot drop" cursor.
    Drag.supportedActions: dockItemContainer.dragLauncherUrl.length > 0
        ? Qt.CopyAction | Qt.MoveAction | Qt.LinkAction : Qt.MoveAction
    Drag.imageSource: dockItemContainer.persistentReorderDragImage
    Drag.mimeData: dockItemContainer.persistentReorderDragMimeData
    Drag.active: dockItemContainer.persistentReorderDragActive
    Drag.onDragFinished: function(dropAction) {
        const accepted = dropAction === Qt.MoveAction
            && dockItemContainer.layoutController
            && dockItemContainer.layoutController.persistentDropAccepted
        dockItemContainer.persistentReorderDragActive = false
        dockItemContainer.persistentReorderDragPending = false
        dockItemContainer.persistentReorderDragImage = ""
        dockItemContainer.setRequestedInhibitDnd(false)
        if (accepted) {
            dockItemContainer.persistentReorderFinished()
        } else {
            dockItemContainer.persistentReorderCanceled()
        }
    }

    function setRequestedInhibitDnd(value) {
        // The panel containment (another package) owns this property; probe it
        // dynamically instead of assuming a type.
        const inhibitKey = "appletRequestsInhibitDnD"
        let ancestor = dockItemContainer.parent
        while (ancestor) {
            if (ancestor[inhibitKey] !== undefined) {
                ancestor[inhibitKey] = value
            }
            ancestor = ancestor.parent
        }
    }

    function beginPersistentReorderDrag() {
        if (dockItemContainer.persistentReorderDragActive
                || dockItemContainer.persistentReorderDragPending) {
            return
        }
        dockItemContainer.persistentReorderDragPending = true
        dockItemContainer.setRequestedInhibitDnd(true)
        itemIcon.grabToImage(function(result) {
            if (!dockItemContainer.persistentReorderDragPending
                    || !dockItemContainer.persistentReorderSource) {
                return
            }
            dockItemContainer.persistentReorderDragImage = result.url
            dockItemContainer.persistentReorderDragActive = true
        }, Qt.size(dockItemContainer.iconSize, dockItemContainer.iconSize))
    }

    function validateLauncherDrop(urls) {
        if (!dockItemContainer.launcherDropEnabled
                || typeof dockItemContainer.launcherDropValidator !== "function") {
            return { "accepted": false, "errorCode": "applicationUnavailable" }
        }
        return dockItemContainer.launcherDropValidator(urls || [])
    }

    function hasPunchiLauncherMarker(event) {
        return event && event.formats
            && event.formats.indexOf("application/x-punchi-launcher") >= 0
    }

    function mayContainApplicationLauncher(event) {
        if (!dockItemContainer.launcherDropEnabled || !event
                || !event.hasUrls) {
            return false
        }
        if (dockItemContainer.hasPunchiLauncherMarker(event)) {
            return true
        }
        const urls = event.urls || []
        return urls.length === 1
            && /\.desktop$/i.test(String(urls[0] || ""))
    }

    function isApplicationLauncherDrag(event, validation) {
        return dockItemContainer.launcherDropEnabled && event && event.hasUrls
            && (dockItemContainer.hasPunchiLauncherMarker(event)
                || (validation && validation.accepted))
    }

    function updateLauncherDropPosition(x, y) {
        dockItemContainer.launcherDropInsertAfter = dockItemContainer.verticalPanelMode
            ? y >= dockItemContainer.height / 2
            : x >= dockItemContainer.width / 2
    }

    function maintainLauncherDropAcceptance(event) {
        if (!event) {
            return false
        }
        const accepted = DockDropState.launcherDropAcceptance(
            dockItemContainer.externalDropState)
        if (accepted === undefined) {
            return false
        }
        event.accepted = accepted
        return accepted
    }

    function launcherInsertionIndex() {
        const baseIndex = dockItemContainer.launcherModelInsertionIndex >= 0
            ? dockItemContainer.launcherModelInsertionIndex
            : dockItemContainer.itemIndex
        return Math.max(0, baseIndex
            + (dockItemContainer.launcherDropInsertAfter ? 1 : 0))
    }

    function beginExternalDropActivation() {
        dockItemContainer.cancelExternalDropActivation()
        if (!dockItemContainer.externalDropActivationEnabled
                || typeof dockItemContainer.externalDropActivator !== "function") {
            return
        }
        dockItemContainer.externalDropState = "activationPending"
        externalDropActivationProgressAnimation.restart()
        externalDropActivationTimer.restart()
    }

    function cancelExternalDropActivation() {
        externalDropActivationTimer.stop()
        externalDropActivationProgressAnimation.stop()
        dockItemContainer.externalDropActivationProgress = 0
    }

    onExternalDropEnabledChanged: {
        if (!dockItemContainer.externalDropEnabled) {
            dockItemContainer.cancelExternalDropActivation()
            dockItemContainer.externalDropState = "none"
        }
    }

    readonly property bool verticalPanelMode: panelLocation === PlasmaCore.Types.LeftEdge
        || panelLocation === PlasmaCore.Types.RightEdge
    readonly property Item taskPopupAnchorItem: taskPopupTracksVisualArea
        ? visualArea : null
    // Menus and their callout tail leave from the icon the dock paints, not
    // from the item's layout rect: the item also reserves wave headroom, label
    // space and padding. Media and calendar keep the full item as a fallback
    // because they do not paint itemIcon.
    readonly property Item contextMenuAnchorItem:
        itemIcon.visible ? tooltipAnchor : dockItemContainer
    readonly property bool launcherDropPlaceholderVisible:
        externalDropState === "launcherAcceptable"
    readonly property bool externalDropRejected:
        externalDropState === "rejected"
        || externalDropState === "launcherContainmentRejected"
    readonly property real launcherDropLayoutSpacing: {
        if (!layoutController) {
            return Kirigami.Units.smallSpacing
        }
        const value = verticalPanelMode
            ? Number(layoutController.rowSpacing)
            : Number(layoutController.columnSpacing)
        return Number.isFinite(value) && value >= 0
            ? value : Kirigami.Units.smallSpacing
    }
    readonly property real launcherDropPlaceholderMainExtent: verticalPanelMode
        ? Math.max(iconSize + 12, visualAreaHeight + labelAreaHeight)
        : Math.max(iconSize + 12,
            showPersistentLabel ? Math.round(iconSize * 1.85) : 0)
    readonly property real launcherDropReservedExtent:
        launcherDropPlaceholderMainExtent + launcherDropLayoutSpacing

    Layout.leftMargin: launcherDropPlaceholderVisible
        && !verticalPanelMode && !launcherDropInsertAfter
        ? launcherDropReservedExtent : 0
    Layout.rightMargin: launcherDropPlaceholderVisible
        && !verticalPanelMode && launcherDropInsertAfter
        ? launcherDropReservedExtent : 0
    Layout.topMargin: launcherDropPlaceholderVisible
        && verticalPanelMode && !launcherDropInsertAfter
        ? launcherDropReservedExtent : 0
    Layout.bottomMargin: launcherDropPlaceholderVisible
        && verticalPanelMode && launcherDropInsertAfter
        ? launcherDropReservedExtent : 0

    // Keep layout container measurements fully static to prevent jitter.
    readonly property real persistentMoveHandleMainExtent:
        Math.max(iconSize + Kirigami.Units.smallSpacing * 2,
            Math.round(iconSize * 3.6))

    implicitWidth: verticalPanelMode
        ? Math.max(iconSize + 12, !mediaItem && showPersistentLabel ? Math.round(iconSize * 1.85) : 0)
        : (persistentMoveHandleVisible
            ? persistentMoveHandleMainExtent
            : (separatorItem
            ? (dynamicApplicationsMarkerCollapsed
                ? 0
                : Math.max(10, Math.ceil(separatorThickness + 4)))
            : (spacerItem
                ? Math.max(12, iconSize * 0.5)
                : (mediaItem
                    ? mediaCurrentMainAxisLength + 12
                    : Math.max(iconSize + 12,
                        showPersistentLabel ? Math.round(iconSize * 1.85) : 0)))))
    implicitHeight: verticalPanelMode
        ? (persistentMoveHandleVisible
            ? Math.max(iconSize + 12, visualAreaHeight + labelAreaHeight)
            : (separatorItem
            ? (dynamicApplicationsMarkerCollapsed
                ? 0
                : Math.max(10, Math.ceil(separatorThickness + 4)))
            : (spacerItem
                ? Math.max(12, iconSize * 0.5)
                : (mediaItem
                    ? mediaCurrentMainAxisLength + 12
                    : (visualAreaHeight + labelAreaHeight)))))
        : (visualAreaHeight + labelAreaHeight)
    // An invisible delegate contributes no size and no layout spacing, which is
    // what removes the gap left by a hidden dynamic-applications separator.
    visible: !dockItemContainer.dynamicApplicationsMarkerCollapsed
    opacity: dockItemContainer.entryOpacity
        * (dockItemContainer.persistentReorderGroupMember ? 0.5 : 1.0)
        * (dockItemContainer.persistentReorderActive
            && !dockItemContainer.persistentReorderSource
            && !dockItemContainer.persistentReorderGroupMember ? 0.9 : 1.0)

    // The previewed slot travels instead of the layout, so reordering never
    // reflows the GridLayout while the pointer moves.
    transform: [
        Translate {
            x: dockItemContainer.verticalPanelMode
                ? 0 : dockItemContainer.persistentReorderOffset
            y: dockItemContainer.verticalPanelMode
                ? dockItemContainer.persistentReorderOffset : 0
        },
        Scale {
            origin.x: dockItemContainer.width / 2
            origin.y: dockItemContainer.height / 2
            xScale: dockItemContainer.dropSettleScale
            yScale: dockItemContainer.dropSettleScale
        }
    ]

    Behavior on persistentReorderOffset {
        enabled: dockItemContainer.persistentReorderOffsetMotionEnabled
            && Kirigami.Units.longDuration > 0
        NumberAnimation {
            duration: dockItemContainer.dockMotionDuration
            easing.type: Easing.InOutCubic
        }
    }

    function playDropSettle() {
        if (Kirigami.Units.longDuration <= 0 || !dockItemContainer.visible) {
            return
        }
        dropSettleAnimation.restart()
    }

    onPersistentDropSettleChanged: {
        if (persistentDropSettle) {
            dockItemContainer.playDropSettle()
        }
    }

    SequentialAnimation {
        id: dropSettleAnimation
        NumberAnimation {
            target: dockItemContainer
            property: "dropSettleScale"
            to: 1.035
            duration: Math.max(1, Math.round(
                dockItemContainer.dockMotionDuration * 0.45))
            easing.type: Easing.OutCubic
        }
        NumberAnimation {
            target: dockItemContainer
            property: "dropSettleScale"
            to: 1.0
            duration: Math.max(1, Math.round(
                dockItemContainer.dockMotionDuration * 0.55))
            easing.type: Easing.InOutCubic
        }
    }

    Behavior on x {
        enabled: dockItemContainer.positionAnimationReady
            && !(dockItemContainer.layoutController
                && dockItemContainer.layoutController.persistentDragSettleInstant)
            && (dockItemContainer.positionTransitionEnabled
                || (dockItemContainer.layoutController
                    && (dockItemContainer.layoutController.mediaMorphActive
                        || (dockItemContainer.layoutController.launcherDropTransitionActive
                            && Kirigami.Units.longDuration > 0))))
        NumberAnimation {
            duration: dockItemContainer.dockMotionDuration
            easing.type: Easing.InOutCubic
        }
    }

    Behavior on y {
        enabled: dockItemContainer.positionAnimationReady
            && !(dockItemContainer.layoutController
                && dockItemContainer.layoutController.persistentDragSettleInstant)
            && (dockItemContainer.positionTransitionEnabled
                || (dockItemContainer.layoutController
                    && (dockItemContainer.layoutController.mediaMorphActive
                        || (dockItemContainer.layoutController.launcherDropTransitionActive
                            && Kirigami.Units.longDuration > 0))))
        NumberAnimation {
            duration: dockItemContainer.dockMotionDuration
            easing.type: Easing.InOutCubic
        }
    }

    Component.onCompleted: {
        dockItemContainer.observedTaskCount = dockItemContainer.taskIndicatorCount
        dockItemContainer.observedTaskMinimizedCount
            = dockItemContainer.taskMinimizedCount
        if (dockItemContainer.animateEntry) {
            dockItemContainer.entryOpacity = 0.0
            dockItemContainer.entryScale = 0.88
            entryAnimation.restart()
        }
        Qt.callLater(function() {
            dockItemContainer.positionAnimationReady = true
            dockItemContainer.taskMinimizedTrackingReady = true
        })
        if (dockItemContainer.persistentDropSettle) {
            Qt.callLater(dockItemContainer.playDropSettle)
        }
    }

    Component.onDestruction: {
        if (tooltipDialogLoader.item) {
            tooltipDialogLoader.item.visible = false
        }
    }

    onTaskIndicatorCountChanged: minimizeStateEvaluationTimer.restart()
    onTaskMinimizedCountChanged: minimizeStateEvaluationTimer.restart()

    MinimizeItemReaction {
        id: minimizeItemReaction
        mode: dockItemContainer.windowMinimizeEffect
        itemIndex: dockItemContainer.itemIndex
        targetIndex: dockItemContainer.minimizeReactionTargetIndex
        revision: dockItemContainer.minimizeReactionRevision
        iconSize: dockItemContainer.iconSize
        verticalPanel: dockItemContainer.verticalPanelMode
        bounceDirection: dockItemContainer.panelLocation === PlasmaCore.Types.RightEdge
            || dockItemContainer.panelLocation === PlasmaCore.Types.BottomEdge
            ? -1
            : 1
        reactionEnabled: !dockItemContainer.separatorItem
            && !dockItemContainer.spacerItem
    }

    ParallelAnimation {
        id: entryAnimation

        NumberAnimation {
            target: dockItemContainer
            property: "entryOpacity"
            to: 1.0
            duration: dockItemContainer.dockMotionDuration
            easing.type: Easing.OutCubic
        }

        NumberAnimation {
            target: dockItemContainer
            property: "entryScale"
            to: 1.0
            duration: dockItemContainer.dockMotionDuration
            easing.type: Easing.OutCubic
        }
    }

    Item {
        id: hoverBackground
        anchors.fill: parent
        readonly property bool pointerHighlighted: mouseArea.containsMouse
            || (dockItemContainer.hoverAnimationMode === "wave"
                && dockItemContainer.hoveredIndex
                    === dockItemContainer.itemIndex)
        visible: dockItemContainer.showItemHoverBackground
            && !dockItemContainer.separatorItem
            && !dockItemContainer.spacerItem
            && !dockItemContainer.mediaItem
            && dockItemContainer.itemType !== "calendar"
        transformOrigin: Item.Center
        scale: dockItemContainer.waveScale
        transform: Translate {
            x: dockItemContainer.hoverOffsetX
                + (dockItemContainer.hoverAnimationMode === "wave"
                    && !dockItemContainer.verticalPanelMode
                    ? dockItemContainer.waveMainAxisShift : 0.0)
            y: dockItemContainer.hoverOffsetY
                + (dockItemContainer.hoverAnimationMode === "wave"
                    && dockItemContainer.verticalPanelMode
                    ? dockItemContainer.waveMainAxisShift : 0.0)
        }

        PunchiMenuComponents.PunchiMenuItemHighlight {
            anchors.fill: parent
            anchors.margins: Kirigami.Units.smallSpacing
            hovered: hoverBackground.pointerHighlighted
            selected: hoverBackground.pointerHighlighted
            focused: mouseArea.activeFocus
            pressed: mouseArea.pressed
            motionEnabled: Kirigami.Units.longDuration > 0
        }
    }

    Item {
        id: persistentMoveHandle
        z: 7
        anchors.fill: parent
        visible: dockItemContainer.persistentMoveHandleVisible
        Accessible.ignored: true

        PunchiMenuComponents.PunchiMenuItemHighlight {
            anchors.fill: parent
            anchors.margins: Kirigami.Units.smallSpacing
            hovered: mouseArea.containsMouse
            selected: true
            focused: mouseArea.activeFocus
            pressed: mouseArea.pressed
            motionEnabled: Kirigami.Units.longDuration > 0
        }

        RowLayout {
            anchors.centerIn: parent
            width: Math.min(implicitWidth, parent.width
                - Kirigami.Units.smallSpacing * 2)
            spacing: Kirigami.Units.smallSpacing

            Kirigami.Icon {
                Layout.preferredWidth: dockItemContainer.verticalPanelMode
                    ? Math.max(18, Math.round(dockItemContainer.iconSize * 0.56))
                    : Math.min(dockItemContainer.iconSize,
                        Math.max(16, persistentMoveHandle.height
                            - Kirigami.Units.smallSpacing * 3))
                Layout.preferredHeight: Layout.preferredWidth
                source: "window-duplicate"
                Accessible.ignored: true
            }

            Controls.Label {
                Layout.fillWidth: true
                visible: !dockItemContainer.verticalPanelMode
                text: dockItemContainer.localizedItemName
                elide: Text.ElideRight
                maximumLineCount: 1
            }

            Kirigami.Icon {
                Layout.preferredWidth: Math.max(14,
                    Math.round(dockItemContainer.iconSize * 0.34))
                Layout.preferredHeight: Layout.preferredWidth
                source: "transform-move"
                color: Kirigami.Theme.textColor
                Accessible.ignored: true
            }
        }
    }

    Rectangle {
        z: 8
        anchors.fill: parent
        visible: dockItemContainer.externalDropState !== "none"
            && dockItemContainer.externalDropState !== "launcherAcceptable"
        radius: 8
        color: !dockItemContainer.externalDropRejected
            ? Qt.rgba(Kirigami.Theme.highlightColor.r,
                Kirigami.Theme.highlightColor.g,
                Kirigami.Theme.highlightColor.b, 0.22)
            : Qt.rgba(Kirigami.Theme.negativeTextColor.r,
                Kirigami.Theme.negativeTextColor.g,
                Kirigami.Theme.negativeTextColor.b, 0.18)
        border.width: 2
        border.color: !dockItemContainer.externalDropRejected
            ? Kirigami.Theme.highlightColor
            : Kirigami.Theme.negativeTextColor

        Kirigami.Icon {
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            anchors.margins: 3
            width: Math.max(14, dockItemContainer.iconSize * 0.34)
            height: width
            source: dockItemContainer.externalDropRejected
                ? "dialog-warning-symbolic"
                : (dockItemContainer.externalDropState === "activated"
                    ? "go-up-symbolic"
                    : (dockItemContainer.externalDropState
                            === "launcherContainmentAcceptable"
                        ? "folder-add-symbolic" : "document-open-symbolic"))
        }

        Rectangle {
            anchors.left: parent.left
            anchors.bottom: parent.bottom
            width: parent.width * dockItemContainer.externalDropActivationProgress
            height: Math.max(2, Math.round(Kirigami.Units.smallSpacing / 2))
            visible: dockItemContainer.externalDropState === "activationPending"
            radius: height / 2
            color: Kirigami.Theme.highlightedTextColor
        }
    }

    Rectangle {
        id: launcherDropPlaceholder
        z: 9
        visible: dockItemContainer.launcherDropPlaceholderVisible
        color: Qt.rgba(Kirigami.Theme.highlightColor.r,
            Kirigami.Theme.highlightColor.g,
            Kirigami.Theme.highlightColor.b, 0.22)
        radius: 8
        border.width: 2
        border.color: Kirigami.Theme.highlightColor
        width: dockItemContainer.verticalPanelMode
            ? dockItemContainer.width
            : dockItemContainer.launcherDropPlaceholderMainExtent
        height: dockItemContainer.verticalPanelMode
            ? dockItemContainer.launcherDropPlaceholderMainExtent
            : dockItemContainer.height
        x: dockItemContainer.verticalPanelMode
            ? Math.round((dockItemContainer.width - width) / 2)
            : (dockItemContainer.launcherDropInsertAfter
                ? dockItemContainer.width
                    + dockItemContainer.launcherDropLayoutSpacing / 2
                : -dockItemContainer.launcherDropReservedExtent
                    + dockItemContainer.launcherDropLayoutSpacing / 2)
        y: dockItemContainer.verticalPanelMode
            ? (dockItemContainer.launcherDropInsertAfter
                ? dockItemContainer.height
                    + dockItemContainer.launcherDropLayoutSpacing / 2
                : -dockItemContainer.launcherDropReservedExtent
                    + dockItemContainer.launcherDropLayoutSpacing / 2)
            : Math.round((dockItemContainer.height - height) / 2)
        Accessible.ignored: true

        Kirigami.Icon {
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            anchors.margins: 3
            width: Math.max(14, dockItemContainer.iconSize * 0.34)
            height: width
            source: "list-add-symbolic"
            color: Kirigami.Theme.highlightColor
            Accessible.ignored: true
        }
    }

    NumberAnimation {
        id: externalDropActivationProgressAnimation
        target: dockItemContainer
        property: "externalDropActivationProgress"
        from: 0
        to: 1
        duration: dockItemContainer.externalDropActivationDelay
        easing.type: Easing.Linear
    }

    Timer {
        id: externalDropActivationTimer
        interval: dockItemContainer.externalDropActivationDelay
        repeat: false
        onTriggered: {
            // Nullable callback; the typeof guard keeps the var invocation safe.
            const activated = typeof dockItemContainer.externalDropActivator === "function"
                && dockItemContainer.externalDropActivator() // qmllint disable use-proper-function
            dockItemContainer.externalDropActivationProgress = activated ? 1 : 0
            dockItemContainer.externalDropState = activated ? "activated" : "acceptable"
        }
    }

    Item {
        id: visualArea
        objectName: "dockItemVisualArea"
        anchors.top: parent.top
        anchors.horizontalCenter: parent.horizontalCenter
        width: parent.width
        height: dockItemContainer.visualAreaHeight
        scale: dockItemContainer.clickAnimationScale * dockItemContainer.entryScale
        opacity: clickFeedback.visualOpacity
        transform: Translate {
            id: visualAreaTranslation
            x: minimizeItemReaction.horizontalOffset
                + clickFeedback.horizontalOffset
                + (dockItemContainer.verticalPanelMode ? 0 : dockItemContainer.clickCollisionOffset)
                + (dockItemContainer.verticalPanelMode
                    ? 0.0 : dockItemContainer.waveMainAxisShift)
            y: minimizeItemReaction.verticalOffset
                + clickFeedback.verticalOffset
                + (dockItemContainer.verticalPanelMode ? dockItemContainer.clickCollisionOffset : 0)
                + (dockItemContainer.verticalPanelMode
                    ? dockItemContainer.waveMainAxisShift : 0.0)
        }

        IconReflection {
            id: iconReflection
            z: 0
            active: dockItemContainer.iconReflectionEnabled
                && dockItemContainer.iconReflectionVisibleRatio > 0.025
                && dockItemContainer.itemType !== "calendar"
                && !dockItemContainer.separatorItem
                && !dockItemContainer.spacerItem
                && !dockItemContainer.mediaItem
            iconSource: dockItemContainer.iconName
            displaySize: dockItemContainer.iconReflectionDisplaySize
            visibleRatio: dockItemContainer.iconReflectionVisibleRatio
            horizontalOffset: dockItemContainer.hoverOffsetX
            opacity: Math.max(0.05, Math.min(0.50,
                dockItemContainer.iconReflectionOpacity))
            width: parent.width
            height: Math.max(1, displaySize
                * (sourceOverlapRatio + visibleRatio))
            x: 0
            y: (parent.height / 2) + (displaySize / 2)
                + dockItemContainer.hoverOffsetY - sourceOverlap
        }

        Item {
            id: overflowTile
            z: 1
            anchors.centerIn: parent
            width: dockItemContainer.iconSize
            height: width
            visible: dockItemContainer.overflowItem
            transformOrigin: Item.Center
            scale: dockItemContainer.waveScale
            transform: Translate {
                x: dockItemContainer.hoverOffsetX
                y: dockItemContainer.hoverOffsetY
            }
            Accessible.ignored: true

            Rectangle {
                id: overflowTileBackground
                anchors.fill: parent
                radius: Kirigami.Units.cornerRadius * 1.5
                color: Kirigami.Theme.highlightColor
                opacity: mouseArea.containsMouse || mouseArea.activeFocus
                    ? 1.0 : 0.82
                Accessible.ignored: true
            }

            Kirigami.Icon {
                anchors.centerIn: parent
                width: Math.max(16, dockItemContainer.iconSize * 0.48)
                height: width
                source: dockItemContainer.iconName
                color: Kirigami.Theme.highlightedTextColor
                Accessible.ignored: true
            }
        }

        Kirigami.Icon {
            id: itemIcon
            z: 1
            objectName: "dockItemIcon"
            anchors.centerIn: parent
            width: dockItemContainer.highQualityIconSize
            height: dockItemContainer.highQualityIconSize
            source: dockItemContainer.iconName
            visible: dockItemContainer.itemType !== "calendar" && !dockItemContainer.separatorItem && !dockItemContainer.spacerItem
                && !dockItemContainer.overflowItem
                && !dockItemContainer.mediaItem

            scale: dockItemContainer.highQualityIconScale * dockItemContainer.waveScale
            transform: Translate {
                id: iconTranslation
                x: dockItemContainer.hoverOffsetX
                y: dockItemContainer.hoverOffsetY
            }
        }

        // The floating label has to sit on the icon that is on screen. The dock
        // moves that icon while the item keeps its layout rect: an ancestor
        // shifts the whole visual along the main axis (`waveMainAxisShift` lives
        // in `visualArea`) and the icon itself scales about its centre
        // (`waveScale`) and then translates (`hoverOffsetX/Y`). Plasma places a
        // tooltip against its visual parent's scene rect and does not follow that
        // item afterwards, so the label is anchored to this invisible item,
        // which mirrors the visible icon rect instead of the layout rect.
        // Scale, offsets and the icon geometry stay declared here: reading a
        // transformed item does not make a binding depend on its transform.
        // The exact match is the settled state, with `entryScale`,
        // `clickAnimationScale` and the reaction offsets back at 1 and 0.
        Item {
            id: tooltipAnchor

            objectName: "dockItemTooltipAnchor"
            visible: false
            // NativePopupSpacing maps this anchor across windows. Expose the
            // Translate inputs directly so its live vertical mapping reacts
            // without observing Item.transform, which is not bindable.
            readonly property real mappedGeometryRevision:
                visualAreaTranslation.x + visualAreaTranslation.y
                    + iconTranslation.x + iconTranslation.y
            width: itemIcon.width * itemIcon.scale
            height: itemIcon.height * itemIcon.scale
            x: itemIcon.x + (itemIcon.width - width) / 2
                + dockItemContainer.hoverOffsetX
            y: itemIcon.y + (itemIcon.height - height) / 2
                + dockItemContainer.hoverOffsetY
        }

        Column {
            id: calendarText
            anchors.centerIn: parent
            visible: dockItemContainer.itemType === "calendar"
            spacing: 1

            scale: dockItemContainer.waveScale
            transform: Translate {
                x: dockItemContainer.hoverOffsetX
                y: dockItemContainer.hoverOffsetY
            }

            PlasmaExtras.ShadowedLabel {
                text: dockItemContainer.currentTime
                renderShadow: dockItemContainer.calendarTextShadowsEnabled
                font.pixelSize: Math.round(14 * dockItemContainer.timeTextScale)
                font.weight: Font.Normal
                anchors.horizontalCenter: parent.horizontalCenter
            }

            PlasmaExtras.ShadowedLabel {
                text: dockItemContainer.currentDate
                renderShadow: dockItemContainer.calendarTextShadowsEnabled
                font.pixelSize: Math.round(9 * dockItemContainer.dateTextScale)
                opacity: 0.68
                anchors.horizontalCenter: parent.horizontalCenter
            }
        }

        ThemedSeparator {
            visible: dockItemContainer.separatorItem
                && dockItemContainer.itemType !== "dynamic-applications"
                && !dockItemContainer.persistentMoveHandleVisible
            anchors.centerIn: parent
            theme: dockItemContainer.customSeparatorEnabled
                ? dockItemContainer.separatorTheme : ({})
            verticalPanel: dockItemContainer.verticalPanelMode
            availableLength: dockItemContainer.verticalPanelMode
                ? visualArea.width : visualArea.height
            style: dockItemContainer.effectiveSeparatorAppearance.style
            thickness: dockItemContainer.effectiveSeparatorAppearance.thickness
            lengthRatio: dockItemContainer.effectiveSeparatorAppearance.lengthRatio
            customOpacity: dockItemContainer.effectiveSeparatorAppearance.opacity
            glowEnabled: dockItemContainer.effectiveSeparatorAppearance.glowEnabled
        }

        TaskIndicator {
            z: 2
            anchors.centerIn: parent
            width: dockItemContainer.iconSize
            height: dockItemContainer.iconSize
            visible: dockItemContainer.itemType === "app"
                && dockItemContainer.taskIndicatorCount > 0
            count: dockItemContainer.taskIndicatorCount
            active: dockItemContainer.taskIsActive
            demandsAttention: dockItemContainer.taskDemandsAttention
            type: dockItemContainer.indicatorType
            position: dockItemContainer.effectiveIndicatorPosition
            customColor: dockItemContainer.indicatorColor.length > 0
                ? dockItemContainer.indicatorColor
                : "transparent"
            thickness: dockItemContainer.indicatorThickness
            indicatorOpacity: dockItemContainer.indicatorOpacity
            iconSize: dockItemContainer.iconSize
            transformOrigin: Item.Center
            scale: dockItemContainer.waveScale
            transform: Translate {
                x: dockItemContainer.hoverOffsetX
                y: dockItemContainer.hoverOffsetY
            }
        }

        WindowCountBadge {
            z: 3
            anchors.centerIn: parent
            width: dockItemContainer.iconSize
            height: dockItemContainer.iconSize
            count: dockItemContainer.taskIndicatorCount
            iconSize: dockItemContainer.iconSize
            demandsAttention: dockItemContainer.taskDemandsAttention
            badgeEnabled: dockItemContainer.windowCountBadgeEnabled
            groupingEnabled: dockItemContainer.windowGroupingEnabled
            position: dockItemContainer.windowCountBadgePosition
            emblemColor: dockItemContainer.windowCountEmblemColor
            emblemOpacity: dockItemContainer.windowCountEmblemOpacity
            emblemScale: dockItemContainer.windowCountEmblemScale
            transformOrigin: Item.Center
            scale: dockItemContainer.waveScale
            transform: Translate {
                x: dockItemContainer.hoverOffsetX
                y: dockItemContainer.hoverOffsetY
            }
        }

        MediaDockItem {
            id: mediaDockItem
            anchors.centerIn: parent
            width: dockItemContainer.verticalPanelMode
                ? dockItemContainer.iconSize
                : currentMainAxisLength
            height: dockItemContainer.verticalPanelMode
                ? currentMainAxisLength
                : dockItemContainer.iconSize
            visible: dockItemContainer.mediaItem
            controller: dockItemContainer.mediaController
            iconSize: dockItemContainer.iconSize
            compactIconRenderSize: dockItemContainer.highQualityIconSize
            compactIconBaseScale: dockItemContainer.highQualityIconScale
            visualScale: dockItemContainer.waveScale
            visualOffsetX: dockItemContainer.hoverOffsetX
            visualOffsetY: dockItemContainer.hoverOffsetY
            vertical: dockItemContainer.verticalPanelMode
            motionEnabled: dockItemContainer.mediaMotionEnabled
            externalClickFeedback: true
            motionSpeedPercent: dockItemContainer.resolvedDockMotionSpeedPercent
            autoCollapseDelaySeconds: dockItemContainer.resolvedMediaAutoCollapseDelaySeconds
            contextMenuEnabled: dockItemContainer.supportsContextMenu
            launchAvailable: dockItemContainer.mediaLaunchAvailable
            defaultPlayerName: dockItemContainer.mediaDefaultPlayerName
            defaultPlayerIcon: dockItemContainer.mediaDefaultPlayerIcon
            textMode: dockItemContainer.mediaTextMode
            displayMode: dockItemContainer.mediaDisplayMode
            expandedMainAxisLength: dockItemContainer.mediaMainAxisLength
            onInteractionActivated: dockItemContainer.playClickFeedback()
            onLaunchRequested: dockItemContainer.mediaLaunchRequested()
            onPlaybackLaunchRequested: dockItemContainer.mediaPlaybackLaunchRequested()
            onContextMenuRequested: function(keyboardInvoked) {
                dockItemContainer.contextMenuRequested(dockItemContainer, keyboardInvoked)
            }
            onHoverChanged: function(hovered) {
                if (hovered) {
                    dockItemContainer.layoutController.hoveredIndex = dockItemContainer.itemIndex
                    const centerPoint = dockItemContainer.mapToItem(
                        dockItemContainer.layoutController,
                        dockItemContainer.width / 2,
                        dockItemContainer.height / 2)
                    const center = dockItemContainer.verticalPanelMode
                        ? centerPoint.y
                        : centerPoint.x
                    dockItemContainer.layoutController.pointerPrimaryAxis = center
                    dockItemContainer.layoutController.lastPointerPrimaryAxis = center
                } else if (dockItemContainer.layoutController.hoveredIndex === dockItemContainer.itemIndex) {
                    dockItemContainer.layoutController.hoveredIndex = -1
                }
            }
            onExpansionChanged: function(expanded, transitionDuration) {
                dockItemContainer.mediaExpansionChanged(expanded, transitionDuration)
            }
        }
    }

    Item {
        id: taskGeometryProxy
        anchors.fill: visualArea
    }

    PlasmaExtras.ShadowedLabel {
        id: persistentLabel
        visible: dockItemContainer.showPersistentLabel && !dockItemContainer.separatorItem && !dockItemContainer.spacerItem
            && !dockItemContainer.mediaItem
        anchors.top: visualArea.bottom
        anchors.topMargin: 2
        anchors.horizontalCenter: parent.horizontalCenter
        width: parent.width - 6
        horizontalAlignment: Text.AlignHCenter
        elide: Text.ElideRight
        text: dockItemContainer.localizedItemName
        renderShadow: dockItemContainer.textShadowsEnabled
        font.pixelSize: dockItemContainer.labelFontSize
        opacity: mouseArea.containsMouse || dockItemContainer.taskIsActive ? 1.0 : 0.88
        transform: Translate {
            x: dockItemContainer.verticalPanelMode
                ? 0.0 : dockItemContainer.waveMainAxisShift
            y: dockItemContainer.verticalPanelMode
                ? dockItemContainer.waveMainAxisShift : 0.0
        }
    }

    SequentialAnimation {
        id: selectionPulseAnimation
        running: false

        NumberAnimation {
            target: dockItemContainer
            property: "selectionPulseScale"
            to: dockItemContainer.selectionPulsePeakScale
            duration: Math.round(dockItemContainer.selectionPulseDuration * 0.45)
            easing.type: Easing.OutCubic
        }

        NumberAnimation {
            target: dockItemContainer
            property: "selectionPulseScale"
            to: 0.97
            duration: Math.round(dockItemContainer.selectionPulseDuration * 0.25)
            easing.type: Easing.InOutCubic
        }

        NumberAnimation {
            target: dockItemContainer
            property: "selectionPulseScale"
            to: 1.0
            duration: Math.round(dockItemContainer.selectionPulseDuration * 0.30)
            easing.type: Easing.OutCubic
        }
    }

    DockItemClickFeedback {
        id: clickFeedback
        objectName: "dockItemClickFeedback"
        effect: dockItemContainer.clickEffect
        iconSize: dockItemContainer.iconSize
        motionSpeedPercent: dockItemContainer.resolvedDockMotionSpeedPercent
        direction: dockItemContainer.inPanel
            && dockItemContainer.panelLocation === PlasmaCore.Types.TopEdge ? 1 : -1
        feedbackEnabled: dockItemContainer.visible && dockItemContainer.enabled
            && !dockItemContainer.structuralWaveItem
            && !dockItemContainer.persistentReorderActive
        pressed: dockItemContainer.mediaItem
            ? mediaDockItem.interactionPressed
            : ((mouseArea.pressed && mouseArea.pressedButtons & Qt.LeftButton)
                || dockItemContainer.keyboardFeedbackPressed)
    }

    Timer {
        id: persistentReorderInteractionResetTimer
        interval: 0
        repeat: false
        onTriggered:
            dockItemContainer.persistentReorderInteractionResetPending = false
    }

    MouseArea {
        id: mouseArea
        anchors.fill: parent
        enabled: !dockItemContainer.mediaItem
            && !dockItemContainer.persistentReorderInteractionResetPending
        hoverEnabled: !dockItemContainer.persistentReorderActive
            && !dockItemContainer.separatorItem
            && !dockItemContainer.spacerItem
        activeFocusOnTab: true
        preventStealing: dockItemContainer.persistentReorderSource
        cursorShape: dockItemContainer.persistentReorderSource
            ? Qt.ClosedHandCursor
            : (dockItemContainer.persistentDirectReorderEnabled
                ? Qt.OpenHandCursor : Qt.ArrowCursor)
        Accessible.role: (dockItemContainer.separatorItem || dockItemContainer.spacerItem)
                && !dockItemContainer.persistentReorderEnabled
            ? Accessible.StaticText : Accessible.Button
        Accessible.name: dockItemContainer.localizedItemName
        // qmllint disable unqualified
        Accessible.description: {
            if (dockItemContainer.persistentMoveHandleVisible) {
                return i18nc("@info:accessible",
                    "Drag to move the open applications section. Use an arrow key to move it one position, or Escape to cancel.")
            }
            if (dockItemContainer.externalDropState === "activationPending") {
                return i18nc("@info:accessible", "Keep holding to bring %1 to the front",
                    dockItemContainer.localizedItemName)
            }
            if (dockItemContainer.externalDropState === "activated") {
                return i18nc("@info:accessible", "%1 is now in front; release to open the local files",
                    dockItemContainer.localizedItemName)
            }
            if (dockItemContainer.externalDropState === "acceptable") {
                return i18nc("@info:accessible", "Release to open local files with %1",
                    dockItemContainer.localizedItemName)
            }
            if (dockItemContainer.externalDropState === "launcherAcceptable") {
                return i18nc("@info:accessible", "Release to insert %1 in the Dock",
                    dockItemContainer.launcherDropApplicationName.length > 0
                        ? dockItemContainer.launcherDropApplicationName
                        : i18n("Application"))
            }
            if (dockItemContainer.externalDropState
                    === "launcherContainmentAcceptable") {
                return i18nc("@info:accessible", "Release to add %1 to %2",
                    dockItemContainer.launcherDropApplicationName.length > 0
                        ? dockItemContainer.launcherDropApplicationName
                        : i18n("Application"),
                    dockItemContainer.localizedItemName)
            }
            if (dockItemContainer.externalDropState
                    === "launcherContainmentRejected") {
                return i18nc("@info:accessible",
                    "%1 is updated automatically and cannot accept applications",
                    dockItemContainer.localizedItemName)
            }
            if (dockItemContainer.externalDropRejected) {
                return i18nc("@info:accessible", "This file drop cannot be accepted")
            }
            if (dockItemContainer.persistentReorderSource
                    && dockItemContainer.persistentReorderPosition > 0
                    && dockItemContainer.persistentReorderItemCount > 0) {
                return i18nc("@info:accessible",
                    "Moving Dock item. Drop to place it at position %1 of %2.",
                    dockItemContainer.persistentReorderPosition,
                    dockItemContainer.persistentReorderItemCount)
            }
            if (dockItemContainer.persistentPointerReorderEnabled) {
                return i18nc("@info:accessible",
                    "Drag to move this Dock item. Use Control+Shift with an arrow key to move it from the keyboard.")
            }
            if (dockItemContainer.persistentReorderEnabled) {
                return i18nc("@info:accessible",
                    "Use Control+Shift with an arrow key to move this Dock item.")
            }
            if (dockItemContainer.windowCountBadgeEnabled
                    && dockItemContainer.windowGroupingEnabled
                    && dockItemContainer.taskIndicatorCount >= 2) {
                if (dockItemContainer.mediaHoverControlsEnabled) {
                    return i18np("%1 open window. Press M to open media controls.",
                        "%1 open windows. Press M to open media controls.",
                        dockItemContainer.taskIndicatorCount)
                }
                return i18np("%1 open window", "%1 open windows",
                    dockItemContainer.taskIndicatorCount)
            }
            return dockItemContainer.mediaHoverControlsEnabled
                ? i18nc("@info:accessible", "Press M to open media controls")
                : ""
        }
        // qmllint enable unqualified
        acceptedButtons: {
            if ((dockItemContainer.separatorItem || dockItemContainer.spacerItem)
                    && !dockItemContainer.persistentReorderEnabled) {
                return Qt.NoButton
            }
            let buttons = (dockItemContainer.itemType === "trash"
                || dockItemContainer.supportsContextMenu)
                ? Qt.LeftButton | Qt.RightButton
                : Qt.LeftButton
            if (dockItemContainer.middleClickActive) {
                buttons = buttons | Qt.MiddleButton
            }
            return buttons
        }
        
        onContainsMouseChanged: {
            if (!containsMouse) {
                dockItemContainer.suppressTaskPreviewUntilHoverExit = false
                dockItemContainer.taskPreviewWasOpenForItem = false
            }
            if (dockItemContainer.separatorItem || dockItemContainer.spacerItem || dockItemContainer.itemType === "calendar") {
                if (!containsMouse && dockItemContainer.layoutController.hoveredIndex === dockItemContainer.itemIndex) {
                    dockItemContainer.layoutController.hoveredIndex = -1
                    dockItemContainer.layoutController.mouseOffset = 0.0
                }
                return
            }
            if (containsMouse) {
                dockItemContainer.restartSelectionPulse()
                dockItemContainer.layoutController.hoveredIndex = dockItemContainer.itemIndex
                dockItemContainer.updateWavePointer(
                    mouseArea.mouseX, mouseArea.mouseY)
                dockItemContainer.hoverEntered(dockItemContainer)
            } else if (dockItemContainer.layoutController.hoveredIndex === dockItemContainer.itemIndex) {
                dockItemContainer.resetSelectionPulse()
                if (!dockItemContainer.shouldKeepWaveActiveAcrossLayoutGap()) {
                    dockItemContainer.layoutController.hoveredIndex = -1
                    dockItemContainer.layoutController.mouseOffset = 0.0
                }
                dockItemContainer.hoverExited(dockItemContainer)
            } else {
                dockItemContainer.resetSelectionPulse()
                dockItemContainer.hoverExited(dockItemContainer)
            }
        }
        
        onPositionChanged: function(mouse) {
            if (pressed && dockItemContainer.persistentPointerReorderEnabled
                    && !dockItemContainer.persistentDirectReorderEnabled
                    && !dockItemContainer.persistentReorderActive) {
                const deltaX = mouse.x - dockItemContainer.persistentReorderPressX
                const deltaY = mouse.y - dockItemContainer.persistentReorderPressY
                const threshold = dockItemContainer.persistentReorderDragThreshold
                if (deltaX * deltaX + deltaY * deltaY
                        >= threshold * threshold) {
                    dockItemContainer.persistentReorderStarted(
                        dockItemContainer.persistentModelIndex,
                        dockItemContainer)
                    if (dockItemContainer.persistentReorderSource) {
                        dockItemContainer.suppressClickAfterReorder = true
                        dockItemContainer.beginPersistentReorderDrag()
                    }
                }
            }
            if (dockItemContainer.separatorItem || dockItemContainer.spacerItem || dockItemContainer.itemType === "calendar") {
                return
            }
            if (containsMouse) {
                dockItemContainer.updateWavePointer(mouse.x, mouse.y)
            }
        }

        onPressed: function(mouse) {
            dockItemContainer.suppressClickAfterTaskPressActivation = false
            if (mouse.button === Qt.LeftButton
                    && dockItemContainer.itemType === "app"
                    && dockItemContainer.taskPopupCoordinator) {
                dockItemContainer.suppressTaskPreviewUntilHoverExit = true
                dockItemContainer.taskPopupCoordinator.cancelPendingTaskWindowsPopup(
                    dockItemContainer)
            }
            if (mouse.button === Qt.LeftButton
                    && (dockItemContainer.taskPreviewOpenForItem
                        || dockItemContainer.taskPreviewWasOpenForItem)
                    && !dockItemContainer.persistentReorderActive) {
                dockItemContainer.suppressTaskPreviewUntilHoverExit = true
                dockItemContainer.suppressClickAfterTaskPressActivation = true
                dockItemContainer.activateItem()
                mouse.accepted = true
                return
            }
            if (mouse.button === Qt.LeftButton
                    && dockItemContainer.persistentDirectReorderEnabled
                    && !dockItemContainer.persistentReorderActive) {
                dockItemContainer.persistentReorderPressStarted(
                    dockItemContainer)
                dockItemContainer.persistentReorderStarted(
                    dockItemContainer.persistentModelIndex,
                    dockItemContainer)
                if (dockItemContainer.persistentReorderSource) {
                    dockItemContainer.suppressClickAfterReorder = true
                    mouse.accepted = true
                    mouseArea.forceActiveFocus(Qt.MouseFocusReason)
                    dockItemContainer.beginPersistentReorderDrag()
                }
                return
            }
            if (mouse.button === Qt.LeftButton
                    && dockItemContainer.persistentPointerReorderEnabled
                    && !dockItemContainer.persistentReorderActive) {
                dockItemContainer.persistentReorderPressX = mouse.x
                dockItemContainer.persistentReorderPressY = mouse.y
                dockItemContainer.persistentReorderPressStarted(
                    dockItemContainer)
            }
            if (mouse.button === Qt.RightButton) {
                dockItemContainer.contextMenuRequested(dockItemContainer, false)
            }
        }

        onReleased: {
            if (!dockItemContainer.persistentReorderSource) {
                return
            }
            // An active drag session owns the gesture and reports its result
            // through Drag.onDragFinished.
            if (dockItemContainer.persistentReorderDragActive) {
                return
            }
            if (dockItemContainer.persistentReorderDragPending) {
                dockItemContainer.persistentReorderDragPending = false
                dockItemContainer.setRequestedInhibitDnd(false)
                dockItemContainer.persistentReorderCanceled()
                return
            }
            dockItemContainer.persistentReorderFinished()
        }

        onCanceled: {
            if (!dockItemContainer.persistentReorderSource
                    || dockItemContainer.persistentReorderDragActive) {
                return
            }
            dockItemContainer.persistentReorderDragPending = false
            dockItemContainer.setRequestedInhibitDnd(false)
            dockItemContainer.persistentReorderCanceled()
        }
        
        onClicked: function(mouse) {
            if (dockItemContainer.suppressClickAfterTaskPressActivation) {
                dockItemContainer.suppressClickAfterTaskPressActivation = false
                return
            }
            if (dockItemContainer.suppressClickAfterReorder) {
                dockItemContainer.suppressClickAfterReorder = false
                return
            }
            if (dockItemContainer.separatorItem || dockItemContainer.spacerItem) {
                return
            }
            if (mouse.button === Qt.MiddleButton) {
                if (dockItemContainer.middleClickActive) {
                    dockItemContainer.middleClicked()
                }
                return
            }
            if (mouse.button === Qt.RightButton) {
                return
            }
            dockItemContainer.activateItem()
        }
        Keys.onReturnPressed: {
            dockItemContainer.keyboardFeedbackPressed = true
            dockItemContainer.activateItem()
        }
        Keys.onSpacePressed: {
            dockItemContainer.keyboardFeedbackPressed = true
            dockItemContainer.activateItem()
        }
        Keys.onReleased: function(event) {
            if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter
                    || event.key === Qt.Key_Space) {
                dockItemContainer.keyboardFeedbackPressed = false
            }
        }
        onActiveFocusChanged: {
            if (!activeFocus) {
                dockItemContainer.keyboardFeedbackPressed = false
            }
        }
        Accessible.onPressAction: dockItemContainer.activateItem()
        Keys.onPressed: function(event) {
            if (dockItemContainer.persistentMoveHandleVisible
                    && event.key === Qt.Key_Escape) {
                dockItemContainer.persistentMoveModeCanceled()
                event.accepted = true
                return
            }
            if (dockItemContainer.persistentReorderSource
                    && event.key === Qt.Key_Escape) {
                dockItemContainer.suppressClickAfterReorder = true
                dockItemContainer.persistentReorderCanceled()
                event.accepted = true
                return
            }
            const reorderModifiers = Qt.ControlModifier | Qt.ShiftModifier
            if (dockItemContainer.persistentReorderEnabled
                    && (event.modifiers === reorderModifiers
                        || (dockItemContainer.persistentMoveHandleVisible
                            && event.modifiers === Qt.NoModifier))) {
                const previousKey = dockItemContainer.verticalPanelMode
                    ? Qt.Key_Up : Qt.Key_Left
                const nextKey = dockItemContainer.verticalPanelMode
                    ? Qt.Key_Down : Qt.Key_Right
                if (event.key === previousKey || event.key === nextKey) {
                    dockItemContainer.persistentKeyboardMoveRequested(
                        dockItemContainer.persistentModelIndex,
                        event.key === previousKey ? -1 : 1)
                    event.accepted = true
                    return
                }
            }
            if (dockItemContainer.mediaHoverControlsEnabled
                    && event.key === Qt.Key_M
                    && event.modifiers === Qt.NoModifier) {
                dockItemContainer.mediaControlsRequested(dockItemContainer)
                event.accepted = true
                return
            }
            if ((dockItemContainer.itemType === "trash" || dockItemContainer.supportsContextMenu) && (event.key === Qt.Key_Menu
                    || (event.key === Qt.Key_F10 && (event.modifiers & Qt.ShiftModifier)))) {
                dockItemContainer.contextMenuRequested(dockItemContainer, true)
                event.accepted = true
            }
        }
    }

    DropArea {
        id: externalDropArea
        anchors.fill: parent
        anchors.leftMargin: dockItemContainer.launcherDropPlaceholderVisible
            && !dockItemContainer.verticalPanelMode
            && !dockItemContainer.launcherDropInsertAfter
            ? -dockItemContainer.launcherDropReservedExtent : 0
        anchors.rightMargin: dockItemContainer.launcherDropPlaceholderVisible
            && !dockItemContainer.verticalPanelMode
            && dockItemContainer.launcherDropInsertAfter
            ? -dockItemContainer.launcherDropReservedExtent : 0
        anchors.topMargin: dockItemContainer.launcherDropPlaceholderVisible
            && dockItemContainer.verticalPanelMode
            && !dockItemContainer.launcherDropInsertAfter
            ? -dockItemContainer.launcherDropReservedExtent : 0
        anchors.bottomMargin: dockItemContainer.launcherDropPlaceholderVisible
            && dockItemContainer.verticalPanelMode
            && dockItemContainer.launcherDropInsertAfter
            ? -dockItemContainer.launcherDropReservedExtent : 0
        enabled: dockItemContainer.itemType === "trash"
            || dockItemContainer.externalDropEnabled
            || dockItemContainer.launcherDropEnabled

        onContainsDragChanged: {
            if (!containsDrag) {
                dockItemContainer.cancelExternalDropActivation()
                dockItemContainer.externalDropState = "none"
                dockItemContainer.launcherDropApplicationName = ""
                if (dockItemContainer.layoutController) {
                    dockItemContainer.layoutController.launcherDropTransitionActive = false
                }
            }
        }

        onEntered: function(drag) {
            const launcherCandidate
                = dockItemContainer.mayContainApplicationLauncher(drag)
            const launcherValidation = launcherCandidate
                ? dockItemContainer.validateLauncherDrop(drag.urls)
                : { "accepted": false }
            if (dockItemContainer.isApplicationLauncherDrag(
                    drag, launcherValidation)) {
                dockItemContainer.cancelExternalDropActivation()
                dockItemContainer.launcherDropApplicationName
                    = String(launcherValidation.name || "")
                if (!launcherValidation.accepted) {
                    drag.accepted = false
                    dockItemContainer.externalDropState = "rejected"
                    return
                }
                drag.accepted = true
                if (dockItemContainer.launcherContainerDropTarget) {
                    dockItemContainer.externalDropState
                        = dockItemContainer.launcherContainerDropEnabled
                            ? "launcherContainmentAcceptable"
                            : "launcherContainmentRejected"
                } else {
                    const position = externalDropArea.mapToItem(
                        dockItemContainer, drag.x, drag.y)
                    dockItemContainer.updateLauncherDropPosition(
                        position.x, position.y)
                    dockItemContainer.externalDropState = "launcherAcceptable"
                    if (dockItemContainer.layoutController) {
                        dockItemContainer.layoutController.launcherDropTransitionActive = true
                    }
                }
                return
            }
            if (dockItemContainer.itemType !== "trash"
                    && !dockItemContainer.externalDropEnabled) {
                drag.accepted = false
                return
            }
            if (!drag.hasUrls) {
                drag.accepted = false
                return
            }
            drag.accept()
            dockItemContainer.externalDropState = "acceptable"
            if (dockItemContainer.itemType !== "trash") {
                dockItemContainer.beginExternalDropActivation()
            }
        }

        onPositionChanged: function(drag) {
            if (dockItemContainer.externalDropState === "launcherAcceptable") {
                const position = externalDropArea.mapToItem(
                    dockItemContainer, drag.x, drag.y)
                dockItemContainer.updateLauncherDropPosition(
                    position.x, position.y)
            }
            dockItemContainer.maintainLauncherDropAcceptance(drag)
        }

        onExited: {
            dockItemContainer.cancelExternalDropActivation()
            dockItemContainer.externalDropState = "none"
            dockItemContainer.launcherDropApplicationName = ""
            if (dockItemContainer.layoutController) {
                dockItemContainer.layoutController.launcherDropTransitionActive = false
            }
        }

        onDropped: function(drop) {
            dockItemContainer.cancelExternalDropActivation()
            const launcherCandidate
                = dockItemContainer.mayContainApplicationLauncher(drop)
            const launcherValidation = launcherCandidate
                ? dockItemContainer.validateLauncherDrop(drop.urls)
                : { "accepted": false }
            if (dockItemContainer.isApplicationLauncherDrag(
                    drop, launcherValidation)) {
                drop.accepted = launcherValidation.accepted
                if (launcherValidation.accepted
                        && dockItemContainer.launcherContainerDropTarget) {
                    dockItemContainer.applicationLauncherContainerDropped(
                        drop.urls, dockItemContainer)
                } else if (launcherValidation.accepted) {
                    const position = externalDropArea.mapToItem(
                        dockItemContainer, drop.x, drop.y)
                    dockItemContainer.updateLauncherDropPosition(
                        position.x, position.y)
                    dockItemContainer.applicationLauncherDropped(
                        drop.urls, dockItemContainer.launcherInsertionIndex(),
                        dockItemContainer)
                }
                dockItemContainer.externalDropState = "none"
                dockItemContainer.launcherDropApplicationName = ""
                if (dockItemContainer.layoutController) {
                    dockItemContainer.layoutController.launcherDropTransitionActive = false
                }
                return
            }
            if (dockItemContainer.itemType !== "trash"
                    && !dockItemContainer.externalDropEnabled) {
                drop.accepted = false
                dockItemContainer.externalDropState = "none"
                return
            }
            if (dockItemContainer.itemType === "trash" && drop.hasUrls) {
                dockItemContainer.layoutController.trashUrlsDropped(drop.urls)
                dockItemContainer.externalDropState = "none"
                return
            }
            dockItemContainer.externalUrlsDropped(
                drop.hasUrls ? drop.urls : [], dockItemContainer)
            dockItemContainer.externalDropState = "none"
        }
    }
    Timer {
        id: tooltipDelayTimer
        interval: Kirigami.Units.toolTipDelay
        running: dockItemContainer.showAnyTooltip && mouseArea.containsMouse
    }

    Component {
        id: textTooltipComponent

        DockTooltipBalloon {
            text: dockItemContainer.localizedItemName
            tailEdge: dockItemContainer.panelLocation === PlasmaCore.Types.TopEdge
                ? "top"
                : dockItemContainer.panelLocation === PlasmaCore.Types.LeftEdge
                    ? "left"
                    : dockItemContainer.panelLocation === PlasmaCore.Types.RightEdge
                        ? "right"
                        : "bottom"
        }
    }

    // The tooltip is a native window. Creating one per dock item at load costs
    // several megabytes even when no tooltip is ever shown, so it is created on
    // hover and released when the pointer leaves the item.
    Loader {
        id: tooltipDialogLoader
        active: dockItemContainer.showAnyTooltip && mouseArea.containsMouse
        sourceComponent: tooltipDialogComponent
    }

    Component {
        id: tooltipDialogComponent

        PlasmaCore.Dialog {
            // Plasma places the label against what the item shows on screen, so the
            // label follows the dock zoom instead of staying on the layout rect.
            visualParent: tooltipAnchor
            location: dockItemContainer.tooltipLocation
            type: PlasmaCore.Dialog.Tooltip
            // The comic balloon draws its own silhouette. The native tooltip frame
            // would otherwise paint a second rectangle behind it.
            backgroundHints: PlasmaCore.Dialog.NoBackground
            visible: dockItemContainer.visible
                && dockItemContainer.showAnyTooltip && mouseArea.containsMouse
                && !tooltipDelayTimer.running
                && tooltipContentLoader.status === Loader.Ready
                && tooltipContentLoader.implicitWidth > 0
                && tooltipContentLoader.implicitHeight > 0
            flags: Qt.ToolTip | Qt.FramelessWindowHint | Qt.WindowDoesNotAcceptFocus

            mainItem: Item {
                implicitWidth: tooltipContentLoader.implicitWidth
                implicitHeight: tooltipContentLoader.implicitHeight

                Loader {
                    id: tooltipContentLoader
                    anchors.fill: parent
                    sourceComponent: textTooltipComponent
                }
            }
        }
    }
}
