"""Run the project testbenches with Icarus Verilog (no Python dependencies)."""
import argparse
import shutil
import subprocess
import tempfile
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
TESTS = ("tb_engine", "tb_system", "tb_display")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--test", choices=TESTS, help="Run one testbench")
    parser.add_argument("--frames", type=Path, help="Write four simulated VGA frames as PPM")
    args = parser.parse_args()
    if not all(shutil.which(exe) for exe in ("iverilog", "vvp")):
        parser.exit(1, "Install Icarus Verilog and put iverilog and vvp on PATH.\n")
    sources = sorted((ROOT / "rtl").glob("*.v"))
    with tempfile.TemporaryDirectory() as tmp:
        for name in (args.test,) if args.test else TESTS:
            executable = Path(tmp) / name
            cmd = ["iverilog", "-g2012", "-DPORTABLE_SIM", "-s", name, "-o", executable]
            subprocess.run([*cmd, *sources, ROOT / "tb" / f"{name}.sv"], check=True)
            capture = name == "tb_display" and args.frames is not None
            output = args.frames.resolve() if capture else Path(tmp)
            output.mkdir(parents=True, exist_ok=True)
            sim_args = ["+frames"] if capture else []
            subprocess.run(["vvp", executable, *sim_args], cwd=output, check=True)


if __name__ == "__main__":
    main()
