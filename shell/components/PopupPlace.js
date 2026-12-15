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
