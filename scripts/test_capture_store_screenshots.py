import struct
import tempfile
import unittest
from pathlib import Path

import capture_store_screenshots as css


class CaptureStoreScreenshotsTests(unittest.TestCase):
    SAMPLE_DEVICES = {
        "com.apple.CoreSimulator.SimRuntime.iOS-26-5": [
            {"name": "iPhone 17 Pro", "udid": "IPHONE-17-265", "isAvailable": True},
            {"name": "iPhone 17 Pro Max", "udid": "IPHONE-MAX-265", "isAvailable": True},
            {"name": "iPad Pro 13-inch (M5)", "udid": "IPAD-13-265", "isAvailable": True},
        ],
        "com.apple.CoreSimulator.SimRuntime.iOS-27-2": [
            {"name": "iPhone 18 Pro", "udid": "IPHONE-18-272", "isAvailable": True},
            {"name": "iPhone 18 Pro Max", "udid": "IPHONE-MAX-272", "isAvailable": True},
            {"name": "iPhone Duo", "udid": "IPHONE-DUO-272", "isAvailable": True},
            {"name": "iPad Pro 13-inch (M5)", "udid": "IPAD-13-272", "isAvailable": True},
        ],
    }

    def test_selects_newest_simulator_for_each_class(self):
        self.assertEqual(css.select_simulator_for_class(self.SAMPLE_DEVICES, "iphone")[0], "IPHONE-18-272")
        self.assertEqual(css.select_simulator_for_class(self.SAMPLE_DEVICES, "duo")[0], "IPHONE-DUO-272")
        self.assertEqual(css.select_simulator_for_class(self.SAMPLE_DEVICES, "ipad")[0], "IPAD-13-272")

    def test_excludes_max_models_for_iphone_slot(self):
        only_max = {
            "com.apple.CoreSimulator.SimRuntime.iOS-27-2": [
                {"name": "iPhone 18 Pro Max", "udid": "MAX-ONLY", "isAvailable": True},
            ]
        }
        with self.assertRaises(RuntimeError):
            css.select_simulator_for_class(only_max, "iphone")

    def test_build_launch_arguments_maps_no_to_nb(self):
        args = css.build_launch_arguments("no", "/tmp/sample.pdf", "spread", rtl=True)
        self.assertIn("(nb)", args)
        self.assertIn("nb_NO", args)
        self.assertIn("-screenshotPDF", args)
        self.assertIn("/tmp/sample.pdf", args)
        self.assertIn("spread", args)
        self.assertIn("-screenshotSuppressBadgeToast", args)

    def test_build_launch_arguments_maps_nl_nl_to_nl(self):
        args = css.build_launch_arguments("nl-NL", None, "auto", rtl=False)
        self.assertIn("(nl)", args)
        self.assertIn("nl_NL", args)
        self.assertIn("false", args)

    def test_build_launch_arguments_maps_ar_sa_to_ar(self):
        args = css.build_launch_arguments("ar-SA", None, "auto", rtl=True)
        self.assertIn("(ar)", args)
        self.assertIn("ar_SA", args)

    def test_read_png_dimensions(self):
        with tempfile.TemporaryDirectory() as tmp:
            png = Path(tmp) / "dummy.png"
            ihdr = b"\x89PNG\r\n\x1a\n" + struct.pack(">I", 13) + b"IHDR" + struct.pack(">II", 1398, 2034)
            png.write_bytes(ihdr + b"\x00" * 10)
            self.assertEqual(css.read_png_dimensions(png), (1398, 2034))


if __name__ == "__main__":
    unittest.main()
