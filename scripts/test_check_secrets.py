import unittest

from scripts.check_secrets import scan_text


class SecretScanTests(unittest.TestCase):
    def test_detects_provider_key_without_returning_the_value(self):
        value = "gsk_" + ("A" * 24)

        self.assertEqual(
            scan_text(f"API_KEY={value}"),
            [(1, "provider API key")],
        )

    def test_ignores_example_placeholders(self):
        self.assertEqual(
            scan_text("OPENROUTER_API_KEY=your_example_key"),
            [],
        )

    def test_reports_private_key_marker(self):
        marker = "-----BEGIN " + "PRIVATE KEY-----"
        self.assertEqual(
            scan_text(marker),
            [(1, "private key")],
        )


if __name__ == "__main__":
    unittest.main()
