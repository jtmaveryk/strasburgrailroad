"""Tests for instrumentation checks. The actual Studio data is verified separately."""
from pathlib import Path
import runpy
import unittest

module = runpy.run_path(str(Path(__file__).parent / "mesh" / "fleet_keys.py"))


def trial(kind="Whistle", bell="Switch", client=False):
    active = {"Whistle":"steam", "Horn":"horn"}[kind]
    extra = {"Switch":"loop", "Bell":"bell", None:None}[bell]
    obs = dict(client=client, id="trial", H=kind, B=bell, driver=True, maxPower=0, maxThrottle=0,
               frames=120, ended=1700, transitions=[], tracks=[])
    keys = ["H", "B", "release", "B"] if client or bell else ["H", "release"]
    obs["events"] = [dict(key=k, at=400*i) for i, k in enumerate(keys)]
    for k in (active, extra):
        if k is not None:
            obs["tracks"].append(dict(tag=k, asset="rbxassetid://1", played=True,
                                       loaded=client, maxTime=1, maxVolume=1))
    for index, action in enumerate(["", "H", "HB", "B", ""]):
        state = dict(steam=0, horn=0, bell=0, loop=0, fx=0, swing=0, at=index*400)
        state[active] = int("H" in action)
        state["fx"] = state["steam"]
        if extra is not None:
            state[extra] = int("B" in action)
            state["swing"] = 7*state["loop"]
        obs["transitions"].append(state)
    return obs


def inspect(data):
    return module["verify_side"](data, data["client"], "trial", data["H"], data.get("B"))


class CabChecks(unittest.TestCase):
    def test_working_mechanisms(self):
        for client in (True, False):
            for h, b in (("Horn", "Bell"), ("Whistle", "Bell"), ("Whistle", "Switch"), ("Whistle", None)):
                with self.subTest(client=client, h=h, b=b):
                    self.assertEqual(inspect(trial(h, b, client))["commands"], 4 if client or b else 2)

    def test_driver_and_playback(self):
        for reason in ("missed release", "power", "unused audio", "unloaded", "missing source",
                       "swapped keys", "driver left", "forgotten switch"):
            with self.subTest(reason=reason):
                sample = trial(client=True)
                if reason == "missed release":
                    sample["transitions"][3]["steam"] = 1
                elif reason == "power":
                    sample["maxPower"] = 1
                elif reason == "unused audio":
                    sample["transitions"][2]["horn"] = 1
                elif reason == "unloaded":
                    sample["tracks"][0]["loaded"] = False
                elif reason == "missing source":
                    sample["tracks"].pop()
                elif reason == "swapped keys":
                    sample["events"][1]["key"] = "H"
                elif reason == "driver left":
                    sample["driver"] = False
                elif reason == "forgotten switch":
                    sample["transitions"][-1]["swing"] = 7
                with self.assertRaises(ValueError):
                    inspect(sample)

    def test_switch_with_spare_loop(self):
        trace = trial(client=True)
        sound = trace["tracks"][-1]
        spare = dict(sound, asset="rbxassetid://2", played=False, maxVolume=0, maxTime=0)
        trace["tracks"].append(spare)
        verify = module["verify_side"]
        args = trace, True, "trial", "Whistle", "Switch", sound["asset"]
        self.assertEqual(verify(*args)["playing"], 2)
        with self.assertRaises(ValueError):
            verify(*args[:-1], spare["asset"])
        spare["played"] = True
        with self.assertRaises(ValueError):
            verify(*args)

    def test_frozen_playhead(self):
        trace = trial(client=True)
        trace["tracks"][0]["maxTime"] = 0
        with self.assertRaises(ValueError):
            inspect(trace)

    def test_muted_bell_command_rejected(self):
        trace = trial(bell=None)
        trace["events"].append({"at":1200, "key":"B"})
        with self.assertRaises(ValueError):
            inspect(trace)


if __name__ == "__main__":
    unittest.main()
