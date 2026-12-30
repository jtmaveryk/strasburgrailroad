"""Exercise the paired Studio fleet report in memory with python -B tools/test_roadworthy.py."""

import csv
import io
import json
from pathlib import Path
import runpy
import unittest
from unittest.mock import patch

app = runpy.run_path(str(Path(__file__).with_name("mesh") / "roadworthy.py"))
validate, markdown = app["validate"], app["markdown"]
names = app["roster"]()


def trial(**values):
    row = {key: 0 for key in app["COUNTS"]}
    row.update({"pass": True, "cleaned": True, "parts": 100, "mass": 50, "speed": 0, "couplers": 2,
                "spawnMs": 100, "frames": 100, "peakMs": 40, "p95Ms": 17, "over32": 1})
    row.update(values)
    return row


def issue(row, key, message):
    row["pass"] = False
    row.setdefault("issues", {})[key] = {"n": 1, "first": message}


def recount(batches):
    for b in batches:
        b["passed"] = sum(row["pass"] for row in b["rows"])
        b["failed"] = len(b["rows"]) - b["passed"]
        b["compared"] = len(b["rows"])
        b["cleaned"] = b["rows"][-1]["original"]["cleaned"]


def fixture():
    """Synthetic readings only. Never submit these fixtures to a release report."""
    batches, by_id = [], {}
    for index, key in enumerate(sorted(names)):
        if index % 12 == 0:
            batches.append({"rows": [], "unlisted": [], "seconds": 70, "settle": 2.25})
        row = trial(id=key, original=trial(), parts=80, mass=49, meshes=2, faces=400, proxies=1,
                    spawnMs=90, peakMs=55, p95Ms=16,
                    delta=dict(parts=-20, massPct=-2, spawnMs=-10, peakMs=15, p95Ms=-1))
        if key in app["DIESELS"]:
            row["original"]["untouchable"] = 2
            issue(row, "original_untouchable", "2->nil")
        by_id[key] = row
        batches[-1]["rows"].append(row)
    recount(batches)
    return batches, by_id


