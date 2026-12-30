"""Portable paths and lightweight checkout safeguards."""
import unittest

from check_checkout import check_paths, lfs_pointer


class CheckoutTests(unittest.TestCase):
    def test_distinct_folders(self):
        check_paths(["src/Cab.luau", "src/stock/Cab.luau", "audio/90/Bell.wav"])

    def test_conflicting_paths(self):
        for names in (["src/Cab", "src/cab"], ["Audio/bell", "audio/horn"],
                      ["caf\u00e9/model", "cafe\u0301/tender"]):
            with self.subTest(names=names), self.assertRaisesRegex(SystemExit, "Conflicting paths"):
                check_paths(names)

    def test_nonportable_names(self):
        for name in ("tools/CON.txt", "assets/bell.", "a:b", "src/lpt2", "cab /main"):
            with self.subTest(name=name), self.assertRaisesRegex(SystemExit, "Windows path"):
                check_paths([name])

    def test_pointer_metadata(self):
        digest = "ab" * 32
        data = f"version https://git-lfs.github.com/spec/v1\noid sha256:{digest}\nsize 123\n".encode()
        self.assertEqual(lfs_pointer(data, "model"), (digest, 123))
        self.assertIsNone(lfs_pointer(b"binary data", "model"))
        for invalid in (data[:60], data.replace(b"123", b"-1"), data + b"extra"):
            with self.subTest(invalid=invalid), self.assertRaisesRegex(SystemExit, "Malformed"):
                lfs_pointer(invalid, "model")
