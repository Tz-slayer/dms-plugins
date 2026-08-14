import json
import re
import unittest
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]


class WidgetModeContractTest(unittest.TestCase):
    def test_manifest_registers_a_dankbar_widget(self):
        manifest = json.loads((ROOT / "plugin.json").read_text(encoding="utf-8"))

        self.assertEqual(manifest["id"], "dankIsland")
        self.assertEqual(manifest["type"], "widget")
        self.assertIn("dankbar-widget", manifest["capabilities"])
        self.assertEqual(manifest["component"], "./DankIsland.qml")
        self.assertNotIn("components", manifest)
        self.assertTrue((ROOT / "DankIsland.qml").is_file())

    def test_widget_routes_basepill_clicks_to_a_custom_popout(self):
        widget_path = ROOT / "DankIsland.qml"

        self.assertTrue(widget_path.is_file(), "DankIsland.qml must exist")

        source = widget_path.read_text(encoding="utf-8")
        self.assertRegex(source, r"PluginComponent\s*\{")
        self.assertRegex(source, r"horizontalBarPill\s*:\s*Component\s*\{")
        self.assertRegex(source, r"verticalBarPill\s*:\s*Component\s*\{")
        self.assertRegex(source, r"pillClickAction\s*:")
        self.assertRegex(source, r"DankIslandPopout\s*\{")
        self.assertIn("setTriggerPosition", source)
        self.assertIn("islandPopout.toggle()", source)
        self.assertNotRegex(source, r"popoutContent\s*:")

    def test_custom_popout_reuses_dms_positioning_and_animation(self):
        popout_path = ROOT / "DankIslandPopout.qml"

        self.assertTrue(popout_path.is_file(), "DankIslandPopout.qml must exist")

        source = popout_path.read_text(encoding="utf-8")
        self.assertRegex(source, r"DankPopout\s*\{")
        self.assertIn('layerNamespace: "dms:plugins:dank-island"', source)
        self.assertRegex(source, r"property real revealProgress\s*:")
        self.assertRegex(source, r"Behavior on revealProgress\s*\{")
        self.assertRegex(source, r"onShouldBeVisibleChanged\s*:")
        self.assertRegex(source, r"onBackgroundClicked\s*:")
        self.assertIn("animationScaleCollapsed", source)

    def test_custom_popout_starts_with_a_clock_page(self):
        popout_path = ROOT / "DankIslandPopout.qml"

        self.assertTrue(popout_path.is_file(), "DankIslandPopout.qml must exist")

        source = popout_path.read_text(encoding="utf-8")

        self.assertRegex(source, r"Timer\s*\{")
        self.assertRegex(source, r"interval\s*:\s*1000")
        self.assertIn("Qt.formatTime", source)
        self.assertIn("Qt.formatDate", source)
        self.assertIn("I18n.tr(", source)

    def test_widget_does_not_create_an_independent_layer_surface(self):
        widget_path = ROOT / "DankIsland.qml"

        self.assertTrue(widget_path.is_file(), "DankIsland.qml must exist")

        source = widget_path.read_text(encoding="utf-8")

        self.assertNotIn("PanelWindow", source)
        self.assertNotIn("WlrLayershell", source)
        self.assertNotIn("Quickshell.screens", source)
        self.assertNotRegex(source, r"Variants\s*\{")
        self.assertFalse((ROOT / "DankIslandDaemon.qml").exists())
        self.assertFalse((ROOT / "Surfaces" / "IslandWindow.qml").exists())

    def test_widget_uses_dms_theme_and_translatable_text(self):
        widget_path = ROOT / "DankIsland.qml"
        popout_path = ROOT / "DankIslandPopout.qml"

        self.assertTrue(widget_path.is_file(), "DankIsland.qml must exist")
        self.assertTrue(popout_path.is_file(), "DankIslandPopout.qml must exist")

        source = widget_path.read_text(encoding="utf-8") + popout_path.read_text(encoding="utf-8")

        self.assertIn("Theme.", source)
        self.assertIn("I18n.tr(", source)
        self.assertIsNone(re.search(r"#[0-9a-fA-F]{3,8}", source))


if __name__ == "__main__":
    unittest.main()
