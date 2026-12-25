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

    def test_ignores_prefixed_placeholder_values(self):
        # Cas reels de .env.example : prefixe de fournisseur + mot-cle placeholder.
        self.assertEqual(
            scan_text("OPENROUTER_API_KEY=sk-or-your_openrouter_key"),
            [],
        )
        self.assertEqual(
            scan_text("# GROQ_API_KEY=gsk_your_groq_key"),
            [],
        )

    def test_detects_realistic_assignment_value(self):
        # Valeur aleatoire reconstituee pour ne pas etre auto-detectee dans ce fichier.
        value = "sk-or-v1-" + ("A1B2C3D4" * 3)
        self.assertEqual(
            scan_text(f"OPENROUTER_API_KEY={value}"),
            [(1, "secret assignment")],
        )

    def test_reports_private_key_marker(self):
        marker = "-----BEGIN " + "PRIVATE KEY-----"
        self.assertEqual(
            scan_text(marker),
            [(1, "private key")],
        )


if __name__ == "__main__":
    unittest.main()
