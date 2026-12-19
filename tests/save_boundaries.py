"""Exercise the production save path across independent Godot processes, with only synthetic data."""
import os
import subprocess
import tempfile
from pathlib import Path

repo = Path(__file__).resolve().parents[1]
with tempfile.TemporaryDirectory(prefix="irotama-expedition-isolation-") as temp:
    root = Path(temp).resolve()
    files = {}
    for dirname in ("IrotamaGodotExpeditionPreview", "IrotamaGodotBalancePreview"):
        directory = root / dirname
        directory.mkdir()
        for suffix in ("", ".bak", ".tmp"):
            path = directory / ("adventure.sav" + suffix)
            files[path] = ("private fixture: " + dirname + suffix).encode()
            path.write_bytes(files[path])
    env = dict(os.environ, XDG_DATA_HOME=str(root), APPDATA=str(root), IROTAMA_SAVE_TEST_ROOT=str(root))
    for mode in ("create", "resume_death"):
        result = subprocess.run([os.environ.get("GODOT", "godot"), "--headless", "--path", str(repo),
                                 "--script", "tests/preview_saves.gd", "--", mode],
                                env=env, capture_output=True, text=True, encoding="utf-8", errors="replace", timeout=60)
        if result.returncode or "SCRIPT ERROR" in result.stderr:
            raise RuntimeError(f"{mode}: {result.returncode}\n{result.stdout}\n{result.stderr}")
        for path, expected in files.items():
            assert path.read_bytes() == expected, f"other save changed: {path}"
        save = root / "IrotamaGodot" / "adventure.sav"
        if mode == "create":
            assert save.is_file()
            for suffix in (".tmp", ".bak"):
                Path(str(save) + suffix).write_bytes(b"synthetic partial write")
        else:
            assert not any(Path(str(save) + suffix).exists() for suffix in ("", ".bak", ".tmp"))
    print("SAVE ISOLATION: field / cave / suspend / independent restart / death; 6 other save files untouched")
