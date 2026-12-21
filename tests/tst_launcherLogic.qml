import QtQuick
import QtTest
import "../contents/ui/launcherLogic.js" as Logic

TestCase {
    name: "LauncherLogic"

    function test_firstLetter() {
        compare(Logic.firstLetter("Zoom"), "Z");
        compare(Logic.firstLetter("  dolphin"), "D");
        compare(Logic.firstLetter("mpv Media Player"), "M");
        compare(Logic.firstLetter("7-Zip"), "");
        compare(Logic.firstLetter(""), "");
        compare(Logic.firstLetter(null), "");
    }

    function test_firstRowForLetter() {
        const names = ["Alacritty", "Ark", "Bazaar", "mpv", "Zed"];
        const model = {
            count: names.length,
            index: function(row) { return { row: row }; },
            data: function(idx) { return names[idx.row]; }
        };
        compare(Logic.firstRowForLetter(model, "A"), 0);
        compare(Logic.firstRowForLetter(model, "b"), 2);
        compare(Logic.firstRowForLetter(model, "M"), 3);
        compare(Logic.firstRowForLetter(model, "Z"), 4);
        compare(Logic.firstRowForLetter(model, "Q"), -1);
        compare(Logic.firstRowForLetter(null, "A"), -1);
        compare(Logic.firstRowForLetter({ count: "bad" }, "A"), -1);
    }

    function test_reorderTarget() {
        compare(Logic.reorderTarget(0, 0, 36, 4), 0);
        compare(Logic.reorderTarget(35, 0, 36, 4), 0);
        compare(Logic.reorderTarget(36, 0, 36, 4), 1);
        compare(Logic.reorderTarget(143, 0, 36, 4), 3);
        compare(Logic.reorderTarget(999, 0, 36, 4), 3);
        compare(Logic.reorderTarget(10, 72, 36, 4), 2);
        compare(Logic.reorderTarget(10, 0, 0, 4), 3);
        compare(Logic.reorderTarget(10, 0, 36, 0), -1);
    }

    function test_pointInRect() {
        const r = { x: 100, y: 50, width: 200, height: 80 };
        verify(Logic.pointInRect({ x: 100, y: 50 }, r));
        verify(Logic.pointInRect({ x: 300, y: 130 }, r));
        verify(!Logic.pointInRect({ x: 99, y: 50 }, r));
        verify(!Logic.pointInRect({ x: 301, y: 130 }, r));
        verify(!Logic.pointInRect({ x: 150, y: 131 }, r));
    }

    function test_luminance() {
        verify(Math.abs(Logic.luminance({ r: 1, g: 1, b: 1 }) - 1) < 0.001);
        compare(Logic.luminance({ r: 0, g: 0, b: 0 }), 0);
        verify(Math.abs(Logic.luminance({ r: 0.5, g: 0.5, b: 0.5 }) - 0.214) < 0.01);
        compare(Logic.luminance(null), 0);
        // Breeze light highlight cyan (#3daee9) is too light for white text.
        verify(Logic.luminance({ r: 61 / 255, g: 174 / 255, b: 233 / 255 }) > 0.3);
    }
}
