// Copyright (c) Nicholas Fedor 2026 <nick@nickfedor.com>
// Copyright (c) Octávio Richter 2026
// SPDX-License-Identifier: AGPL-3.0-or-later

import QtQuick
import QtTest
import "../../plasmoid/contents/ui"

// Covers which limits the panel and the popup show, and the widget's appearance
// settings. No daemon runs here, so the model reports the service as not
// running and keeps showing the snapshot it was given.
Item {
    id: root

    // Plasma provides these to a widget at runtime. Substituting the arguments
    // is all the model's values need.
    function i18n(text, ...args) {
        return args.reduce((out, arg, index) => out.replace("%" + (index + 1), arg), text);
    }

    function i18nc(context, text, ...args) {
        return i18n(text, ...args);
    }

    function i18np(singular, plural, count, ...args) {
        return i18n(count === 1 ? singular : plural, count, ...args);
    }

    Component {
        id: modelComponent
        UsageModel {}
    }

    TestCase {
        name: "UsageModel"

        // Builds one bar of a snapshot.
        function bar(label, percent, credit) {
            return { short: label, label: label, percent: percent, level: 0, resetsAtMs: 0, credit: credit === true };
        }

        // Returns a model holding a snapshot with the given bars.
        function modelWith(bars, fetchedAtMs) {
            const model = createTemporaryObject(modelComponent, root);
            verify(model !== null);
            model.snapshot = { status: "ok", plan: "", fetchedAtMs: fetchedAtMs, bars: bars };
            return model;
        }

        function shorts(model) {
            return model.panelBars.map(b => b.short);
        }

        // Returns a model with Claude's 5h at 66% and 7d at 17%, and Codex's
        // 5h at 23% and 7d at 42%.
        function modelWithBoth() {
            const now = Date.now();
            const model = modelWith([bar("5h", 66), bar("7d", 17)], now);
            model.snapshot = Object.assign({}, model.snapshot, {
                codex: { status: "ok", plan: "Plus", fetchedAtMs: now, bars: [bar("5h", 23), bar("7d", 42)] }
            });
            return model;
        }

        function test_withSessionLimit() {
            const model = modelWith([bar("5h", 66), bar("7d", 17), bar("Fable", 0)], Date.now());
            compare(shorts(model), ["5h", "7d"]);
        }

        function test_withoutSessionLimit() {
            const model = modelWith([bar("7d", 49), bar("Fable", 8)], Date.now());
            compare(shorts(model), ["7d", "Fable"]);
            compare(model.panelBars[0].percentText, "49%");
            compare(model.panelBars[1].percentText, "8%");
        }

        function test_creditNeverTakesARow() {
            const model = modelWith([bar("Credit", 64, true), bar("7d", 49)], Date.now());
            compare(shorts(model), ["7d"]);
        }

        function test_onlyCreditShowsThePlaceholder() {
            const model = modelWith([bar("Credit", 64, true)], Date.now());
            compare(shorts(model), ["7d"]);
            compare(model.panelBars[0].percentText, "–");
        }

        function test_noDataShowsThePlaceholder() {
            const model = modelWith([bar("5h", 66), bar("7d", 17)], 0);
            compare(shorts(model), ["7d"]);
            compare(model.panelBars[0].percentText, "–");
        }

        function test_bothProvidersGetAPanelRow() {
            const now = Date.now();
            const model = modelWith([bar("5h", 66), bar("7d", 17)], now);
            model.snapshot = Object.assign({}, model.snapshot, {
                codex: { status: "ok", plan: "Plus", fetchedAtMs: now, bars: [bar("7d", 42)] }
            });
            compare(shorts(model), ["Claude", "Codex"]);
            compare(model.panelBars[1].percentText, "42%");
            model.selectedProvider = "codex";
            compare(model.rows.length, 1);
            compare(model.rows[0].percent, 42);
        }

        function test_codexAvailableWhenClaudeIsSignedOut() {
            const now = Date.now();
            const model = modelWith([], 0);
            model.snapshot = {
                status: "logged_out", bars: [], fetchedAtMs: 0,
                codex: { status: "ok", plan: "Plus", fetchedAtMs: now, bars: [bar("5h", 23), bar("7d", 42)] }
            };
            verify(model.showingCodex);
            compare(shorts(model), ["5h", "7d"]);
            compare(model.rows.length, 2);
        }

        function test_passedResetShowsZero() {
            const passed = bar("7d", 49);
            passed.resetsAtMs = Date.now() - 60000;
            passed.level = 2;
            const model = modelWith([passed], Date.now());
            compare(model.panelBars[0].percent, 0);
            compare(model.panelBars[0].level, 0);
        }

        function test_panelBarsNameTheirProvider() {
            compare(modelWithBoth().panelBars.map(b => b.provider), ["claude", "codex"]);
            const claudeOnly = modelWith([bar("5h", 66), bar("7d", 17)], Date.now());
            compare(claudeOnly.panelBars.map(b => b.provider), ["claude", "claude"]);
            compare(claudeOnly.rows.map(r => r.provider), ["claude", "claude"]);
        }

        function test_compactModeShowsOneNumberPerProvider() {
            const model = modelWithBoth();
            compare(model.providerBars.map(b => b.short), ["Claude", "Codex"]);
            compare(model.providerBars.map(b => b.percentText), ["66%", "23%"]);
            compare(model.providerBars.map(b => b.provider), ["claude", "codex"]);
        }

        function test_compactModeWithOneProvider() {
            const model = modelWith([bar("5h", 66), bar("7d", 17)], Date.now());
            compare(model.providerBars.map(b => b.short), ["Claude"]);
            compare(model.providerBars[0].percentText, "66%");
        }

        function test_compactModeWithoutDataShowsThePlaceholder() {
            const model = modelWith([bar("5h", 66)], 0);
            compare(model.providerBars.length, 1);
            compare(model.providerBars[0].percentText, "–");
            compare(model.providerBars[0].provider, "");
        }

        function test_accentFollowsTheSettings() {
            const model = modelWithBoth();
            const theme = Qt.color("#3daee9");
            verify(Qt.colorEqual(model.accent("claude", theme), theme));
            model.claudeColor = "#D97757";
            model.codexColor = "#10A37F";
            verify(Qt.colorEqual(model.accent("claude", theme), "#d97757"));
            verify(Qt.colorEqual(model.accent("codex", theme), "#10a37f"));
            verify(Qt.colorEqual(model.accent("", theme), theme));
        }

        function test_accentIgnoresAnInvalidColor() {
            const model = modelWithBoth();
            const theme = Qt.color("#3daee9");
            for (const value of ["red", "#d9775", "#d97", "d97757", "#d97757ff", " "]) {
                model.claudeColor = value;
                verify(Qt.colorEqual(model.accent("claude", theme), theme), value);
            }
        }

        function test_oneSectionWithoutShowBoth() {
            const model = modelWithBoth();
            compare(model.sections.length, 1);
            compare(model.sections[0].provider, "claude");
            compare(model.sections[0].rows.length, 2);
            model.selectedProvider = "codex";
            compare(model.sections[0].provider, "codex");
            compare(model.sections[0].plan, "Plus");
        }

        // Without a running service there is one notice for both providers.
        function test_showBothNeedsTheService() {
            const model = modelWithBoth();
            model.showBothProviders = true;
            verify(!model.showingBoth);
            compare(model.sections.length, 1);
        }

        function test_sectionOfDescribesEachProvider() {
            const model = modelWithBoth();
            const claude = model.sectionOf(model.snapshot, "claude");
            const codex = model.sectionOf(model.codexSnapshot, "codex");
            compare(claude.name, "Claude");
            compare(codex.name, "Codex");
            compare(claude.rows.map(r => r.percent), [66, 17]);
            compare(codex.rows.map(r => r.percent), [23, 42]);
            compare(codex.rows.map(r => r.provider), ["codex", "codex"]);
            compare(codex.usageUrl, "https://chatgpt.com/codex/settings/usage");
            compare(claude.usageUrl, "https://claude.ai/settings/usage");
        }
    }
}
