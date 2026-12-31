"""How a test of game/tests/soak is started: in the project with the editor's
engine, or riding along with a finished download (Turncoat.x86_64 unpacked)."""
from pathlib import Path

GAME = Path(__file__).resolve().parents[2] / "game"


def start(godot, node, *args, engine=()):
    godot = Path(godot).expanduser().resolve()
    own = ["--", f"--node={node}", *map(str, args)]
    if not (godot.parent / "Turncoat.pck").exists():
        return [str(godot), *engine, "--path", str(GAME), "-s", "res://tests/soak/soak.gd", *own]
    # it writes at once, as the editor's engine does: some tests kill it and read what it said
    ride = f'[application]\nrun/flush_stdout_on_print=true\n[autoload]\nRide="*{(GAME / "tests/soak/ride.gd").as_posix()}"\n'
    hook = godot.parent / "override.cfg"
    if not hook.exists() or hook.read_text() != ride:
        hook.write_text(ride)
    return [str(godot), *engine, *own]
