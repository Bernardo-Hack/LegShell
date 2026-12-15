.pragma library

// Where a popup window (PopupWindow) hangs from its item, when the window is
// `pad` px bigger than its card on every side (the room for the shadow,
// Theme.surface.shadowRoom): the anchor point moves `pad` px towards the
// item, so the CARD still sits `gap` px away from it.
//
//   side "bottom" / "top"  below / above the item, centered on it
//                          (anchor.edges / gravity: Edges.Bottom / Edges.Top)
//   side "left" / "right"  beside it, centered on it (Edges.Left / Edges.Right)
//   alignTop: true         beside it, the card's top at the item's top
//                          (edges Left|Top or Right|Top, gravity Left|Bottom or Right|Bottom)
//
// The rect still covers the item where it can (the compositor flips a popup
// that doesn't fit to the rect's other side), at least 1 px.
function rect(width, height, side, gap, pad, alignTop) {
    const d = gap - pad;   // from the item's edge to the window's edge (negative: overlapping it)
    const top = alignTop ? -pad : 0;
    const tall = alignTop ? 1 : height;
    switch (side) {
    case "top": return Qt.rect(0, -d, width, Math.max(1, height + d));
    case "left": return Qt.rect(-d, top, Math.max(1, width + d), tall);
    case "right": {
        const x0 = Math.min(0, width + d - 1);
        return Qt.rect(x0, top, width + d - x0, tall);
    }
    default: {
        const y0 = Math.min(0, height + d - 1);
        return Qt.rect(0, y0, width, height + d - y0);
    }
    }
}

// The room around a hover hint's box (bar, dock, launcher). On the side that
// faces the item it's only `gap`, never the full shadow room: the hint's
// window must not lie over the item. Hyprland puts the mouse on a popup that
// covers it as soon as it maps, whatever its input mask says, so the item
// lost the hover the moment its hint showed (and the hint went away). The
// shadow is cut on that side, where it falls on the item anyway.
//   rect(w, h, side, gap, pads.near, false) places it; the box goes at
//   (pads.left, pads.top) in a window of box + left + right × box + top + bottom.
function tipPads(side, gap, pad) {
    const near = Math.min(gap, pad);
    return {
        near: near,
        left: side === "right" ? near : pad,
        right: side === "left" ? near : pad,
        top: side === "bottom" ? near : pad,
        bottom: side === "top" ? near : pad
    };
}
