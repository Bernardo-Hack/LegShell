.pragma library

// Small time / text helpers used all over the shell (they used to be copied
// into each file). Import with a relative path:
//   import "../config/TimeUtil.js" as TimeUtil
//
//   pad2(7)                → "07"
//   minutesOf(date)        → minutes since midnight (0–1439)
//   formatMinutes(390)     → "06:30"
//   stepMinutes(390, 1)    → 405 (±15 min per step, wrapping around midnight)
//   inRange(m, from, to)   → is m in [from, to)? (the range may cross midnight)
//   utcOffset(date)        → "UTC−03:00"
//   duration(187)          → "3:07"     duration(187, true) → "03:07"
//   duration(3725)         → "1:02:05"
//   capitalize("quarta")   → "Quarta"
//   normalize("Ação")      → "acao" (what the launcher's search compares)

function pad2(n) {
    return String(n).padStart(2, "0");
}

function minutesOf(date) {
    return date.getHours() * 60 + date.getMinutes();
}

function formatMinutes(minutes) {
    return `${pad2(Math.floor(minutes / 60) % 24)}:${pad2(minutes % 60)}`;
}

function stepMinutes(minutes, step) {
    return ((minutes + step * 15) % 1440 + 1440) % 1440;
}

// 18:30 → 06:30 crosses midnight: then it's "after from OR before to"
function inRange(minutes, from, to) {
    return from <= to ? (minutes >= from && minutes < to) : (minutes >= from || minutes < to);
}

// From the local time (= the computer's time zone)
function utcOffset(date) {
    const off = -date.getTimezoneOffset();
    const abs = Math.abs(off);
    return `UTC${off < 0 ? "−" : "+"}${pad2(Math.floor(abs / 60))}:${pad2(abs % 60)}`;
}

// Seconds → "m:ss" ("mm:ss" with padMinutes), or "h:mm:ss" from an hour up
function duration(seconds, padMinutes) {
    const s = Math.max(0, Math.floor(seconds));
    const h = Math.floor(s / 3600);
    const m = Math.floor(s / 60) % 60;
    if (h > 0) return `${h}:${pad2(m)}:${pad2(s % 60)}`;
    return `${padMinutes ? pad2(m) : m}:${pad2(s % 60)}`;
}

function capitalize(text) {
    return text ? text.charAt(0).toUpperCase() + text.slice(1) : "";
}

function normalize(text) {
    return (text ?? "").normalize("NFD").replace(/[\u0300-\u036f]/g, "").toLowerCase();
}
