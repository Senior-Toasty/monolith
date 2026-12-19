#!/usr/bin/env python3
"""Extract the Phase 1B player and intro-room assets from the original Godot project.

The script copies bytes unchanged and records the frame order from the Godot
SpriteFrames resource. It never edits `original-godot/`.
"""

from __future__ import annotations

import json
import re
import shutil
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
SOURCE = ROOT / "original-godot"
DEST = ROOT / "app" / "assets" / "game"
PLAYER_SCENE = SOURCE / "assets" / "main_player" / "main_player.tscn"
ROOM_SCENE = SOURCE / "assets" / "environment" / "tile_sections" / "intro_section.tscn"
LEVEL_SCENE = SOURCE / "levels" / "test_level.tscn"

ANIMATIONS = ("idle", "walk", "dash", "awaken", "fallen")


def texture_paths(scene: str) -> dict[str, str]:
    return {
        resource_id: path
        for path, resource_id in re.findall(
            r'\[ext_resource path="res://([^"]+)" type="Texture" id=(\d+)\]', scene
        )
    }


def animation_blocks(scene: str) -> list[str]:
    start = scene.index("animations = [") + len("animations = [")
    blocks: list[str] = []
    depth = 0
    current: list[str] = []
    for char in scene[start:]:
        if char == "{":
            depth += 1
        if depth > 0:
            current.append(char)
        if char == "}":
            depth -= 1
            if depth == 0:
                blocks.append("".join(current))
                current = []
        if depth == 0 and char == "]":
            break
    return blocks


def parse_player_manifest() -> dict:
    scene = PLAYER_SCENE.read_text()
    textures = texture_paths(scene)
    animations = {}
    for block in animation_blocks(scene):
        name = re.search(r'"name": "([^"]+)"', block)
        speed = re.search(r'"speed": ([\d.]+)', block)
        loop = re.search(r'"loop": (true|false)', block)
        if not (name and speed and loop):
            continue
        frame_ids = re.findall(r"ExtResource\( (\d+) \)", block)
        frames = []
        for frame_id in frame_ids:
            source = textures[frame_id]
            destination = DEST / "player" / name.group(1) / Path(source).name
            destination.parent.mkdir(parents=True, exist_ok=True)
            shutil.copyfile(SOURCE / source, destination)
            frames.append(destination.relative_to(ROOT / "app").as_posix())
        animations[name.group(1)] = {
            "fps": float(speed.group(1)),
            "loop": loop.group(1) == "true",
            "frames": frames,
        }
    missing = [name for name in ANIMATIONS if name not in animations]
    if missing:
        raise SystemExit(f"missing player animations: {missing}")
    return {"frameWidth": 32, "frameHeight": 32, "animations": animations}


def parse_node_positions(scene: str, parent: str) -> dict[str, tuple[float, float]]:
    result: dict[str, tuple[float, float]] = {}
    for block in re.split(r"\n(?=\[node )", scene):
        if f'parent="{parent}"' not in block:
            continue
        name = re.search(r'\[node name="([^"]+)"', block)
        position = re.search(r"position = Vector2\( ([-\d.]+), ([-\d.]+) \)", block)
        if name and position:
            result[name.group(1)] = (float(position.group(1)), float(position.group(2)))
    return result


def parse_room() -> dict:
    intro = ROOM_SCENE.read_text()
    level = LEVEL_SCENE.read_text()
    tiles = parse_node_positions(intro, "tile_container")
    tiles.update(parse_node_positions(level, "level_blocks/intro_area/tile_container"))

    player = parse_node_positions(level, "ysort")["main_player"]
    pickups = parse_node_positions(level, "ysort")
    pickup_positions = [
        pickups[name] for name in ("ground_dash", "ground_dash2") if name in pickups
    ]

    for source, destination in (
        ("assets/environment/floor_tiles/test_tile.png", "tiles/test_tile.png"),
        ("assets/environment/floor_tiles/test_tile_top.png", "tiles/test_tile_top.png"),
        ("assets/environment/floor_tiles/test_pillar.png", "tiles/test_pillar.png"),
        ("assets/environment/background_gradient.png", "background_gradient.png"),
        ("assets/hud/dash/dash_on_ground.png", "dash_on_ground.png"),
        ("assets/hud/dash/dash_on_ground_shadow.png", "dash_on_ground_shadow.png"),
    ):
        target = DEST / destination
        target.parent.mkdir(parents=True, exist_ok=True)
        shutil.copyfile(SOURCE / source, target)

    return {
        "name": "intro_section",
        "background": "assets/game/background_gradient.png",
        "spawn": {"x": player[0], "y": player[1]},
        "cameraZoom": 0.4,
        "tiles": [{"x": x, "y": y} for x, y in tiles.values()],
        "dashPickups": [{"x": x, "y": y} for x, y in pickup_positions],
    }


def main() -> None:
    DEST.mkdir(parents=True, exist_ok=True)
    manifest = parse_player_manifest()
    (DEST / "player_manifest.json").write_text(json.dumps(manifest, indent=2) + "\n")
    room = parse_room()
    (DEST / "intro_room.json").write_text(json.dumps(room, indent=2) + "\n")
    print(
        f"wrote {len(room['tiles'])} tiles, {len(room['dashPickups'])} dash pickups, "
        f"{sum(len(a['frames']) for a in manifest['animations'].values())} player frames"
    )


if __name__ == "__main__":
    main()
