.pragma library

// Sunrise and sunset for a day and a place, computed here (no internet): the
// usual sunrise equation (the same math as the "suncalc" library). Good to
// about a minute — plenty for switching the theme.
//
//   times(new Date(), -30.03, -51.23) → { sunrise: Date, sunset: Date }
//   null when the sun doesn't rise or set that day (polar day / night)

const RAD = Math.PI / 180;
const DAY_MS = 86400000;
const J1970 = 2440588;
const J2000 = 2451545;
const J0 = 0.0009;
const OBLIQUITY = RAD * 23.4397;      // tilt of the Earth's axis
const SUN_ALTITUDE = -0.833 * RAD;    // sun's top edge at the horizon (with refraction)

function toJulian(date) { return date.valueOf() / DAY_MS - 0.5 + J1970; }
function fromJulian(j) { return new Date((j + 0.5 - J1970) * DAY_MS); }

function times(date, lat, lon) {
    const lw = RAD * -lon;
    const phi = RAD * lat;
    const d = toJulian(date) - J2000;

    // The solar noon nearest to that day
    const n = Math.round(d - J0 - lw / (2 * Math.PI));
    const approxNoon = J0 + lw / (2 * Math.PI) + n;
    const M = RAD * (357.5291 + 0.98560028 * approxNoon);                  // mean anomaly
    const C = RAD * (1.9148 * Math.sin(M) + 0.02 * Math.sin(2 * M) + 0.0003 * Math.sin(3 * M));
    const L = M + C + RAD * 102.9372 + Math.PI;                             // ecliptic longitude
    const dec = Math.asin(Math.sin(OBLIQUITY) * Math.sin(L));              // declination
    const noon = J2000 + approxNoon + 0.0053 * Math.sin(M) - 0.0069 * Math.sin(2 * L);

    // How far from noon the sun crosses the horizon
    const cosW = (Math.sin(SUN_ALTITUDE) - Math.sin(phi) * Math.sin(dec)) / (Math.cos(phi) * Math.cos(dec));
    if (cosW < -1 || cosW > 1) return null;
    const w = Math.acos(cosW);

    const setApprox = J0 + (w + lw) / (2 * Math.PI) + n;
    const set = J2000 + setApprox + 0.0053 * Math.sin(M) - 0.0069 * Math.sin(2 * L);
    const rise = noon - (set - noon);
    return { sunrise: fromJulian(rise), sunset: fromJulian(set) };
}
