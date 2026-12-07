## FBX Batch Importer

# Godot 4.4–4.7 FBX Batch Importer & Texturer Tool

## Description

This tool script for Godot Engine 4.4.1–4.7.2 automates the process of importing multiple FBX files from a specified directory, extracting the meshes, applying a shared material, generating a collision shape, and saving each textured mesh as a new `.tscn` scene file. The material can either be loaded from an existing Godot Material resource (`StandardMaterial3D`, `ORMMaterial3D`, or `ShaderMaterial`) or automatically created from a set of provided textures (Albedo, Normal, Metal, Emission, Roughness).

Originally, this only created a `MeshInstance3D` and saved a scene with only the single object. It also supports automatically generating collision shapes via Godot's `MeshInstance3D` collision helpers. The legacy behavior can be toggled via the **Only Output Mesh TSCN** checkbox.

## Benefits

This gets around some limitations on bulk importing static FBX files from asset providers such as Synty. Each generated `.tscn` contains clean mesh/collision nodes referencing your external material resource without `AnimationPlayer` clutter or blank default surface materials.

## Requirements

* Godot Engine **4.4.1 through 4.7.2** (uses Godot 4.4+ `ResourceUID` support; backward compatible with 4.4.1).
* A Godot project setup.

## Instructions

1. Add the `fbx_batch_importer` folder to your project's `addons/` folder (e.g. `res://addons/fbx_batch_importer`).
2. Enable **FBX Batch Conversion** in **Project -> Project Settings -> Plugins**.
3. Under **Project -> Tools**, select **FBX Batch Importer...**.
4. Select your Albedo texture or existing Material (`.tres`, `.material`, `.res`).
5. If using image textures, optionally populate Normal, Metal, Emission, and Roughness maps (or enable Auto-fill to detect matching maps automatically, supporting both `Name_Albedo.png` -> `Name_Normal.png` and `Name.png` -> `Name_normal.png`).
6. Select the material output folder if creating a new material.
7. Optionally click **Process & Save Material** to generate only the `.material` resource.
8. Select the FBX source directory and scene output directory.
9. Configure **Only Output Mesh TSCN** and **Collision Shape** (`TRIMESH_COLLISION`, `SINGLE_CONVEX_COLLISION`, `SIMPLIFIED_CONVEX_COLLISION`, `MULTIPLE_CONVEX_COLLISION`), then click **Process FBX Files**.

## Changelog (v1.1.0)

* Compatible with **Godot 4.4.1 through 4.7.2** (`EditorInterface` singleton, sibling popup scene resolution, `.gd.uid` sidecars, strict GDScript typing).
* Fixed external `.material` path assignment (`ResourceSaver.FLAG_CHANGE_PATH` + `take_over_path`) so generated `.tscn` files link external materials instead of embedding duplicates inline.
* Fixed collision generation parameters (`create_convex_collision`) and recursive `.owner` assignment so generated `StaticBody3D`/`CollisionShape3D` nodes serialize into saved `.tscn` files.
* Fixed `StandardMaterial3D.emission_energy_multiplier`, `ResourceUID.has_id()` safety, browse-button auto-fill triggering, `FileDialog` signal reuse, synchronous cleanup of temporary nodes, ancestor FBX transform preservation, multi-mesh FBX support, and scrollable non-modal window layout.

## Notes

The best place to report issues is via [Github](https://github.com/Tydorius/fbx_batch_importer/issues).

## Support Me

You can donate to me through my itch.io [profile](https://tydorius.itch.io/godot-fbx-batch-importer) or through my Ko-fi [link](https://ko-fi.com/tydorius).