class Roadworthy(unittest.TestCase):
    def test_expected_changes_and_csv(self):
        batches, _ = fixture()
        rows = validate(batches[::-1], names)
        output = list(csv.DictReader(io.StringIO(app["as_csv"](rows))))
        self.assertEqual(len(output), 83)
        changed = [r for r in output if r["expected_coupler_repair"] == "True"]
        self.assertEqual({r["id"] for r in changed}, app["DIESELS"])
        self.assertEqual(changed[0]["raw_pair_pass"], "False")
        self.assertEqual(changed[0]["needs_review"], "False")
        self.assertEqual(float(changed[0]["mass_delta_pct"]), -2)
        self.assertEqual(float(changed[0]["peakMs_delta"]), 15)
        report = markdown(rows, batches)
        self.assertIn("81 passing and 2 failing pairs", report)
        self.assertIn("0 pairs need review", report)
        self.assertIn("-10.00 ms", report)
        self.assertIn("+15.00 ms", report)

    def test_no_other_issue_is_waived(self):
        batches, idx = fixture()
        issue(idx["stock-053"], "wrongWeld", "door | bracket\nweld")
        idx["stock-065"]["untouchable"] = 1
        issue(idx["stock-065"], "original_untouchable", "2->1")
        idx["stock-001"]["original"]["untouchable"] = 2
        issue(idx["stock-001"], "original_untouchable", "2->nil")
        idx["stock-002"]["anchored"] = 3
        issue(idx["stock-002"], "original_anchored", "nil->3")
        last = batches[-1]["rows"][-1]
        last["original"]["cleaned"] = False
        issue(last["original"], "cleanup", "registration remains")
        issue(last, "original", "Original run also needs inspection")
        recount(batches)
        rows = validate(batches, names)
        self.assertEqual(sum(r["repair"] for r in rows), 1)
        self.assertEqual(sum(bool(r["review"]) for r in rows), 5)
        text = markdown(rows, batches)
        for fragment in ("165 of 166", "wrongWeld", "door &#124; bracket weld", "original_anchored",
                         "registration remains", "original_untouchable"):
            self.assertIn(fragment, text)

    def test_explicit_failed_attempt_without_measured_baseline(self):
        batches, idx = fixture()
        row = idx["stock-001"]
        row["original"] = {"cleaned": True}
        issue(row["original"], "berth", "Track occupied")
        issue(row, "original", "Original run also needs inspection")
        del row["delta"]
        recount(batches)
        rows = validate(batches, names)
        text = markdown(rows, batches)
        self.assertIn("82 pairs returned full timing windows", text)
        self.assertIn("Track occupied", text)
        first = next(csv.DictReader(io.StringIO(app["as_csv"](rows))))
        self.assertEqual(first["mass_original"], "")
        self.assertEqual(first["anchored_original"], "")
        self.assertEqual(first["mass_delta_pct"], "")

    def test_reject_incomplete_and_inconsistent_runs(self):
        for edit in (lambda b, r: b.pop(),
                     lambda b, r: b[0].update(failed=8),
                     lambda b, r: r.update(id="stock-005"),
                     lambda b, r: r.update(id="stock-002"),
                     lambda b, r: r.pop("original"),
                     lambda b, r: r.pop("p95Ms"),
                     lambda b, r: r["original"].pop("parts"),
                     lambda b, r: r.update(frames=True),
                     lambda b, r: r.update(speed=float("inf")),
                     lambda b, r: r.update(over32=101),
                     lambda b, r: r.update(p95Ms=80),
                     lambda b, r: r["delta"].update(massPct=2),
                     lambda b, r: r["delta"].update(peakMs=-15),
                     lambda b, r: r.update(controllers=5),
                     lambda b, r: r.update(cleaned=False),
                     lambda b, r: r.update(originalSkipped="time")):
            with self.subTest(edit=edit):
                batches, idx = fixture()
                edit(batches, idx["stock-001"])
                with self.assertRaises(ValueError):
                    validate(batches, names)

    def test_support_comparisons_are_specific(self):
        batches, idx = fixture()
        for key, (count, target, observed, _) in app["SUPPORTS"].items():
            current = idx[key]
            old = current["original"]
            roots, missing, anchors = max(observed)
            old.update(roots=roots, removed=missing, anchored=anchors)
            current.update(supports=count, maxSupportDrift=.00009, roots=target)
            if roots != target:
                diff = f"{roots}->{target}"
                if key != "stock-091":
                    issue(current, "roots", diff)
                issue(current, "original_roots", diff)
            if anchors:
                issue(current, "anchored", "3->0")
                issue(current, "original_anchored", "3->nil")
            if key == "stock-091":
                issue(old, "roots", "27->28")
                issue(old, "startupRemovals", "5->2")
                issue(current, "original", "Original run also needs inspection")
        recount(batches)
        rows = validate(batches, names)
        self.assertEqual(sum(bool(v["review"]) for v in rows), 0)
        self.assertIn("Verified 24 support welds", markdown(rows, batches))
        issue(idx["stock-039"], "runtime", "Unexpected error while spawning")
        recount(batches)
        self.assertEqual(sum(bool(v["review"]) for v in validate(batches, names)), 1)
        idx["stock-041"]["maxSupportDrift"] = .06
        with self.assertRaises(ValueError):
            validate(batches, names)
        idx["stock-041"]["maxSupportDrift"] = .001
        idx["stock-091"]["removed"] = 2
        with self.assertRaises(ValueError):
            validate(batches, names)

    def test_cli_check_no_writes(self):
        batches, _ = fixture()
        read = Path.read_text

        def fake_capture(path, *args, **kwargs):
            return json.dumps(batches) if path == app["CAPTURE"] else read(path, *args, **kwargs)

        with patch("sys.argv", ["roadworthy.py", "--check"]), patch.object(Path, "read_text", fake_capture), \
                patch.object(Path, "write_bytes") as write, patch.object(Path, "mkdir") as mkdir, patch("builtins.print"):
            app["main"]()
            write.assert_not_called()
            mkdir.assert_not_called()

    def test_range_containing_only_unlisted_ids(self):
        batches, _ = fixture()
        batches.append({"rows": [], "unlisted": [5, 6, 7], "passed": 0, "failed": 0, "compared": 0,
                        "cleaned": True, "settle": 2.25, "seconds": 0.02})
        self.assertEqual(len(validate(batches, names)), 83)
        batches[-1]["unlisted"].append(1)
        with self.assertRaises(ValueError):
            validate(batches, names)


if __name__ == "__main__":
    unittest.main()
