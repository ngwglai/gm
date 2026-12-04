"""Run the GM regression suites from any directory. Requires Godot 4.7.2."""
import argparse
from pathlib import Path
import subprocess
import sys
import tempfile

ROOT = Path(__file__).resolve().parents[1]
SUITES = [
    ("Import", ["--editor", "--import"]),
    ("Startup", ["--quit-after", "8"]),
    ("P0", ["res://tests/test_core.tscn"]),
    ("Phase 2", ["-s", "tests/phase2.gd"]),
    ("World map", ["res://tests/world_map.tscn"]),
    ("Daily systems and client journey", ["res://tests/daily.tscn"]),
    ("Opening journey", ["--fixed-fps", "120", "res://tests/opening.tscn"]),
    ("Skip D3", ["--fixed-fps", "120", "res://tests/opening.tscn", "--", "--skip-rest"]),
    ("E2 journey", ["--fixed-fps", "120", "res://tests/volume1.tscn"]),
    ("E2 fresh process", ["--fixed-fps", "120", "res://tests/volume1.tscn", "--", "--restore-only"]),
    ("E2 discoveries", ["--fixed-fps", "120", "res://tests/volume1.tscn", "--", "--kite-first"]),
    ("E3 departure and checkpoint reloads", ["--fixed-fps", "120", "res://tests/departure.tscn"]),
    ("E4 visit and checkpoint reloads", ["--fixed-fps", "120", "res://tests/visit.tscn"]),
    ("E5 aftermath", ["--fixed-fps", "120", "res://tests/aftermath.tscn"]),
    ("Illustrated client", ["--fixed-fps", "120", "res://tests/visual_client.tscn"]),
    ("Client input", ["res://tests/client_flow.tscn"]),
]


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--godot", default="godot")
    args = parser.parse_args()
    with tempfile.TemporaryDirectory(prefix="gm-e2-") as fixtures:
        return run_suites(args.godot, fixtures)


def run_suites(godot, fixtures):
    for name, command in SUITES:
        if name in ("Opening journey", "E2 journey", "E2 fresh process", "E3 departure and checkpoint reloads", "E4 visit and checkpoint reloads", "E5 aftermath"):
            command = list(command)
            if "--" not in command:
                command.append("--")
            command.append("--fixtures=" + fixtures)
        print(name, flush=True)
        result = subprocess.run(
            [godot, "--headless", "--path", str(ROOT), *command],
            cwd=ROOT, stdout=subprocess.PIPE, stderr=subprocess.STDOUT,
            encoding="utf-8", errors="replace", timeout=120,
        )
        print(result.stdout)
        if result.returncode or any(marker in result.stdout for marker in
                                    ("SCRIPT ERROR:", "ERROR:", "FAIL:")):
            return 1
    return 0


if __name__ == "__main__":
    sys.exit(main())
