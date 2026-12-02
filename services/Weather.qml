pragma Singleton

import Quickshell
import QtQuick
import qs.config

// Weather for the clock panel (ClockPopup), from Open-Meteo (free, no account
// or key): now + the next days, for the city chosen in Configurações → Clima
// (Preferences.weatherPlace). Only asked for when the clock panel opens, and
// at most every 15 minutes.
//
//   Weather.refresh(false)          asks only if what it has is old
//   Weather.findPlaces("Recife")    city search → Weather.matches
Singleton {
    id: root

    readonly property var place: Preferences.weatherPlace
    readonly property string unit: Preferences.weatherUnit

    // { temp, feels, code, isDay, humidity, wind } / [{ date, code, max, min }]
    property var current: null
    property var days: []
    property real updatedAt: 0
    property string error: ""
    property bool loading: false
    // What the data is for (another city or unit = ask again)
    property string dataFor: ""
    readonly property string wantedFor: place ? `${place.lat},${place.lon},${unit}` : ""

    onWantedForChanged: {
        current = null;
        days = [];
        error = "";
        if (wantedFor) refresh(true);
    }

    function refresh(force: bool) {
        if (!place || loading) return;
        if (!force && dataFor === wantedFor && Date.now() - updatedAt < 15 * 60 * 1000) return;
        const forWhat = wantedFor;
        const url = "https://api.open-meteo.com/v1/forecast"
            + `?latitude=${place.lat}&longitude=${place.lon}`
            + "&current=temperature_2m,apparent_temperature,weather_code,is_day,relative_humidity_2m,wind_speed_10m"
            + "&daily=weather_code,temperature_2m_max,temperature_2m_min"
            + "&timezone=auto&forecast_days=4"
            + (unit === "f" ? "&temperature_unit=fahrenheit&wind_speed_unit=mph" : "");
        loading = true;
        get(url, (data, problem) => {
            loading = false;
            // The city / unit changed meanwhile: this answer is stale, ask for the
            // new one (its own refresh was skipped while this one was loading)
            if (forWhat !== wantedFor) {
                refresh(true);
                return;
            }
            if (problem) {
                error = problem;
                return;
            }
            const c = data.current;
            current = {
                temp: c.temperature_2m, feels: c.apparent_temperature, code: c.weather_code,
                isDay: c.is_day === 1, humidity: c.relative_humidity_2m, wind: c.wind_speed_10m
            };
            const d = data.daily;
            days = d.time.map((date, i) => ({
                date: new Date(date + "T12:00:00"), code: d.weather_code[i],
                max: d.temperature_2m_max[i], min: d.temperature_2m_min[i]
            }));
            error = "";
            dataFor = forWhat;
            updatedAt = Date.now();
        });
    }

    // ===== City search (Configurações → Clima) =====
    // [{ name, region, country, lat, lon }]; null = no search yet
    property var matches: null
    property bool searching: false

    function findPlaces(name: string) {
        matches = null;
        if (!name) return;
        searching = true;
        const url = "https://geocoding-api.open-meteo.com/v1/search"
            + `?name=${encodeURIComponent(name)}&count=6&format=json&language=${Preferences.language === "en" ? "en" : "pt"}`;
        get(url, (data, problem) => {
            searching = false;
            if (problem) {
                error = problem;
                matches = [];
                return;
            }
            matches = (data.results ?? []).map(r => ({
                name: r.name, region: r.admin1 ?? "", country: r.country ?? "",
                lat: r.latitude, lon: r.longitude
            }));
        });
    }
    function clearMatches() { matches = null; }

    // GET → JSON; done(data, problem) — problem "" when it worked
    function get(url: string, done) {
        const request = new XMLHttpRequest();
        request.timeout = 10000;
        request.onreadystatechange = () => {
            if (request.readyState !== XMLHttpRequest.DONE) return;
            if (request.status !== 200) {
                done(null, request.status === 0 ? I18n.t("sem conexão") : `HTTP ${request.status}`);
                return;
            }
            try {
                done(JSON.parse(request.responseText), "");
            } catch (e) {
                done(null, I18n.t("resposta inválida"));
            }
        };
        request.open("GET", url);
        request.send();
    }

    // ===== Text and icons =====
    // "24°" / "75°"
    function degrees(value: real): string {
        return Math.round(value) + "°";
    }

    // WMO weather code → { text, icon (Lucide) }
    function describe(code: int, isDay: bool): var {
        const night = isDay === false;
        if (code === 0) return { text: I18n.t("Céu limpo"), icon: night ? "moon" : "sun" };
        if (code <= 2) return { text: I18n.t("Parcialmente nublado"), icon: night ? "cloud-moon" : "cloud-sun" };
        if (code === 3) return { text: I18n.t("Nublado"), icon: "cloud" };
        if (code === 45 || code === 48) return { text: I18n.t("Neblina"), icon: "cloud-fog" };
        if (code >= 51 && code <= 57) return { text: I18n.t("Garoa"), icon: "cloud-drizzle" };
        if (code >= 61 && code <= 67) return { text: I18n.t("Chuva"), icon: "cloud-rain" };
        if (code >= 71 && code <= 77) return { text: I18n.t("Neve"), icon: "cloud-snow" };
        if (code >= 80 && code <= 82) return { text: I18n.t("Pancadas de chuva"), icon: "cloud-rain" };
        if (code === 85 || code === 86) return { text: I18n.t("Neve"), icon: "cloud-snow" };
        if (code >= 95) return { text: I18n.t("Tempestade"), icon: "cloud-lightning" };
        return { text: "", icon: "cloud" };
    }
}
