// SPDX-License-Identifier: GPL-2.0-or-later

import QtQuick
import QtQuick.Window
import QtTest
import "../contents/ui/components/punchimenu" as PunchiMenu

// Guards the proportional page grid across the resolutions laptops and desktop
// displays use in the regions the project targets, from 1366x768 to 4K and
// their fractional-scaling equivalents.
TestCase {
    id: testCase

    name: "PunchiMenuResolutionMatrix"
    when: windowShown

    readonly property var resolutions: [
        { "width": 1366, "height": 732, "label": "1366x768 laptop" },
        { "width": 1600, "height": 864, "label": "1600x900 laptop" },
        { "width": 1920, "height": 1044, "label": "1920x1080 desktop" },
        { "width": 2560, "height": 1404, "label": "2560x1440 display" },
        { "width": 3840, "height": 2124, "label": "3840x2160 4K" },
        { "width": 1536, "height": 828, "label": "1920x1080 at 125%" },
        { "width": 1280, "height": 684, "label": "1920x1080 at 150%" },
        { "width": 1093, "height": 578, "label": "1366x768 at 125%" }
    ]

    property var hostWindow: null

    Component {
        id: windowComponent

        Window {
            id: hostWindow
            width: 1366
            height: 732
            visible: true

            property alias overlay: overlay

            PunchiMenu.PunchiMenuOverlay {
                id: overlay
                anchors.fill: parent
                systemDiscovery: null
                applicationCatalog: [
                    { name: "Alpha", icon: "applications-other", storageId: "alpha.desktop" },
                    { name: "Bravo", icon: "applications-other", storageId: "bravo.desktop" },
                    { name: "Charlie", icon: "applications-other", storageId: "charlie.desktop" },
                    { name: "Delta", icon: "applications-other", storageId: "delta.desktop" },
                    { name: "Echo", icon: "applications-other", storageId: "echo.desktop" },
                    { name: "Foxtrot", icon: "applications-other", storageId: "foxtrot.desktop" },
                    { name: "Golf", icon: "applications-other", storageId: "golf.desktop" },
                    { name: "Hotel", icon: "applications-other", storageId: "hotel.desktop" },
                    { name: "India", icon: "applications-other", storageId: "india.desktop" },
                    { name: "Juliet", icon: "applications-other", storageId: "juliet.desktop" },
                    { name: "Kilo", icon: "applications-other", storageId: "kilo.desktop" },
                    { name: "Lima", icon: "applications-other", storageId: "lima.desktop" }
                ]
                applicationCatalogLoaded: true
                applicationLayoutController: controller
                menuOpen: true
            }

            QtObject {
                id: controller

                signal transactionCommitted(string transactionId,
                    string operation, string subjectId)
                signal transactionFailed(string transactionId,
                    string operation, string errorCode)

                property var layoutDocument: ({
                    version: 1,
                    nodes: [
                        { type: "application", storageId: "alpha.desktop" },
                        { type: "application", storageId: "bravo.desktop" },
                        { type: "application", storageId: "charlie.desktop" },
                        { type: "application", storageId: "delta.desktop" },
                        { type: "application", storageId: "echo.desktop" },
                        { type: "application", storageId: "foxtrot.desktop" },
                        { type: "application", storageId: "golf.desktop" },
                        { type: "application", storageId: "hotel.desktop" },
                        { type: "application", storageId: "india.desktop" },
                        { type: "application", storageId: "juliet.desktop" },
                        { type: "application", storageId: "kilo.desktop" },
                        { type: "application", storageId: "lima.desktop" }
                    ]
                })
                property bool transactionPending: false
                property bool canUndo: false

                function requestMoveNode(nodeId, beforeNodeId) {
                    return { accepted: true }
                }
                function requestAddApplicationToFolder(storageId, folderId) {
                    return { accepted: true }
                }
                function discardUndoHistory() {
                }
                function requestUndo() {
                    return { accepted: false }
                }
            }
        }
    }

    function initTestCase() {
        hostWindow = createTemporaryObject(windowComponent, null)
        verify(hostWindow !== null)
        wait(50)
        verify(hostWindow.overlay !== null)
    }

    function applyResolution(resolution) {
        hostWindow.width = resolution.width
        hostWindow.height = resolution.height
        wait(120)
        verify(hostWindow.overlay.gridColumns >= 7,
            resolution.label + ": columns below the minimum")
        verify(hostWindow.overlay.gridColumns <= 12,
            resolution.label + ": columns above the maximum")
        verify(hostWindow.overlay.gridRows >= 5,
            resolution.label + ": rows below the minimum")
        verify(hostWindow.overlay.gridRows <= 8,
            resolution.label + ": rows above the maximum")
        compare(hostWindow.overlay.pageCapacity,
            hostWindow.overlay.gridColumns * hostWindow.overlay.gridRows,
            resolution.label + ": page capacity must be columns x rows")
        verify(hostWindow.overlay.effectiveIconSize <= 160,
            resolution.label + ": icon above the cap")
    }

    function test_defaultGridFitsEveryResolution() {
        for (const resolution of testCase.resolutions) {
            testCase.applyResolution(resolution)
            verify(hostWindow.overlay.gridCellWidth > 0,
                resolution.label + ": empty cell width")
            verify(hostWindow.overlay.gridCellHeight
                > hostWindow.overlay.applicationLabelLineHeight,
                resolution.label + ": the cell cannot hold its label")
            // The 40 px floor is the reference target from 1366x768 upwards at
            // 100% scaling. Below that the viewport is physically smaller than
            // the reference cell and the icon shrinks to keep the label.
            // Below the reference viewport height the 40 px target no longer
            // fits five rows, so only a legibility floor is guaranteed.
            const floor = resolution.height >= 700 ? 40 : 16
            verify(hostWindow.overlay.effectiveIconSize >= floor,
                resolution.label + ": icon " + hostWindow.overlay.effectiveIconSize
                + " below the floor " + floor)
        }
    }

    function test_requestedMaximumClampsToViewport() {
        for (const resolution of testCase.resolutions) {
            testCase.applyResolution(resolution)
            hostWindow.overlay.requestedColumns = 12
            hostWindow.overlay.requestedRows = 8
            wait(120)
            const availableWidth = hostWindow.overlay.gridCellWidth
                * hostWindow.overlay.gridColumns
            const expectedColumns = Math.min(12,
                Math.max(7, Math.floor(availableWidth / 96)))
            compare(hostWindow.overlay.gridColumns, expectedColumns,
                resolution.label + ": columns clamp to the cell width")
            const availableHeight = hostWindow.overlay.gridCellHeight
                * hostWindow.overlay.gridRows
            const expectedRows = Math.min(8, Math.max(5, Math.floor(
                availableHeight / hostWindow.overlay.gridMinimumCellHeight)))
            compare(hostWindow.overlay.gridRows, expectedRows,
                resolution.label + ": rows clamp to the cell height")
            verify(hostWindow.overlay.gridRows >= 5,
                resolution.label + ": rows below the minimum")
            verify(hostWindow.overlay.gridRows <= 8,
                resolution.label + ": rows above the maximum")
            verify(hostWindow.overlay.effectiveIconSize >= 16,
                resolution.label + ": icon below the absolute floor")
            hostWindow.overlay.requestedColumns = 7
            hostWindow.overlay.requestedRows = 5
            wait(120)
        }
    }
}
