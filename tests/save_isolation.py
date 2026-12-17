#!/usr/bin/env python3
"""Prove that the balance preview cannot touch main's save under one OS profile.

Run from the repository: python3 tests/save_isolation.py [--baseline REF] [--preview REF].
The test extracts committed snapshots, uses the normal game scene and save path,
and refuses to read/write them unless Godot resolves the path inside a temp profile.
"""
import argparse
import io
import os
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path
import subprocess
import tarfile
import tempfile


ROOT = Path(__file__).resolve().parents[1]
BASELINE = "8b1b3241b1b2735a58c8872dc71d4079e067ddfa"
SCRIPT = r'''
extends SceneTree

func _initialize():
	run.call_deferred()

func require(ok: bool, detail: String) -> bool:
	if not ok:
		printerr(detail)
		quit(1)
	return ok

func run():
	var args := OS.get_cmdline_user_args()
	var app = load("res://main.tscn").instantiate()
	var g = app.game
	var path := ProjectSettings.globalize_path(g.save_path).replace("\\","/")
	var allowed := OS.get_environment("IROTAMA_TEST_PROFILE").replace("\\","/").trim_suffix("/") + "/"
	# Check before adding the scene (whose title also queries save existence).
	if not require(allowed.length() > 1 and path.begins_with(allowed),"not an isolated Godot profile: " + path):
		app.free()
		return
	root.add_child(app)
	await process_frame
	var mode: String = args[0]
	var gold := int(args[1])
	if mode == "seed" and not require(not g.has_save(),"unexpected preexisting save: " + path): return
	if mode != "seed" and not require(g.has_save(),"missing save: " + path): return
	app.choose()
	if not require(app.mode == "play", "title did not start or resume: " + app.error): return
	match mode:
		"seed":
			if not require(g.s.gold == 0,"new game read legacy data"): return
			g.s.gold = gold
			app.show_mode("menu",2)
			app.choose()
			if not require(app.mode == "title" and g.has_save(),"menu did not suspend"): return
		"load":
			if not require(g.s.gold == gold,"loaded the other build's data"): return
		"death":
			if not require(g.s.gold == gold and FileAccess.file_exists(g.save_path+".bak"),"invalid death fixture"): return
			g.s.enemies.clear()
			g.s.hp = 1
			g.s.food = 0
			var hit := InputEventKey.new()
			hit.keycode = KEY_J
			hit.pressed = true
			Input.parse_input_event(hit)
			Input.flush_buffered_events()
			if not require(app.mode == "dead" and not g.has_save(),"death did not clear preview .sav/.bak"): return
		_:
			quit(1)
			return
	print("SAVE_PATH=" + path)
	quit()
'''.strip() + "\n"


def unpack(ref, directory):
    archive = subprocess.check_output(["git", "-C", str(ROOT), "archive", ref])
    directory.mkdir()
    with tarfile.open(fileobj=io.BytesIO(archive), mode="r:") as packed:
        packed.extractall(directory, filter="data")
    (directory / "save_isolation_fixture.gd").write_text(SCRIPT, encoding="utf-8")


def check(ok, label):
    if not ok:
        raise RuntimeError(label)


def main():
    args = argparse.ArgumentParser()
    args.add_argument("--godot", default="godot")
    args.add_argument("--baseline", default=BASELINE)
    args.add_argument("--preview", default="HEAD")
    config = args.parse_args()
    with tempfile.TemporaryDirectory(prefix="irotama-save-isolation-") as tmp:
        work = Path(tmp).resolve()
        stable, preview, profile = (work / name for name in ("main", "preview", "profile"))
        unpack(config.baseline, stable)
        unpack(config.preview, preview)
        for d in ("data", "config", "cache", "home", "appdata", "localappdata"):
            (profile / d).mkdir(parents=True, exist_ok=True)
        env = os.environ | {
            "IROTAMA_TEST_PROFILE": profile.as_posix(),
            "XDG_DATA_HOME": str(profile / "data"),
            "XDG_CONFIG_HOME": str(profile / "config"),
            "XDG_CACHE_HOME": str(profile / "cache"),
            "HOME": str(profile / "home"),
            "USERPROFILE": str(profile / "home"),
            "APPDATA": str(profile / "appdata"),
            "LOCALAPPDATA": str(profile / "localappdata"),
        }

        def engine(project, action, gold):
            completed = subprocess.run(
                [config.godot, "--headless", "--path", str(project), "--script",
                 "save_isolation_fixture.gd", "--", action, str(gold)],
                env=env, capture_output=True, encoding="utf-8", timeout=20,
            )
            output = completed.stdout + completed.stderr
            check(completed.returncode == 0 and "SCRIPT ERROR" not in output, output)
            paths = [line[10:] for line in completed.stdout.splitlines() if line.startswith("SAVE_PATH=")]
            check(len(paths) == 1, output)
            path = Path(paths[0]).resolve()
            check(path.is_relative_to(profile), "unexpected test save outside profile")
            return path

        main_save = engine(stable, "seed", 125)
        stable_files = {main_save: main_save.read_bytes()}
        for suffix, contents in ((".bak", stable_files[main_save]), (".tmp", b"baseline pending write fixture")):
            path = Path(str(main_save) + suffix)
            path.write_bytes(contents)
            stable_files[path] = contents
        preview_save = engine(preview, "seed", 517)
        check(main_save.parent.name == "IrotamaGodot", "unexpected stable data dir")
        check(preview_save.parent.name == "IrotamaGodotBalancePreview", "unexpected preview data dir")
        check(main_save.parent != preview_save.parent, "save paths are shared")
        check(all(p.read_bytes() == b for p, b in stable_files.items()), "preview suspend mutated stable files")
        check(engine(preview, "load", 517) == preview_save, "preview resume uses different path")
        preview_backup = Path(str(preview_save) + ".bak")
        preview_backup.write_bytes(preview_save.read_bytes())
        with ThreadPoolExecutor(max_workers=2) as pool:
            live_main = pool.submit(engine, stable, "load", 125)
            death = pool.submit(engine, preview, "death", 517)
            check(live_main.result() == main_save and death.result() == preview_save, "parallel read/death used wrong slot")
        check(not preview_save.exists() and not preview_backup.exists(), "preview death left a save")
        check(all(p.read_bytes() == b for p, b in stable_files.items()), "preview death mutated stable files")
        check(engine(stable, "load", 125) == main_save, "stable title no longer resumes")
        print("SAVE ISOLATION OK: both builds suspend/resume using separate real user:// paths;")
        print("preview death removed only preview .sav/.bak; stable .sav/.bak/.tmp are byte-identical.")


if __name__ == "__main__":
    main()
