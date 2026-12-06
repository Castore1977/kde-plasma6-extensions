/*
    SPDX-License-Identifier: GPL-3.0-or-later
*/
import QtQuick
import org.kde.kwin
import "../code/layout.js" as Layout

Item {
    id: root

    property bool tilingEnabled: true
    property int gap: 8
    property real mainRatio: 2 / 3
    property bool autoCreateDesktop: true
    property bool centerFloating: true
    property bool dynamicDesktops: true
    property bool switchToLeftOnEmpty: true
    property var pendingEmptyDesktop: null

    property var lists: new Map()         // VirtualDesktop -> Window[]
    property var floating: new Set()      // Window
    property var tracked: new Set()       // Window
    property var interactiveMoving: new Set() // Window currently being moved interactively
    property var windowConns: new Map()   // Window -> [[signal, fn], ...]
    property var targets: new Map()       // Window -> rect
    property var minH: new Map()          // Window -> observed min height
    property var verifyTimers: new Map()  // VirtualDesktop -> { timer, list, rects, availStackH, tries }

    property bool alive: true
    property bool moving: false
    property bool placing: false
    property string workareaSig: ""

    readonly property int minsizeCheckMs: 250
    readonly property int verifyTries: 3

    function loadConfig() {
        tilingEnabled = KWin.readConfig("tilingEnabled", true);
        gap = parseInt(KWin.readConfig("gap", 8), 10);
        if (isNaN(gap) || gap < 0)
            gap = 8;
        var splitIdx = parseInt(KWin.readConfig("splitRatio", 0), 10);
        mainRatio = (splitIdx === 1) ? 0.5 : (2 / 3);
        autoCreateDesktop = KWin.readConfig("autoCreateDesktop", true);
        centerFloating = KWin.readConfig("centerFloating", true);
        dynamicDesktops = KWin.readConfig("dynamicDesktops", true);
        switchToLeftOnEmpty = KWin.readConfig("switchToLeftOnEmpty", true);
    }

    function desktopId(d) {
        return d ? d.id : "";
    }

    function desktopIndex(d) {
        if (!d)
            return -1;
        var ds = Workspace.desktops;
        for (var i = 0; i < ds.length; i++) {
            if (ds[i] === d || ds[i].id === d.id)
                return i;
        }
        return -1;
    }

    function primaryDesktop(w) {
        if (!w || w.onAllDesktops || !w.desktops || w.desktops.length === 0)
            return null;
        return w.desktops[0];
    }

    function isBaseTileable(w) {
        if (!w)
            return false;
        return w.normalWindow &&
               !w.popupWindow &&
               !w.transient &&
               !w.skipTaskbar &&
               !w.onAllDesktops &&
               w.resizeable &&
               w.moveable;
    }

    function isTileable(w) {
        return isBaseTileable(w) && !floating.has(w);
    }

    function isFloatCenterable(w) {
        if (!w || w.popupWindow || w.specialWindow)
            return false;
        return w.normalWindow || w.dialog || w.utility;
    }

    function listFor(d) {
        var list = lists.get(d);
        if (!list) {
            list = [];
            lists.set(d, list);
        }
        return list;
    }

    function visibleList(list) {
        var out = [];
        for (var i = 0; i < list.length; i++) {
            if (!list[i].minimized)
                out.push(list[i]);
        }
        return out;
    }

    function getWorkareaSig() {
        var d = Workspace.currentDesktop;
        if (!d)
            return "";
        var screens = Workspace.screens;
        var parts = [];
        for (var i = 0; i < screens.length; i++) {
            var a = Workspace.clientArea(KWin.MaximizeArea, screens[i], d);
            parts.push(a.x + "," + a.y + "," + a.width + "x" + a.height);
        }
        return parts.join(";");
    }

    function cancelVerify(d) {
        var entry = verifyTimers.get(d);
        if (!entry)
            return;
        entry.timer.stop();
        entry.timer.destroy();
        verifyTimers.delete(d);
    }

    function removeFromLists(w) {
        targets.delete(w);
        var entries = Array.from(lists.entries());
        for (var i = 0; i < entries.length; i++) {
            var d = entries[i][0];
            var list = entries[i][1];
            var idx = list.indexOf(w);
            if (idx < 0)
                continue;
            list.splice(idx, 1);
            if (list.length === 0) {
                cancelVerify(d);
                lists.delete(d);
            }
            return d;
        }
        return null;
    }

    function emptyDesktop(exclude) {
        var ds = Workspace.desktops;
        if (ds.length > 0) {
            var last = ds[ds.length - 1];
            var list = lists.get(last);
            var hasTiled = list && list.length > 0;
            if (last !== exclude && !hasTiled && !isDesktopOccupied(last))
                return last;
        }
        if (!autoCreateDesktop)
            return null;
        var newIdx = ds.length;
        Workspace.createDesktop(newIdx, "Desktop " + (newIdx + 1));
        return Workspace.desktops[Workspace.desktops.length - 1];
    }

    function overflow(w, activate, target) {
        var from = primaryDesktop(w);
        if (!target)
            target = emptyDesktop(from);
        if (!target)
            return null;
        removeFromLists(w);
        moving = true;
        try {
            w.desktops = [target];
        } finally {
            moving = false;
        }
        listFor(target).push(w);
        retile(target);
        if (activate) {
            Workspace.currentDesktop = target;
            Workspace.activeWindow = w;
        }
        return target;
    }

    // moved = true: window arrived from another desktop -> becomes main, last overflows.
    function insertWindow(w, d, opts) {
        if (!d)
            return;
        var activate = opts && opts.activate;
        var moved = opts && opts.moved;
        var list = listFor(d);
        if (list.indexOf(w) >= 0)
            return;
        if (w.maximizeMode !== 0)
            w.setMaximize(false, false);

        if (visibleList(list).length < Layout.MAX_TILES) {
            list.push(w);
            retile(d);
        } else if (moved) {
            list.unshift(w);
            var vis = visibleList(list);
            var last = vis[vis.length - 1];
            if (last)
                overflow(last, false, null);
            retile(d);
        } else {
            var target = overflow(w, activate, null);
            if (!target) {
                // autoCreateDesktop disabled: fallback to floating centered
                floating.add(w);
                centerWindow(w);
            }
        }
    }

    function centerWindow(w) {
        if (!centerFloating || !w)
            return;
        var area = Workspace.clientArea(KWin.MaximizeArea, w.output, Workspace.currentDesktop);
        var f = w.frameGeometry;
        var nx = Math.round(area.x + (area.width - f.width) / 2);
        var ny = Math.round(area.y + (area.height - f.height) / 2);
        placing = true;
        try {
            w.frameGeometry = Qt.rect(nx, ny, f.width, f.height);
        } finally {
            placing = false;
        }
    }

    function place(w, r) {
        var wasMaximized = w.maximizeMode !== 0;
        if (wasMaximized)
            w.setMaximize(false, false);
        var old = w.frameGeometry;
        if (!wasMaximized && Layout.sameRect(old, r))
            return;
        placing = true;
        try {
            w.frameGeometry = Qt.rect(r.x, r.y, r.width, r.height);
        } finally {
            placing = false;
        }
    }

    function computeDesktopLayout(d, list) {
        var area = Workspace.clientArea(KWin.MaximizeArea, list[0].output, d);
        var mh = list.length === 3
            ? [minH.get(list[1]) || 0, minH.get(list[2]) || 0]
            : null;
        return {
            rects: Layout.computeLayout(area, list.length, gap, mh, mainRatio),
            availStackH: area.height - 3 * gap
        };
    }

    function retile(d) {
        if (!d || !tilingEnabled)
            return;
        cancelVerify(d);
        var raw = lists.get(d) || [];
        var vis = visibleList(raw);
        var list = [];
        for (var i = 0; i < vis.length; i++) {
            if (!vis[i].fullScreen)
                list.push(vis[i]);
        }
        if (list.length === 0)
            return;
        var res = computeDesktopLayout(d, list);
        for (var j = 0; j < list.length; j++) {
            targets.set(list[j], res.rects[j]);
            place(list[j], res.rects[j]);
        }
        scheduleVerify(d, list, res.rects, res.availStackH, verifyTries);
    }

    function retileAll() {
        var keys = Array.from(lists.keys());
        for (var i = 0; i < keys.length; i++)
            retile(keys[i]);
    }

    function scheduleVerify(d, list, rects, availStackH, tries) {
        cancelVerify(d);
        var timer = Qt.createQmlObject(
            "import QtQuick; Timer { interval: " + minsizeCheckMs + "; repeat: false }",
            root,
            "verifyTimer"
        );
        verifyTimers.set(d, { timer: timer, list: list, rects: rects, availStackH: availStackH, tries: tries });
        timer.triggered.connect(function() {
            var entry = verifyTimers.get(d);
            if (!entry)
                return;
            verifyTimers.delete(d);
            timer.destroy();

            var curList = lists.get(d);
            var bad = [];
            for (var i = 0; i < entry.list.length; i++) {
                var w = entry.list[i];
                if (tracked.has(w) && curList && curList.indexOf(w) >= 0 &&
                    !w.minimized && !w.fullScreen &&
                    !Layout.sameRect(w.frameGeometry, entry.rects[i])) {
                    bad.push({ w: w, i: i });
                }
            }
            if (bad.length === 0)
                return;
            if (entry.tries > 1) {
                for (var b = 0; b < bad.length; b++)
                    place(bad[b].w, entry.rects[bad[b].i]);
                scheduleVerify(d, entry.list, entry.rects, entry.availStackH, entry.tries - 1);
                return;
            }
            var changed = false;
            for (var k = 0; k < bad.length; k++) {
                var win = bad[k].w;
                var idx = bad[k].i;
                var f = win.frameGeometry;
                var r = entry.rects[idx];
                var other = entry.list[idx === 1 ? 2 : 1];
                if (entry.list.length === 3 && idx >= 1 && f.width <= r.width + 2 &&
                    !minH.has(win) && !minH.has(other) &&
                    entry.availStackH - f.height >= Layout.MIN_STACK_HEIGHT) {
                    minH.set(win, f.height);
                    changed = true;
                    break;
                }
                if (f.width > r.width + 2 || f.height > r.height + 2) {
                    // Keep normal applications in tiling even if minSize exceeds the tile;
                    // record the clamped geometry as target to avoid fighting the toolkit.
                    targets.set(win, Qt.rect(f.x, f.y, f.width, f.height));
                }
            }
            if (changed)
                retile(d);
        });
        timer.start();
    }

    function connectWin(w, sig, fn) {
        sig.connect(fn);
        var list = windowConns.get(w);
        if (!list) {
            list = [];
            windowConns.set(w, list);
        }
        list.push([sig, fn]);
    }

    function disconnectWin(w) {
        var list = windowConns.get(w);
        if (!list)
            return;
        for (var i = 0; i < list.length; i++) {
            try {
                list[i][0].disconnect(list[i][1]);
            } catch (e) {}
        }
        windowConns.delete(w);
    }

    function trackWindow(w) {
        if (!w || tracked.has(w) || w.popupWindow || w.specialWindow)
            return;
        if (!w.normalWindow && !w.dialog && !w.utility)
            return;
        tracked.add(w);

        connectWin(w, w.closed, function() {
            if (!root || !root.alive) return;
            root.untrackWindow(w);
        });
        connectWin(w, w.desktopsChanged, function() {
            if (!root || !root.alive) return;
            root.onWindowDesktopsChanged(w);
        });
        connectWin(w, w.minimizedChanged, function() {
            if (!root || !root.alive) return;
            root.onWindowMinimizedChanged(w);
        });
        connectWin(w, w.fullScreenChanged, function() {
            if (!root || !root.alive) return;
            var d = root.primaryDesktop(w);
            if (d)
                root.retile(d);
        });
        connectWin(w, w.maximizedChanged, function() {
            if (!root || !root.alive) return;
            if (!root.placing && w.maximizeMode === 0) {
                var d = root.primaryDesktop(w);
                if (d)
                    root.retile(d);
            }
        });
        connectWin(w, w.moveResizedChanged, function() {
            if (!root || !root.alive) return;
            if (w.move)
                root.interactiveMoving.add(w);
        });
        connectWin(w, w.interactiveMoveResizeStarted, function() {
            if (!root || !root.alive) return;
            if (w.move)
                root.interactiveMoving.add(w);
        });
        connectWin(w, w.interactiveMoveResizeFinished, function() {
            if (!root || !root.alive) return;
            root.onInteractiveMoveResizeFinished(w);
        });
        connectWin(w, w.frameGeometryChanged, function() {
            if (!root || !root.alive) return;
            root.onFrameGeometryChanged(w);
        });
    }

    function untrackWindow(w) {
        var wasTracked = tracked.has(w);
        var cur = Workspace.currentDesktop;
        var occupying = wasTracked && isOccupyingWindow(w);
        var wasOnCurrent = Boolean(cur && w && !w.onAllDesktops && w.desktops && w.desktops.indexOf(cur) >= 0);

        disconnectWin(w);
        tracked.delete(w);
        floating.delete(w);
        interactiveMoving.delete(w);
        targets.delete(w);
        minH.delete(w);
        var d = removeFromLists(w);
        if (d) {
            if (d === cur)
                wasOnCurrent = true;
            retile(d);
        }
        if (switchToLeftOnEmpty && occupying && wasOnCurrent && !isDesktopOccupied(cur, w)) {
            pendingEmptyDesktop = cur;
            switchLeftTimer.restart();
        }
        scheduleDynamicDesktops();
    }

    function onWindowAdded(w) {
        if (!w || tracked.has(w))
            return;
        if (pendingEmptyDesktop && isOccupyingWindow(w) &&
            w.desktops && w.desktops.indexOf(pendingEmptyDesktop) >= 0) {
            switchLeftTimer.stop();
            pendingEmptyDesktop = null;
        }
        trackWindow(w);
        if (tilingEnabled) {
            if (isTileable(w)) {
                var d = primaryDesktop(w) || Workspace.currentDesktop;
                insertWindow(w, d, { activate: true, moved: false });
            } else if (isFloatCenterable(w) && !w.fullScreen && w.maximizeMode === 0) {
                centerWindow(w);
            }
        }
        scheduleDynamicDesktops();
    }

    function onWindowDesktopsChanged(w) {
        if (moving)
            return;
        if (tilingEnabled) {
            var cur = primaryDesktop(w);
            if (!cur || !lists.get(cur) || lists.get(cur).indexOf(w) < 0) {
                var old = removeFromLists(w);
                if (old)
                    retile(old);
                if (cur && isTileable(w))
                    insertWindow(w, cur, { activate: false, moved: true });
            }
        }
        scheduleDynamicDesktops();
    }

    function onWindowMinimizedChanged(w) {
        var d = primaryDesktop(w);
        if (!d)
            return;
        var list = lists.get(d);
        if (!list || list.indexOf(w) < 0)
            return;
        if (!w.minimized && visibleList(list).length > Layout.MAX_TILES)
            overflow(w, true, null);
        retile(d);
    }

    function onFrameGeometryChanged(w) {
        if (placing || !tilingEnabled || floating.has(w) ||
            w.minimized || w.fullScreen || w.maximizeMode !== 0 ||
            w.move || w.resize)
            return;
        var d = primaryDesktop(w);
        if (!d || verifyTimers.has(d))
            return;
        var target = targets.get(w);
        if (!target || Layout.sameRect(w.frameGeometry, target))
            return;
        var raw = lists.get(d) || [];
        var vis = visibleList(raw);
        var list = [];
        for (var i = 0; i < vis.length; i++) {
            if (!vis[i].fullScreen)
                list.push(vis[i]);
        }
        var idx = list.indexOf(w);
        if (idx < 0)
            return;
        var res = computeDesktopLayout(d, list);
        place(w, res.rects[idx]);
        scheduleVerify(d, list, res.rects, res.availStackH, 2);
    }

    function tileFloatingIntoSlot(w, d, px, py, cx, cy) {
        var list = listFor(d);
        var vis = [];
        for (var k = 0; k < list.length; k++) {
            if (!list[k].minimized && !list[k].fullScreen)
                vis.push(list[k]);
        }

        var area = Workspace.clientArea(KWin.MaximizeArea, w.output, d);
        var slotCount = Math.min(vis.length + 1, Layout.MAX_TILES);
        var mh = (slotCount === 3 && vis.length >= 2)
            ? [minH.get(vis[1]) || 0, minH.get(vis[2] || vis[1]) || 0]
            : null;
        var rects = Layout.computeLayout(area, slotCount, gap, mh, mainRatio);
        var slotIdx = Layout.findDropSlot(rects, px, py, cx, cy);
        if (slotIdx < 0)
            slotIdx = vis.length;

        floating.delete(w);
        if (w.maximizeMode !== 0)
            w.setMaximize(false, false);

        if (vis.length < Layout.MAX_TILES) {
            if (slotIdx >= vis.length) {
                list.push(w);
            } else {
                var insertAt = list.indexOf(vis[slotIdx]);
                list.splice(insertAt, 0, w);
            }
        } else {
            var replaceAt = list.indexOf(vis[slotIdx]);
            var displaced = vis[vis.length - 1];
            list.splice(replaceAt, 0, w);
            if (displaced && displaced !== w) {
                var target = overflow(displaced, false, null);
                if (!target) {
                    removeFromLists(displaced);
                    floating.add(displaced);
                    centerWindow(displaced);
                }
            }
        }
    }

    function onInteractiveMoveResizeFinished(w) {
        if (!w)
            return;
        var wasMove = interactiveMoving.delete(w);
        if (!tilingEnabled)
            return;
        var d = primaryDesktop(w);
        if (!d)
            return;
        var list = lists.get(d);
        var i = list ? list.indexOf(w) : -1;
        var pos = Workspace.cursorPos;
        var f = w.frameGeometry;
        var cx = f.x + f.width / 2;
        var cy = f.y + f.height / 2;
        if (i >= 0) {
            var target = null;
            for (var k = 0; k < list.length; k++) {
                var o = list[k];
                if (o === w || o.minimized || o.fullScreen)
                    continue;
                var r = targets.get(o) || o.frameGeometry;
                if (Layout.containsPoint(r, pos.x, pos.y)) {
                    target = o;
                    break;
                }
            }
            if (!target) {
                for (var k2 = 0; k2 < list.length; k2++) {
                    var o2 = list[k2];
                    if (o2 === w || o2.minimized || o2.fullScreen)
                        continue;
                    var r2 = targets.get(o2) || o2.frameGeometry;
                    if (Layout.containsPoint(r2, cx, cy)) {
                        target = o2;
                        break;
                    }
                }
            }
            if (target) {
                var j = list.indexOf(target);
                var tmp = list[i];
                list[i] = list[j];
                list[j] = tmp;
            }
        } else if (wasMove && isBaseTileable(w)) {
            tileFloatingIntoSlot(w, d, pos.x, pos.y, cx, cy);
        }
        retile(d);
    }

    function rebuild() {
        var keys = Array.from(verifyTimers.keys());
        for (var k = 0; k < keys.length; k++)
            cancelVerify(keys[k]);
        lists.clear();
        targets.clear();
        if (!tilingEnabled)
            return;

        var all = Workspace.windows;
        var byDesktop = new Map();
        for (var i = 0; i < all.length; i++) {
            var w = all[i];
            trackWindow(w);
            if (!isTileable(w))
                continue;
            var d = primaryDesktop(w);
            if (!d)
                continue;
            var arr = byDesktop.get(d);
            if (!arr) {
                arr = [];
                byDesktop.set(d, arr);
            }
            arr.push(w);
        }

        var sortedDesktops = Array.from(byDesktop.keys()).sort(function(a, b) {
            return desktopIndex(a) - desktopIndex(b);
        });
        var spill = null;
        for (var di = 0; di < sortedDesktops.length; di++) {
            var d = sortedDesktops[di];
            var windows = byDesktop.get(d);
            for (var wi = 0; wi < windows.length; wi++) {
                var win = windows[wi];
                var list = listFor(d);
                if (visibleList(list).length < Layout.MAX_TILES || win.minimized) {
                    list.push(win);
                    continue;
                }
                if (spill && visibleList(listFor(spill)).length >= Layout.MAX_TILES)
                    spill = null;
                spill = overflow(win, false, spill);
            }
        }
        retileAll();
    }

    // ---------- actions ----------

    function swapMain() {
        var w = Workspace.activeWindow;
        if (!w || !tilingEnabled)
            return;
        var d = primaryDesktop(w);
        if (!d)
            return;
        var list = lists.get(d);
        var i = list ? list.indexOf(w) : -1;
        if (i < 0)
            return;
        var j = 0;
        if (i === 0) {
            var other = null;
            for (var k = 1; k < list.length; k++) {
                if (!list[k].minimized) {
                    other = list[k];
                    break;
                }
            }
            if (!other)
                return;
            j = list.indexOf(other);
        }
        var tmp = list[i];
        list[i] = list[j];
        list[j] = tmp;
        retile(d);
    }

    function toggleFloat() {
        var w = Workspace.activeWindow;
        if (!w || !tilingEnabled)
            return;
        if (floating.delete(w)) {
            if (isTileable(w)) {
                var d = primaryDesktop(w) || Workspace.currentDesktop;
                insertWindow(w, d, { activate: true, moved: false });
            }
            return;
        }
        if (!isTileable(w))
            return;
        floating.add(w);
        var oldD = removeFromLists(w);
        centerWindow(w);
        if (oldD)
            retile(oldD);
    }

    function toggleTiling() {
        tilingEnabled = !tilingEnabled;
        if (tilingEnabled)
            rebuild();
    }

    function desktopCandidates(d) {
        var all = Workspace.windows;
        var out = [];
        for (var i = 0; i < all.length; i++) {
            var o = all[i];
            if (tracked.has(o) && !o.minimized && primaryDesktop(o) === d)
                out.push(o);
        }
        return out;
    }

    function focusDirection(dir) {
        var w = Workspace.activeWindow;
        if (!w || !tilingEnabled)
            return;
        var d = primaryDesktop(w) || Workspace.currentDesktop;
        var next = Layout.findNeighbor(w, desktopCandidates(d), dir);
        if (next)
            Workspace.activeWindow = next;
    }

    function swapDirection(dir) {
        var w = Workspace.activeWindow;
        if (!w || !tilingEnabled)
            return;
        var d = primaryDesktop(w);
        if (!d)
            return;
        var list = lists.get(d);
        var i = list ? list.indexOf(w) : -1;
        if (i < 0)
            return;
        var other = Layout.findNeighbor(w, desktopCandidates(d), dir);
        var j = other ? list.indexOf(other) : -1;
        if (j < 0)
            return;
        var tmp = list[i];
        list[i] = list[j];
        list[j] = tmp;
        retile(d);
    }

    function isOccupyingWindow(w) {
        if (!w)
            return false;
        return !w.onAllDesktops && !w.specialWindow && !w.popupWindow && !w.skipTaskbar;
    }

    function isDesktopOccupied(d, excludeWin) {
        if (!d)
            return false;
        var allWs = Workspace.windows;
        for (var i = 0; i < allWs.length; i++) {
            var w = allWs[i];
            if (w !== excludeWin && isOccupyingWindow(w) && w.desktops.indexOf(d) >= 0) {
                return true;
            }
        }
        return false;
    }

    function performSwitchLeftIfEmpty() {
        var d = pendingEmptyDesktop;
        pendingEmptyDesktop = null;
        if (!switchToLeftOnEmpty || !d || moving)
            return;
        if (Workspace.currentDesktop !== d)
            return;
        if (isDesktopOccupied(d))
            return;
        var idx = desktopIndex(d);
        if (idx < 0)
            return;
        var ds = Workspace.desktops;
        for (var i = idx - 1; i >= 0; i--) {
            if (isDesktopOccupied(ds[i])) {
                Workspace.currentDesktop = ds[i];
                return;
            }
        }
        for (var j = idx + 1; j < ds.length; j++) {
            if (isDesktopOccupied(ds[j])) {
                Workspace.currentDesktop = ds[j];
                return;
            }
        }
    }

    function scheduleDynamicDesktops() {
        if (dynamicDesktops)
            dynamicDesktopTimer.restart();
    }

    function syncDynamicDesktops() {
        if (!dynamicDesktops || moving)
            return;

        var cur = Workspace.currentDesktop;
        var ds = Workspace.desktops;
        if (!ds || ds.length === 0)
            return;

        // 1. Remove any empty desktop that is not the current desktop and not the trailing empty one
        for (var i = ds.length - 2; i >= 0; i--) {
            var d = ds[i];
            if (d !== cur && !isDesktopOccupied(d)) {
                cancelVerify(d);
                lists.delete(d);
                Workspace.removeDesktop(d);
            }
        }

        // Refresh list after removals
        ds = Workspace.desktops;
        cur = Workspace.currentDesktop;
        if (ds.length === 0)
            return;

        // 2. Ensure there is always one empty desktop at the right end
        var last = ds[ds.length - 1];
        if (isDesktopOccupied(last)) {
            Workspace.createDesktop(ds.length, "Desktop " + (ds.length + 1));
        } else if (ds.length >= 2) {
            // If last two are both empty and we're not on the last one, trim extra trailing empty desktop
            var prev = ds[ds.length - 2];
            if (!isDesktopOccupied(prev) && last !== cur) {
                cancelVerify(last);
                lists.delete(last);
                Workspace.removeDesktop(last);
            }
        }
    }

    Timer {
        id: switchLeftTimer
        interval: 120
        repeat: false
        onTriggered: root.performSwitchLeftIfEmpty()
    }

    Timer {
        id: dynamicDesktopTimer
        interval: 80
        repeat: false
        onTriggered: root.syncDynamicDesktops()
    }

    Timer {
        id: workareaTimer
        interval: 150
        repeat: false
        onTriggered: {
            var sig = root.getWorkareaSig();
            if (sig !== root.workareaSig) {
                root.workareaSig = sig;
                root.minH.clear();
            }
            root.retileAll();
        }
    }

    Connections {
        target: Workspace
        function onWindowAdded(w) { root.onWindowAdded(w); }
        function onWindowRemoved(w) { root.untrackWindow(w); }
        function onCurrentDesktopChanged() {
            if (root.pendingEmptyDesktop && Workspace.currentDesktop !== root.pendingEmptyDesktop) {
                switchLeftTimer.stop();
                root.pendingEmptyDesktop = null;
            }
            root.scheduleDynamicDesktops();
        }
        function onScreensChanged() { workareaTimer.restart(); }
        function onVirtualScreenSizeChanged() { workareaTimer.restart(); }
        function onDesktopLayoutChanged() { workareaTimer.restart(); }
    }

    ShortcutHandler {
        name: "TileWindows: Swap with Main"
        text: "TileWindows: Swap focused window with main"
        sequence: "Meta+Return"
        onActivated: root.swapMain()
    }
    ShortcutHandler {
        name: "TileWindows: Toggle Floating"
        text: "TileWindows: Toggle floating"
        sequence: "Meta+Shift+F"
        onActivated: root.toggleFloat()
    }
    ShortcutHandler {
        name: "TileWindows: Pause / Resume Tiling"
        text: "TileWindows: Pause / resume tiling"
        sequence: "Meta+Shift+T"
        onActivated: root.toggleTiling()
    }
    ShortcutHandler {
        name: "TileWindows: Focus Left"
        text: "TileWindows: Focus left"
        sequence: "Meta+Alt+Left"
        onActivated: root.focusDirection("left")
    }
    ShortcutHandler {
        name: "TileWindows: Focus Right"
        text: "TileWindows: Focus right"
        sequence: "Meta+Alt+Right"
        onActivated: root.focusDirection("right")
    }
    ShortcutHandler {
        name: "TileWindows: Focus Up"
        text: "TileWindows: Focus up"
        sequence: "Meta+Alt+Up"
        onActivated: root.focusDirection("up")
    }
    ShortcutHandler {
        name: "TileWindows: Focus Down"
        text: "TileWindows: Focus down"
        sequence: "Meta+Alt+Down"
        onActivated: root.focusDirection("down")
    }
    ShortcutHandler {
        name: "TileWindows: Swap Left"
        text: "TileWindows: Swap window left"
        sequence: "Meta+Shift+Left"
        onActivated: root.swapDirection("left")
    }
    ShortcutHandler {
        name: "TileWindows: Swap Right"
        text: "TileWindows: Swap window right"
        sequence: "Meta+Shift+Right"
        onActivated: root.swapDirection("right")
    }
    ShortcutHandler {
        name: "TileWindows: Swap Up"
        text: "TileWindows: Swap window up"
        sequence: "Meta+Shift+Up"
        onActivated: root.swapDirection("up")
    }
    ShortcutHandler {
        name: "TileWindows: Swap Down"
        text: "TileWindows: Swap window down"
        sequence: "Meta+Shift+Down"
        onActivated: root.swapDirection("down")
    }

    Component.onCompleted: {
        loadConfig();
        workareaSig = getWorkareaSig();
        rebuild();
        scheduleDynamicDesktops();
    }

    Component.onDestruction: {
        alive = false;
        switchLeftTimer.stop();
        dynamicDesktopTimer.stop();
        workareaTimer.stop();
        var keys = Array.from(verifyTimers.keys());
        for (var i = 0; i < keys.length; i++)
            cancelVerify(keys[i]);
        var wins = Array.from(windowConns.keys());
        for (var j = 0; j < wins.length; j++)
            disconnectWin(wins[j]);
    }
}
