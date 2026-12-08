// Copyright (c) Nicholas Fedor 2026 <nick@nickfedor.com>
// Copyright (c) Octávio Richter 2026
// SPDX-License-Identifier: AGPL-3.0-or-later

pragma ComponentBehavior: Bound

import QtQuick

// Owns the D-Bus connection to the plasmoid-aiusage daemon and turns its snapshot
// into display-ready values. Every view binds to this object only.
QtObject {
    id: model

    property var snapshot: null
    property string lastJson: ""
    // Wall clock for countdowns. It ticks once a minute and on demand.
    property double now: Date.now()

    // An empty choice opens the provider with available usage.
    property string selectedProvider: ""

    // The widget's own settings, which main.qml binds to the applet
    // configuration. A color is "#rrggbb", such as "#d97757", or "" for the
    // theme's.
    property string claudeColor: ""
    property string codexColor: ""
    property bool showBothProviders: false

    readonly property var codexSnapshot: snapshot ? snapshot.codex ?? null : null
    readonly property bool showingCodex: codexSnapshot !== null && (selectedProvider === "codex"
        || (selectedProvider === "" && trustedBars(snapshot).length === 0 && trustedBars(codexSnapshot).length > 0))
    // The popup lists both providers instead of switching between them. A
    // stopped service gets one notice for both, so it falls back to one.
    readonly property bool showingBoth: showBothProviders && codexSnapshot !== null && serviceRunning
    readonly property var current: showingCodex ? codexSnapshot : snapshot
    readonly property string currentProvider: showingCodex ? "codex" : "claude"
    readonly property string title: codexSnapshot ? i18n("Claude and Codex usage") : i18n("Claude usage")
    readonly property string usageUrl: usageUrlOf(currentProvider)

    readonly property bool serviceRunning: daemon.running
    readonly property string status: statusOf(current)
    readonly property bool hasData: hasDataOf(current)
    readonly property double ageMs: ageOf(current)
    readonly property bool isStale: !serviceRunning || (stale(snapshot) && stale(codexSnapshot))
    readonly property bool dimBars: currentSection.dimBars
    readonly property string plan: currentSection.plan

    // What the popup shows for the current provider. See sectionOf.
    readonly property var currentSection: sectionOf(current, currentProvider)

    // The popup's sections: one per provider when showingBoth, otherwise the
    // current provider's alone.
    readonly property var sections: showingBoth ? [sectionOf(snapshot, "claude"), sectionOf(codexSnapshot, "codex")]
                                                : [currentSection]

    // Rows for the popup, in the order the daemon sends them.
    readonly property var rows: currentSection.rows

    // Replaces the bar list when there is nothing trustworthy to show.
    readonly property var emptyState: currentSection.emptyState

    readonly property string footerText: currentSection.footerText
    readonly property string footerRight: currentSection.footerRight

    // "positive", "neutral", "negative" or "muted"
    readonly property string footerTone: currentSection.footerTone

    // With two providers, each gets one row. Otherwise show the available limits.
    readonly property var panelBars: {
        const claude = trustedBars(snapshot);
        const codex = trustedBars(codexSnapshot);
        if (claude.length > 0 && codex.length > 0) {
            return [panelEntry(claude[0], i18n("Claude"), "claude"), panelEntry(codex[0], i18n("Codex"), "codex")];
        }
        const provider = claude.length > 0 ? "claude" : "codex";
        const bars = claude.length > 0 ? claude : codex;
        return bars.length > 0 ? bars.slice(0, 2).map(b => panelEntry(b, b.short, provider)) : [placeholderEntry];
    }

    // The panel's compact mode: one number for each provider with usage, the
    // same limit its panel row shows.
    readonly property var providerBars: {
        const out = [];
        const claude = trustedBars(snapshot);
        const codex = trustedBars(codexSnapshot);
        if (claude.length > 0) {
            out.push(panelEntry(claude[0], i18n("Claude"), "claude"));
        }
        if (codex.length > 0) {
            out.push(panelEntry(codex[0], i18n("Codex"), "codex"));
        }
        return out.length > 0 ? out : [placeholderEntry];
    }

    // Stands in for the panel's limits when there are none to trust.
    readonly property var placeholderEntry: ({ short: "7d", percent: 0, percentText: "–", level: 0, provider: "" })

    readonly property string tooltipText: {
        if (codexSnapshot && serviceRunning) {
            return [providerTooltip(i18n("Claude"), snapshot), providerTooltip(i18n("Codex"), codexSnapshot)].join("\n");
        }
        if (emptyState) {
            return emptyState.title;
        }
        const lines = [];
        for (const r of rows) {
            lines.push(r.leftText !== "" ? i18n("%1 %2 · %3", r.label, r.percentText, r.leftText.toLowerCase())
                                        : i18n("%1 %2", r.label, r.percentText));
        }
        lines.push(footerText);
        return lines.join("\n");
    }

    // One provider's part of the popup: its name, plan and usage page, its
    // rows, a notice in place of rows with nothing to trust, and its status.
    function sectionOf(source: var, provider: string): var {
        const codex = provider === "codex";
        return {
            provider: provider,
            name: codex ? i18n("Codex") : i18n("Claude"),
            plan: source ? source.plan : "",
            usageUrl: usageUrlOf(provider),
            rows: rowsOf(source, provider),
            emptyState: emptyStateOf(source, codex),
            dimBars: dimBarsOf(source),
            footerText: footerTextOf(source, codex),
            footerRight: footerRightOf(source),
            footerTone: footerToneOf(source),
        };
    }

    function usageUrlOf(provider: string): string {
        return provider === "codex" ? "https://chatgpt.com/codex/settings/usage" : "https://claude.ai/settings/usage";
    }

    function statusOf(source: var): string {
        return !serviceRunning ? "not_running" : (source ? source.status : "starting");
    }

    function hasDataOf(source: var): bool {
        return source !== null && source !== undefined && source.fetchedAtMs > 0;
    }

    function ageOf(source: var): double {
        return hasDataOf(source) ? Math.max(0, now - source.fetchedAtMs) : 0;
    }

    function dimBarsOf(source: var): bool {
        return statusOf(source) === "token_expired" || (hasDataOf(source) && ageOf(source) > 3600000);
    }

    function rowsOf(source: var, provider: string): var {
        const out = [];
        if (!source) {
            return out;
        }
        for (const b of source.bars) {
            const reset = b.resetsAtMs > 0 && b.resetsAtMs <= now;
            out.push({
                label: b.label,
                percent: reset ? 0 : b.percent,
                percentText: percentText(reset ? 0 : b.percent),
                level: reset ? 0 : b.level,
                leftText: reset ? i18n("Reset · awaiting next update")
                    : (b.resetsAtMs > 0 ? i18n("Resets in %1", duration(b.resetsAtMs - now)) : ""),
                rightText: reset || b.resetsAtMs <= 0 ? "" : clock(b.resetsAtMs),
                provider: provider,
            });
        }
        const x = source.extraUsage;
        if (x) {
            out.push({
                label: i18n("Extra usage"),
                percent: x.percent === null ? 0 : x.percent,
                percentText: x.used,
                level: x.level,
                leftText: x.limitReached ? i18n("Monthly limit reached")
                    : (x.limit !== "" ? i18n("of %1 monthly limit", x.limit) : i18n("No monthly limit")),
                rightText: x.percent === null ? "" : i18n("%1 used", percentText(x.percent)),
                provider: provider,
            });
        }
        return out;
    }

    function emptyStateOf(source: var, codex: bool): var {
        const status = statusOf(source);
        const hasData = hasDataOf(source);
        if (codex && serviceRunning && status !== "starting"
            && (!hasData || status === "no_data" || status === "logged_out" || status === "auth_error")) {
            return { title: i18n("Codex usage unavailable"), body: source.message, button: "" };
        }
        switch (status) {
        case "not_running":
            return { title: i18n("plasmoid-aiusage isn't running"),
                     body: i18n("The background service should start with this widget. Check it with: systemctl --user status plasmoid-aiusage"),
                     button: i18n("Try again") };
        case "logged_out":
            return { title: i18n("Claude Code isn't signed in"),
                     body: i18n("Run claude in a terminal and sign in with /login. Usage appears here automatically."),
                     button: "" };
        case "auth_error":
            return { title: i18n("Claude Code's login was not accepted"),
                     body: source.message + ". " + i18n("Run claude and sign in again with /login."),
                     button: "" };
        case "no_data":
            return { title: i18n("No usage data yet"),
                     body: i18n("Cache-only mode shows what Claude Code saved. Open /usage in Claude Code once."),
                     button: "" };
        }
        if (!hasData) {
            return { title: i18n("Loading usage…"), body: "", button: "" };
        }
        return null;
    }

    function footerTextOf(source: var, codex: bool): string {
        const hasData = hasDataOf(source);
        const ageMs = ageOf(source);
        switch (statusOf(source)) {
        case "not_running": return i18n("Service unavailable");
        case "logged_out": return i18n("No credentials found");
        case "auth_error": return i18n("Login rejected");
        case "no_data": return codex ? i18n("No Codex limits available") : i18n("Waiting for Claude Code");
        case "starting": return i18n("Starting");
        case "token_expired": return codex ? i18n("Paused until Codex is used again")
                                           : i18n("Paused until Claude Code is used again");
        case "rate_limited": return hasData ? i18n("Rate limited · data from %1", ago(ageMs)) : i18n("Rate limited");
        case "offline": return hasData ? i18n("Offline · data from %1", ago(ageMs)) : i18n("Offline");
        case "error": return hasData ? i18n("Usage endpoint error · data from %1", ago(ageMs)) : i18n("Usage endpoint error");
        }
        return ageMs < 60000 ? i18n("Updated just now") : i18n("Updated %1", ago(ageMs));
    }

    function footerRightOf(source: var): string {
        if (!source || !serviceRunning) {
            return "";
        }
        const status = statusOf(source);
        // The whole login lapses after a while and then needs /login.
        const loginLeft = source.loginExpiresAtMs - now;
        if (status === "ok" && source.loginExpiresAtMs > 0 && loginLeft < 3 * 86400000) {
            return loginLeft > 0 ? i18n("Login expires in %1", duration(loginLeft)) : i18n("Login expired");
        }
        if (status === "token_expired" && hasDataOf(source)) {
            return i18n("Data from %1", clock(source.fetchedAtMs));
        }
        const next = source.nextUpdateAtMs;
        if (next <= 0 || status === "logged_out" || status === "auth_error") {
            return "";
        }
        const left = next - now;
        if (status === "rate_limited" || status === "offline" || status === "error") {
            return left > 60000 ? i18n("Retry in %1", duration(left)) : i18n("Retrying soon");
        }
        return left > 60000 ? i18n("Next check in %1", duration(left)) : "";
    }

    function footerToneOf(source: var): string {
        switch (statusOf(source)) {
        case "ok": return "positive";
        case "rate_limited":
        case "offline":
        case "error": return "neutral";
        case "not_running":
        case "logged_out":
        case "auth_error": return "negative";
        }
        return "muted";
    }

    function trustedBars(source: var): var {
        return source && source.fetchedAtMs > 0 && source.status !== "logged_out" && source.status !== "auth_error"
                ? source.bars.filter(b => !b.credit) : [];
    }

    function stale(source: var): bool {
        return trustedBars(source).length === 0 || source.status === "token_expired" || now - source.fetchedAtMs > 3600000;
    }

    function providerTooltip(name: string, source: var): string {
        const entries = trustedBars(source).slice(0, 2).map(b => i18n("%1 %2", b.short, panelEntry(b, b.short, "").percentText));
        return i18nc("provider and its usage", "%1: %2", name, entries.length ? entries.join(", ") : i18n("No usage data"));
    }

    function panelEntry(b: var, label: string, provider: string): var {
        const reset = b.resetsAtMs > 0 && b.resetsAtMs <= now;
        const p = reset ? 0 : b.percent;
        return { short: label, percent: p, percentText: percentText(p), level: reset ? 0 : b.level, provider: provider };
    }

    // A provider's color from the settings, or fallback when it has none.
    // Views pass the theme's accent color, which differs between the panel
    // and the popup.
    function accent(provider: string, fallback: color): color {
        const hex = provider === "claude" ? claudeColor : provider === "codex" ? codexColor : "";
        return /^#[0-9a-f]{6}$/i.test(hex) ? Qt.color(hex) : fallback;
    }

    function percentText(p: real): string {
        return i18nc("percentage", "%1%", Math.floor(p));
    }

    // Countdown such as "1 hr 12 min" or "6 days", matching the daemon's alerts.
    function duration(ms: real): string {
        if (ms < 60000) {
            return i18n("less than a minute");
        }
        const mins = Math.round(ms / 60000);
        const days = Math.floor(mins / 1440);
        const hours = Math.floor(mins / 60) % 24;
        const minutes = mins % 60;
        if (days >= 2) {
            return i18np("%1 day", "%1 days", days);
        }
        if (days === 1) {
            return hours > 0 ? i18n("1 day %1 hr", hours) : i18n("1 day");
        }
        if (hours > 0) {
            return minutes > 0 ? i18n("%1 hr %2 min", hours, minutes) : i18n("%1 hr", hours);
        }
        return i18n("%1 min", minutes);
    }

    function ago(ms: real): string {
        return ms < 60000 ? i18n("just now") : i18n("%1 ago", duration(ms));
    }

    // Reset time: "Today 3:20 PM", "Tomorrow 1:00 AM", "Tue 8:00 AM" or a date.
    function clock(ms: real): string {
        const d = new Date(ms);
        const today = new Date(now);
        today.setHours(0, 0, 0, 0);
        const day = new Date(ms);
        day.setHours(0, 0, 0, 0);
        const diffDays = Math.round((day - today) / 86400000);
        const time = d.toLocaleTimeString(Qt.locale(), Locale.ShortFormat);
        if (diffDays === 0) {
            return i18n("Today %1", time);
        }
        if (diffDays === 1) {
            return i18n("Tomorrow %1", time);
        }
        if (diffDays > 1 && diffDays < 7) {
            return Qt.locale().dayName(d.getDay(), Locale.ShortFormat) + " " + time;
        }
        return d.toLocaleDateString(Qt.locale(), Locale.ShortFormat) + " " + time;
    }

    function readSnapshot() {
        const json = daemon.json;
        if (json === "" || json === lastJson) {
            return;
        }
        try {
            const s = JSON.parse(json);
            if (s && s.v === 1) {
                lastJson = json;
                snapshot = s;
                now = Date.now();
            }
        } catch (e) {
            console.warn("plasmoid-aiusage: unreadable snapshot", e);
        }
    }

    // Asks the daemon for a fresh fetch. The daemon rate-limits these, and the
    // call also starts the daemon through D-Bus activation when it is down.
    function requestRefresh() {
        now = Date.now();
        daemon.call("Refresh", [], () => {}, reply => console.warn("plasmoid-aiusage: Refresh failed:", reply.error.message));
    }

    function refreshIfAllowed() {
        now = Date.now();
        const allowed = [snapshot, codexSnapshot].some(source => {
            const at = source?.refreshAllowedAtMs;
            return at !== null && at !== undefined && now >= at;
        });
        if (!serviceRunning || allowed) {
            requestRefresh();
        }
    }

    readonly property Daemon daemon: Daemon {
        propertyName: "Snapshot"
        onJsonChanged: model.readSnapshot()
    }

    readonly property Timer ticker: Timer {
        interval: 60000
        repeat: true
        running: true
        onTriggered: model.now = Date.now()
    }
}
