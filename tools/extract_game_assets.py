#!/usr/bin/env python3
"""Extract the original Monolith assets used by the Flutter port.

Every file is copied byte-for-byte from `original-godot/`. Animation frame
order is read from the Godot `SpriteFrames` resources; filenames are never
sorted. The script never edits `original-godot/`.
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
SWORD_SCENE = SOURCE / "assets" / "sword" / "sword.tscn"
SLASH_SCENE = SOURCE / "assets" / "sword" / "slashes" / "slash_node.tscn"
MUMFORD_SCENE = SOURCE / "assets" / "enemies" / "enemy_2" / "mumford.tscn"
BEAM_START_SCENE = (
    SOURCE
    / "assets"
    / "enemies"
    / "enemy_2"
    / "mumford_bullet"
    / "beam_start"
    / "mumford_beam_start.tscn"
)
SPEAR_SCENE = (
    SOURCE
    / "assets"
    / "enemies"
    / "enemy_2"
    / "vertical_spear"
    / "spear_vertical.tscn"
)
SHRINE_SCENE = SOURCE / "assets" / "environment" / "skill_shrine" / "skill_shrine_node.tscn"
GROUND_SWORD_SCENE = SOURCE / "assets" / "sword" / "ground_sword.tscn"
ROOM_SCENE = SOURCE / "assets" / "environment" / "tile_sections" / "intro_section.tscn"
LEVEL_SCENE = SOURCE / "levels" / "test_level.tscn"

PLAYER_ANIMATIONS = ("idle", "walk", "dash", "awaken", "fallen")
SWORD_ANIMATIONS = ("cleanse", "idle")
CLEANSE_EFFECT_ANIMATIONS = ("default",)
SLASH_ANIMATIONS = ("attack_0", "attack_1", "attack_2")
MUMFORD_ANIMATIONS = ("idle", "walk", "attack", "stun")
BEAM_START_ANIMATIONS = ("default",)
SPEAR_LANDING_ANIMATIONS = ("default",)
SPEAR_LANDED_ANIMATIONS = ("1", "2", "3", "4")

# The intro room has no Mumford instance in the original scene. Phase 2 places
# one stationary target on an original intro floor tile so the real Mumford
# hurtbox can be exercised without inventing enemy AI. The target tile is
# validated below.
TARGET_TILES = [(-337.0, 198.0), (-401.0, 198.0)]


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


def sprite_frame_sections(scene: str) -> list[str]:
    parts = re.split(r'\n\[sub_resource type="SpriteFrames" id=\d+\]\n', scene)
    return parts[1:]


def parse_animations(
    scene: str,
    destination: Path,
    frame_width: int,
    frame_height: int,
    textures: dict[str, str] | None = None,
) -> dict:
    textures = textures or texture_paths(scene)
    animations = {}
    for block in animation_blocks(scene):
        name = re.search(r'"name": "([^"]+)"', block)
        speed = re.search(r'"speed": ([\d.]+)', block)
        loop = re.search(r'"loop": (true|false)', block)
        if not (name and speed and loop):
            continue
        frames = []
        for frame_id in re.findall(r"ExtResource\( (\d+) \)", block):
            source = textures[frame_id]
            target = destination / name.group(1) / Path(source).name
            target.parent.mkdir(parents=True, exist_ok=True)
            shutil.copyfile(SOURCE / source, target)
            frames.append(target.relative_to(ROOT / "app").as_posix())
        animations[name.group(1)] = {
            "fps": float(speed.group(1)),
            "loop": loop.group(1) == "true",
            "frames": frames,
        }
    return {
        "frameWidth": frame_width,
        "frameHeight": frame_height,
        "animations": animations,
    }


def require_animations(manifest: dict, names: tuple[str, ...], label: str) -> None:
    missing = [name for name in names if name not in manifest["animations"]]
    if missing:
        raise SystemExit(f"missing {label} animations: {missing}")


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


def capsule_radius(scene: str, resource_id: str) -> float:
    match = re.search(
        rf'\[sub_resource type="CapsuleShape2D" id={resource_id}\]\nradius = ([\d.]+)',
        scene,
    )
    if not match:
        raise SystemExit(f"missing CapsuleShape2D id={resource_id}")
    return float(match.group(1))


def copy_asset(source: str, destination: str) -> None:
    target = DEST / destination
    target.parent.mkdir(parents=True, exist_ok=True)
    shutil.copyfile(SOURCE / source, target)


def parse_room(tiles: dict[str, tuple[float, float]]) -> dict:
    level = LEVEL_SCENE.read_text()
    ysort = parse_node_positions(level, "ysort")
    player = ysort["main_player"]
    pickup_positions = [
        ysort[name] for name in ("ground_dash", "ground_dash2") if name in ysort
    ]
    shrines = [
        ysort[name]
        for name in ("skill_shrine_node", "skill_shrine_node2", "skill_shrine_node3")
    ]
    sword = ysort["ground_sword"]

    missing_targets = [tile for tile in TARGET_TILES if tile not in tiles.values()]
    if missing_targets:
        raise SystemExit(f"target tiles {missing_targets} are not in the intro room")

    mumford_scene = MUMFORD_SCENE.read_text()
    hurt_area = parse_node_positions(mumford_scene, ".")["hurt_area"]
    hurt_collision = parse_node_positions(mumford_scene, "hurt_area")["hurt_collision"]
    body_collision = parse_node_positions(mumford_scene, ".")["CollisionShape2D"]
    max_health = re.search(r"max_health = (\d+)", mumford_scene)

    shrine_scene = SHRINE_SCENE.read_text()
    shrine_area = parse_node_positions(shrine_scene, ".")["player_area"]
    shrine_collision = parse_node_positions(shrine_scene, "player_area")["player_collision"]

    ground_sword_scene = GROUND_SWORD_SCENE.read_text()
    ground_sword_radius = capsule_radius(ground_sword_scene, "1")
    player_body_radius = capsule_radius(PLAYER_SCENE.read_text(), "2")

    return {
        "name": "intro_section",
        "background": "assets/game/background_gradient.png",
        "spawn": {"x": player[0], "y": player[1]},
        "cameraZoom": 0.4,
        "tiles": [{"x": x, "y": y} for x, y in tiles.values()],
        "dashPickups": [{"x": x, "y": y} for x, y in pickup_positions],
        "sword": {
            "x": sword[0],
            "y": sword[1],
            "pickupRadius": ground_sword_radius + player_body_radius,
        },
        "shrines": [{"x": x, "y": y} for x, y in shrines],
        "shrineInteraction": {
            "offsetX": shrine_area[0] + shrine_collision[0],
            "offsetY": shrine_area[1] + shrine_collision[1],
            "radius": capsule_radius(shrine_scene, "1") + player_body_radius,
        },
        "enemies": [
            {
                "type": "mumford",
                "x": x,
                "y": y,
                "maxHealth": int(max_health.group(1)) if max_health else 5,
                "bodyOffsetX": body_collision[0],
                "bodyOffsetY": body_collision[1],
                "bodyRadius": capsule_radius(mumford_scene, "3"),
                "hurtOffsetX": hurt_area[0] + hurt_collision[0],
                "hurtOffsetY": hurt_area[1] + hurt_collision[1],
                "hurtRadius": capsule_radius(mumford_scene, "1"),
            }
            for x, y in TARGET_TILES
        ],
    }


def main() -> None:
    DEST.mkdir(parents=True, exist_ok=True)

    player = parse_animations(PLAYER_SCENE.read_text(), DEST / "player", 32, 32)
    require_animations(player, PLAYER_ANIMATIONS, "player")
    (DEST / "player_manifest.json").write_text(json.dumps(player, indent=2) + "\n")

    sword_scene = SWORD_SCENE.read_text()
    sword_sections = sprite_frame_sections(sword_scene)
    if len(sword_sections) < 2:
        raise SystemExit("sword scene does not contain two SpriteFrames resources")
    sword_textures = texture_paths(sword_scene)
    sword = parse_animations(
        sword_sections[0], DEST / "sword", 32, 32, sword_textures
    )
    require_animations(sword, SWORD_ANIMATIONS, "sword")
    cleanse_effect = parse_animations(
        sword_sections[1], DEST / "sword" / "cleanse_effect", 32, 32, sword_textures
    )
    require_animations(cleanse_effect, CLEANSE_EFFECT_ANIMATIONS, "cleanse effect")

    slash = parse_animations(SLASH_SCENE.read_text(), DEST / "slashes", 128, 64)
    require_animations(slash, SLASH_ANIMATIONS, "slash")

    mumford = parse_animations(
        MUMFORD_SCENE.read_text(), DEST / "enemies" / "mumford", 64, 64
    )
    require_animations(mumford, MUMFORD_ANIMATIONS, "Mumford")

    beam_start = parse_animations(
        BEAM_START_SCENE.read_text(), DEST / "enemies" / "beam_start", 128, 128
    )
    require_animations(beam_start, BEAM_START_ANIMATIONS, "beam start")

    spear_scene = SPEAR_SCENE.read_text()
    spear_sections = sprite_frame_sections(spear_scene)
    if len(spear_sections) < 2:
        raise SystemExit("spear scene does not contain two SpriteFrames resources")
    spear_textures = texture_paths(spear_scene)
    spear_landed = parse_animations(
        spear_sections[0], DEST / "enemies" / "spear" / "landed", 64, 64, spear_textures
    )
    require_animations(spear_landed, SPEAR_LANDED_ANIMATIONS, "landed spear")
    spear_landing = parse_animations(
        spear_sections[1],
        DEST / "enemies" / "spear" / "landing",
        64,
        64,
        spear_textures,
    )
    require_animations(spear_landing, SPEAR_LANDING_ANIMATIONS, "spear landing")

    copy_asset(
        "assets/enemies/enemy_2/mumford_bullet/spear_vertical_falling.png",
        "enemies/spear/travel/spear_vertical_falling.png",
    )
    copy_asset(
        "assets/enemies/enemy_2/mumford_bullet/spear_veritcal_shadow.png",
        "enemies/spear/shadow/spear_vertical_shadow.png",
    )

    (DEST / "combat_manifest.json").write_text(
        json.dumps(
            {
                "sword": sword,
                "cleanseEffect": cleanse_effect,
                "slash": slash,
                "mumford": mumford,
                "beamStart": beam_start,
                "spear": {
                    "travel": "assets/game/enemies/spear/travel/spear_vertical_falling.png",
                    "shadow": "assets/game/enemies/spear/shadow/spear_vertical_shadow.png",
                    "landing": spear_landing,
                    "landed": spear_landed,
                },
            },
            indent=2,
        )
        + "\n"
    )

    for source, destination in (
        ("assets/environment/floor_tiles/test_tile.png", "tiles/test_tile.png"),
        ("assets/environment/floor_tiles/test_tile_top.png", "tiles/test_tile_top.png"),
        ("assets/environment/floor_tiles/test_pillar.png", "tiles/test_pillar.png"),
        ("assets/environment/background_gradient.png", "background_gradient.png"),
        ("assets/hud/dash/dash_on_ground.png", "dash_on_ground.png"),
        ("assets/hud/dash/dash_on_ground_shadow.png", "dash_on_ground_shadow.png"),
        ("assets/environment/skill_shrine/skill_shrine.png", "environment/shrine.png"),
        (
            "assets/environment/skill_shrine/skill_shrine_progress.png",
            "environment/shrine_progress.png",
        ),
        ("assets/hud/currency/currency_icon.png", "hud/currency_icon.png"),
        ("assets/hud/health/full_health.png", "hud/health_full.png"),
        ("assets/hud/health/empty_health.png", "hud/health_empty.png"),
        ("assets/hud/dash/dash_icon.png", "hud/dash_icon.png"),
        ("assets/hud/dash/dash_background.png", "hud/dash_background.png"),
        ("assets/hud/dash/dash_progress.png", "hud/dash_progress.png"),
    ):
        copy_asset(source, destination)

    for source, destination in (
        ("sounds/unsheath.mp3", "audio/unsheath.mp3"),
        ("sounds/woosh.mp3", "audio/woosh.mp3"),
        ("sounds/sword_hit_3.mp3", "audio/sword_hit_3.mp3"),
        ("sounds/monolith done.mp3", "audio/monolith_done.mp3"),
    ):
        copy_asset(source, destination)

    intro = ROOM_SCENE.read_text()
    tiles = parse_node_positions(intro, "tile_container")
    tiles.update(
        parse_node_positions(
            LEVEL_SCENE.read_text(), "level_blocks/intro_area/tile_container"
        )
    )
    room = parse_room(tiles)
    (DEST / "intro_room.json").write_text(json.dumps(room, indent=2) + "\n")

    print(
        f"wrote {len(room['tiles'])} tiles, {len(room['dashPickups'])} dash pickups, "
        f"{len(room['shrines'])} shrines, {len(room['enemies'])} Mumford target(s), "
        f"{sum(len(a['frames']) for a in player['animations'].values())} player frames, "
        f"{sum(len(a['frames']) for a in sword['animations'].values())} sword frames, "
        f"{sum(len(a['frames']) for a in slash['animations'].values())} slash frames, "
        f"{sum(len(a['frames']) for a in beam_start['animations'].values())} beam frames, "
        f"{sum(len(a['frames']) for a in spear_landing['animations'].values())} "
        f"landing-effect frames, {len(spear_landed['animations'])} landed spear variants"
    )


if __name__ == "__main__":
    main()
