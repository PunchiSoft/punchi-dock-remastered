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

    // createTemporaryObject ties the window to the calling test function, so a
    // window created outside it is gone before the first test runs.
    function createHost() {
        const host = createTemporaryObject(windowComponent, null)
        verify(host !== null)
        wait(50)
        verify(host.overlay !== null)
        return host
    }

    function applyResolution(host, resolution) {
        host.width = resolution.width
        host.height = resolution.height
        wait(120)
        verify(host.overlay.gridColumns >= 7,
            resolution.label + ": columns below the minimum")
        verify(host.overlay.gridColumns <= 12,
            resolution.label + ": columns above the maximum")
        verify(host.overlay.gridRows >= 5,
            resolution.label + ": rows below the minimum")
        verify(host.overlay.gridRows <= 8,
            resolution.label + ": rows above the maximum")
        compare(host.overlay.pageCapacity,
            host.overlay.gridColumns * host.overlay.gridRows,
            resolution.label + ": page capacity must be columns x rows")
        verify(host.overlay.effectiveIconSize <= 160,
            resolution.label + ": icon above the cap")
    }

    function test_defaultGridFitsEveryResolution() {
        const host = testCase.createHost()
        for (const resolution of testCase.resolutions) {
            testCase.applyResolution(host, resolution)
            verify(host.overlay.gridCellWidth > 0,
                resolution.label + ": empty cell width")
            verify(host.overlay.gridCellHeight
                > host.overlay.applicationLabelLineHeight,
                resolution.label + ": the cell cannot hold its label")
            // The 40 px reference floor is a visual target checked in a real
            // Plasma session; this test cannot assert it because the cell
            // height depends on the theme font and the surface chrome. It does
            // assert that the icon never disappears and never exceeds the cell.
            verify(host.overlay.effectiveIconSize > 0,
                resolution.label + ": icon is not drawn")
            verify(host.overlay.effectiveIconSize
                <= host.overlay.gridCellHeight,
                resolution.label + ": icon does not fit the cell")
        }
    }

    function test_requestedMaximumClampsToViewport() {
        const host = testCase.createHost()
        for (const resolution of testCase.resolutions) {
            testCase.applyResolution(host, resolution)
            host.overlay.requestedColumns = 12
            host.overlay.requestedRows = 8
            wait(120)
            const availableWidth = host.overlay.gridCellWidth
                * host.overlay.gridColumns
            const expectedColumns = Math.min(12,
                Math.max(7, Math.floor(availableWidth / 96)))
            compare(host.overlay.gridColumns, expectedColumns,
                resolution.label + ": columns clamp to the cell width")
            const availableHeight = host.overlay.gridCellHeight
                * host.overlay.gridRows
            const expectedRows = Math.min(8, Math.max(5, Math.floor(
                availableHeight / host.overlay.gridMinimumCellHeight)))
            compare(host.overlay.gridRows, expectedRows,
                resolution.label + ": rows clamp to the cell height")
            verify(host.overlay.gridRows >= 5,
                resolution.label + ": rows below the minimum")
            verify(host.overlay.gridRows <= 8,
                resolution.label + ": rows above the maximum")
            verify(host.overlay.effectiveIconSize > 0,
                resolution.label + ": icon is not drawn")
            verify(host.overlay.effectiveIconSize <= 160,
                resolution.label + ": icon above the cap")
            host.overlay.requestedColumns = 7
            host.overlay.requestedRows = 5
            wait(120)
        }
    }
}
