.pragma library

var MAX_TILES = 3;
var MIN_STACK_HEIGHT = 150;

function sameRect(a, b) {
    if (!a || !b)
        return false;
    return Math.abs(a.x - b.x) <= 1 &&
           Math.abs(a.y - b.y) <= 1 &&
           Math.abs(a.width - b.width) <= 2 &&
           Math.abs(a.height - b.height) <= 2;
}

function containsPoint(r, px, py) {
    return px >= r.x && px < r.x + r.width && py >= r.y && py < r.y + r.height;
}

function findDropSlot(rects, px, py, cx, cy) {
    if (!rects || rects.length === 0)
        return -1;
    for (var i = 0; i < rects.length; i++) {
        if (containsPoint(rects[i], px, py))
            return i;
    }
    for (var j = 0; j < rects.length; j++) {
        if (containsPoint(rects[j], cx, cy))
            return j;
    }
    var best = 0;
    var bestDist = Infinity;
    for (var k = 0; k < rects.length; k++) {
        var r = rects[k];
        var dx = (r.x + r.width / 2) - px;
        var dy = (r.y + r.height / 2) - py;
        var dist = dx * dx + dy * dy;
        if (dist < bestDist) {
            bestDist = dist;
            best = k;
        }
    }
    return best;
}

// n = 1: full; n = 2: mainRatio | (1 - mainRatio); n = 3: mainRatio | stack (top/bottom)
function computeLayout(area, n, gap, minH, mainRatio) {
    var x = area.x + gap;
    var y = area.y + gap;
    var w = area.width - 2 * gap;
    var h = area.height - 2 * gap;
    if (n === 1)
        return [{ x: x, y: y, width: w, height: h }];

    var ratio = (typeof mainRatio === "number" && mainRatio > 0 && mainRatio < 1) ? mainRatio : (2 / 3);
    var mw = Math.round((w - gap) * ratio);
    var sx = x + mw + gap;
    var sw = w - mw - gap;
    var rects = [{ x: x, y: y, width: mw, height: h }];

    if (n === 2) {
        rects.push({ x: sx, y: y, width: sw, height: h });
    } else {
        var h1 = Math.round((h - gap) / 2);
        var h2 = h - h1 - gap;
        if (minH) {
            var m1 = minH[0] || 0;
            var m2 = minH[1] || 0;
            if (m1 > h1 && h - m1 - gap >= MIN_STACK_HEIGHT) {
                h1 = m1;
                h2 = h - h1 - gap;
            } else if (m2 > h2 && h - m2 - gap >= MIN_STACK_HEIGHT) {
                h2 = m2;
                h1 = h - h2 - gap;
            }
        }
        rects.push(
            { x: sx, y: y, width: sw, height: h1 },
            { x: sx, y: y + h1 + gap, width: sw, height: h2 }
        );
    }
    return rects;
}

function findNeighbor(win, candidates, dir) {
    var f = win.frameGeometry;
    var cx = f.x + f.width / 2;
    var cy = f.y + f.height / 2;
    var best = null;
    var bestScore = Infinity;

    for (var i = 0; i < candidates.length; i++) {
        var o = candidates[i];
        if (o === win || o.minimized)
            continue;
        var r = o.frameGeometry;
        var dx = r.x + r.width / 2 - cx;
        var dy = r.y + r.height / 2 - cy;
        var main = 0;
        var side = 0;
        if (dir === "left") {
            main = -dx;
            side = dy;
        } else if (dir === "right") {
            main = dx;
            side = dy;
        } else if (dir === "up") {
            main = -dy;
            side = dx;
        } else {
            main = dy;
            side = dx;
        }
        if (main <= 0)
            continue;
        var score = main + 2 * Math.abs(side);
        if (score < bestScore) {
            best = o;
            bestScore = score;
        }
    }
    return best;
}
