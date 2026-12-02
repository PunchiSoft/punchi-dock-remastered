// SPDX-License-Identifier: GPL-2.0-or-later

import QtQuick
import QtQuick.Window
import QtTest
import "../contents/ui/components/punchimenu" as PunchiMenu

TestCase {
    id: testCase

    name: "PunchiMenuFullscreenStability"
    when: windowShown

    Component {
        id: hostComponent

        Window {
            width: 1366
            height: 768
            visible: true
            property alias menu: menu

            PunchiMenu.PunchiMenuOverlay {
                id: menu
                systemDiscovery: null
                anchors.fill: parent
                applicationOrderMode: "alphabetical"
            }
        }
    }

    function init() {
        failOnWarning(/.?/)
    }

    function catalog(reverse) {
        return Array.from({ length: 80 }, (_, index) => ({
            name: "Application " + String(reverse ? 79 - index : index).padStart(2, "0"),
            storageId: "test-" + index + ".desktop",
            icon: "applications-other"
        }))
    }

    function openMenu(loaded) {
        const host = createTemporaryObject(hostComponent, testCase)
        verify(host !== null)
        host.requestActivate()
        tryCompare(host, "active", true)
        const menu = host.menu
        if (loaded) {
            menu.applicationCatalog = catalog(false)
            menu.applicationCatalogLoaded = true
            menu.openOverlay()
        } else {
            menu.menuOpen = true
        }
        return menu
    }

    function descendant(item, predicate) {
        for (const child of item.children) {
            if (predicate(child)) {
                return child
            }
            const match = descendant(child, predicate)
            if (match) {
                return match
            }
        }
        return null
    }

    function cell(menu, index) {
        const findCell = () => descendant(menu, item => item.globalIndex === index)
        tryVerify(() => findCell() !== null)
        return findCell()
    }

    function highlight(cell) {
        const result = descendant(cell, item => item.transformSelf !== undefined)
        verify(result !== null)
        return result
    }

    function test_catalogRefreshAppliesOnNextOpening() {
        const menu = openMenu(true)
        tryCompare(menu, "pageCount", 3)
        const first = cell(menu, 0)
        compare(first.modelData.appStorageId, "test-0.desktop")
        menu.setCurrentApplication(menu.pageCapacity)
        const selectedIndex = menu.currentApplicationIndex

        menu.applicationCatalog = catalog(true)
        wait(0)
        compare(menu.pageCount, 3)
        compare(menu.currentApplicationIndex, selectedIndex)
        compare(cell(menu, 0).modelData.appStorageId, "test-0.desktop")

        menu.menuOpen = false
        menu.openOverlay()
        compare(cell(menu, 0).modelData.appStorageId, "test-79.desktop")
        menu.applicationOrderMode = "manual"
        compare(cell(menu, 0).modelData.appStorageId, "test-0.desktop")
    }

    function test_firstCatalogLoadsWhileOpen() {
        const menu = openMenu(false)
        compare(menu.pageCount, 0)
        menu.applicationCatalog = catalog(false)
        menu.applicationCatalogLoaded = true
        tryCompare(menu, "pageCount", 3)
        compare(cell(menu, 0).modelData.appStorageId, "test-0.desktop")
    }

    function test_keyboardKeepsOneFrameAcrossPages() {
        const menu = openMenu(true)
        const first = cell(menu, 0)
        const second = cell(menu, 1)
        tryCompare(menu, "applicationHoverAllowed", true)
        mouseMove(menu, 5, 5)
        mouseMove(first, first.width / 2, first.height / 2)
        tryCompare(highlight(first), "hovered", true)
        mouseMove(second, second.width / 2, second.height / 2)
        tryCompare(highlight(second), "hovered", true)
        compare(highlight(first).color.a, 0)
        mouseMove(first, first.width / 2, first.height / 2)
        tryCompare(highlight(first), "hovered", true)

        menu.forceActiveFocus()
        keyClick(Qt.Key_Right)
        tryCompare(menu, "currentApplicationIndex", 1)
        compare(highlight(first).border.width, 0)
        compare(highlight(second).border.width, 2)

        menu.setCurrentApplication(menu.pageCapacity - 1)
        keyClick(Qt.Key_Right)
        tryCompare(menu, "currentApplicationIndex", menu.pageCapacity)
        tryCompare(menu, "pageTransitionActive", false)
        const nextPageCell = cell(menu, menu.pageCapacity)
        verify(!menu.pointerEmphasis)
        compare(highlight(nextPageCell).border.width, 2)
        mouseMove(nextPageCell, nextPageCell.width / 2 + 5, nextPageCell.height / 2)
        tryCompare(menu, "pointerEmphasis", true)
        tryCompare(highlight(nextPageCell), "hovered", true)
        compare(highlight(nextPageCell).border.width, 0)
    }
}
