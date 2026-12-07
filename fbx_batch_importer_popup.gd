# filename: addons/fbx_batch_importer/fbx_batch_importer_popup.gd
@tool
extends Window

const IMAGE_FILTERS: PackedStringArray = [
	"*.png", "*.jpg", "*.jpeg", "*.tga", "*.bmp", "*.webp", "*.dds", "*.exr", "*.hdr"
]
const ALBEDO_OR_MATERIAL_FILTERS: PackedStringArray = [
	"*.png", "*.jpg", "*.jpeg", "*.tga", "*.bmp", "*.webp", "*.dds", "*.exr", "*.hdr",
	"*.tres", "*.material", "*.res"
]
const COMMON_IMAGE_EXTENSIONS: Array[String] = ["png", "jpg", "jpeg", "tga", "bmp", "webp", "dds", "exr", "hdr"]
const MATERIAL_EXTENSIONS: Array[String] = [".tres", ".material", ".res"]
const ALBEDO_SUFFIXES: Array[String] = [
	"_BaseColor", "_Base_Color", "_Albedo", "_Diffuse", "_Color", "_BC", "_D",
	"_basecolor", "_base_color", "_albedo", "_diffuse", "_color", "_bc", "_d"
]
const NORMAL_SUFFIXES: Array[String] = ["_normal", "_nrm", "_n", "_Normal", "_Normals", "_N", "_Normal_Map"]
const METAL_SUFFIXES: Array[String] = ["_metal", "_metallic", "_m", "_Metallic", "_Metal", "_M", "_Metallic_Map"]
const EMISSION_SUFFIXES: Array[String] = ["_emission", "_emissive", "_e", "_emit", "_Emission", "_Emissive", "_E"]
# Exclude _Gloss/_gloss because Unity smoothness/gloss maps are inverted relative to Godot roughness.
const ROUGHNESS_SUFFIXES: Array[String] = ["_roughness", "_rough", "_r", "_Roughness", "_Rough", "_R"]

# --- UI Element NodePath Getters ---
@onready var verbosity_option_button: OptionButton = $MarginContainer/ScrollContainer/VBoxContainer/SettingsGrid/VerbosityOptionButton
@onready var albedo_line_edit: LineEdit = $MarginContainer/ScrollContainer/VBoxContainer/SettingsGrid/AlbedoLineEdit
@onready var albedo_browse_button: Button = $MarginContainer/ScrollContainer/VBoxContainer/SettingsGrid/AlbedoBrowseButton
@onready var auto_fill_check_box: CheckBox = $MarginContainer/ScrollContainer/VBoxContainer/SettingsGrid/AutoFillCheckBox
@onready var normal_line_edit: LineEdit = $MarginContainer/ScrollContainer/VBoxContainer/SettingsGrid/NormalLineEdit
@onready var normal_browse_button: Button = $MarginContainer/ScrollContainer/VBoxContainer/SettingsGrid/NormalBrowseButton
@onready var metal_line_edit: LineEdit = $MarginContainer/ScrollContainer/VBoxContainer/SettingsGrid/MetalLineEdit
@onready var metal_browse_button: Button = $MarginContainer/ScrollContainer/VBoxContainer/SettingsGrid/MetalBrowseButton
@onready var emission_line_edit: LineEdit = $MarginContainer/ScrollContainer/VBoxContainer/SettingsGrid/EmissionLineEdit
@onready var emission_browse_button: Button = $MarginContainer/ScrollContainer/VBoxContainer/SettingsGrid/EmissionBrowseButton
@onready var roughness_line_edit: LineEdit = $MarginContainer/ScrollContainer/VBoxContainer/SettingsGrid/RoughnessLineEdit
@onready var roughness_browse_button: Button = $MarginContainer/ScrollContainer/VBoxContainer/SettingsGrid/RoughnessBrowseButton
@onready var fbx_dir_line_edit: LineEdit = $MarginContainer/ScrollContainer/VBoxContainer/SettingsGrid/FBXDirLineEdit
@onready var fbx_dir_browse_button: Button = $MarginContainer/ScrollContainer/VBoxContainer/SettingsGrid/FBXDirBrowseButton
@onready var material_dir_line_edit: LineEdit = $MarginContainer/ScrollContainer/VBoxContainer/SettingsGrid/MaterialDirLineEdit
@onready var material_dir_browse_button: Button = $MarginContainer/ScrollContainer/VBoxContainer/SettingsGrid/MaterialDirBrowseButton
@onready var output_scene_dir_line_edit: LineEdit = $MarginContainer/ScrollContainer/VBoxContainer/SettingsGrid/OutputSceneDirLineEdit
@onready var output_scene_dir_browse_button: Button = $MarginContainer/ScrollContainer/VBoxContainer/SettingsGrid/OutputSceneDirBrowseButton
@onready var mesh_only_checkbox: CheckBox = $MarginContainer/ScrollContainer/VBoxContainer/SettingsGrid/MeshOnlyToggle
@onready var collision_shape_option_button: OptionButton = $MarginContainer/ScrollContainer/VBoxContainer/SettingsGrid/CollisionShapeTypeOptionButton

@onready var prep_material_button: Button = $MarginContainer/ScrollContainer/VBoxContainer/SettingsGrid/PrepMaterialbutton
@onready var process_fbx_button: Button = $MarginContainer/ScrollContainer/VBoxContainer/SettingsGrid/ProcessFBXButton
@onready var close_button: Button = $MarginContainer/ScrollContainer/VBoxContainer/SettingsGrid/Close

# File Dialogs
@onready var albedo_file_dialog: FileDialog = $AlbedoFileDialog
@onready var normal_file_dialog: FileDialog = $NormalFileDialog
@onready var metal_file_dialog: FileDialog = $MetalFileDialog
@onready var emission_file_dialog: FileDialog = $EmissionFileDialog
@onready var roughness_file_dialog: FileDialog = $RoughnessFileDialog
@onready var fbx_dir_dialog: FileDialog = $FBXDirDialog
@onready var material_dir_dialog: FileDialog = $MaterialDirDialog
@onready var output_scene_dir_dialog: FileDialog = $OutputSceneDirDialog
# --- End UI Element NodePaths ---

var original_path: String = ""
var mesh_only: bool = false

enum Verbosity {
	NONE,
	ERRORS,
	WARNINGS,
	INFO,
	DEBUG
}
enum CollisionShapes {
	TRIMESH_COLLISION,
	SINGLE_CONVEX_COLLISION,
	SIMPLIFIED_CONVEX_COLLISION,
	MULTIPLE_CONVEX_COLLISION
}

var current_verbosity: Verbosity = Verbosity.INFO
var current_shape: CollisionShapes = CollisionShapes.SINGLE_CONVEX_COLLISION

var albedo_or_material_path_internal: String = ""
var auto_fill_textures_internal: bool = false
var normal_map_path_internal: String = ""
var metal_map_path_internal: String = ""
var emission_map_path_internal: String = ""
var roughness_map_path_internal: String = ""
var fbx_directory_internal: String = ""
var material_directory_internal: String = ""
var output_scene_directory_internal: String = ""


func _ready() -> void:
	title = "FBX Batch Importer"
	close_requested.connect(hide)
	if is_instance_valid(close_button):
		close_button.pressed.connect(hide)

	verbosity_option_button.clear()
	for verbosity_name: String in Verbosity.keys():
		verbosity_option_button.add_item(verbosity_name)
	verbosity_option_button.selected = current_verbosity
	verbosity_option_button.item_selected.connect(_on_verbosity_selected)
	_update_verbosity_debug_print()

	collision_shape_option_button.clear()
	for collision_shape: String in CollisionShapes.keys():
		collision_shape_option_button.add_item(collision_shape)
	collision_shape_option_button.selected = current_shape
	collision_shape_option_button.item_selected.connect(_on_collision_shape_selected)

	mesh_only_checkbox.toggled.connect(_on_mesh_only_toggled)

	# Connect each FileDialog once so cancelling never stacks duplicate handlers.
	albedo_file_dialog.file_selected.connect(func(path: String) -> void: _set_line_edit_text(albedo_line_edit, path))
	normal_file_dialog.file_selected.connect(func(path: String) -> void: _set_line_edit_text(normal_line_edit, path))
	metal_file_dialog.file_selected.connect(func(path: String) -> void: _set_line_edit_text(metal_line_edit, path))
	emission_file_dialog.file_selected.connect(func(path: String) -> void: _set_line_edit_text(emission_line_edit, path))
	roughness_file_dialog.file_selected.connect(func(path: String) -> void: _set_line_edit_text(roughness_line_edit, path))
	fbx_dir_dialog.dir_selected.connect(func(path: String) -> void: _set_line_edit_text(fbx_dir_line_edit, path))
	material_dir_dialog.dir_selected.connect(func(path: String) -> void: _set_line_edit_text(material_dir_line_edit, path))
	output_scene_dir_dialog.dir_selected.connect(func(path: String) -> void: _set_line_edit_text(output_scene_dir_line_edit, path))

	albedo_line_edit.text_changed.connect(_on_albedo_path_changed)
	albedo_browse_button.pressed.connect(func() -> void: _show_file_dialog(albedo_file_dialog, ALBEDO_OR_MATERIAL_FILTERS))

	auto_fill_check_box.toggled.connect(_on_auto_fill_toggled)

	normal_line_edit.text_changed.connect(func(text: String) -> void: normal_map_path_internal = text; _print_debug("Normal map path set to: {p}".format({"p": text})))
	normal_browse_button.pressed.connect(func() -> void: _show_file_dialog(normal_file_dialog, IMAGE_FILTERS))

	metal_line_edit.text_changed.connect(func(text: String) -> void: metal_map_path_internal = text; _print_debug("Metal map path set to: {p}".format({"p": text})))
	metal_browse_button.pressed.connect(func() -> void: _show_file_dialog(metal_file_dialog, IMAGE_FILTERS))

	emission_line_edit.text_changed.connect(func(text: String) -> void: emission_map_path_internal = text; _print_debug("Emission map path set to: {p}".format({"p": text})))
	emission_browse_button.pressed.connect(func() -> void: _show_file_dialog(emission_file_dialog, IMAGE_FILTERS))

	roughness_line_edit.text_changed.connect(func(text: String) -> void: roughness_map_path_internal = text; _print_debug("Roughness map path set to: {p}".format({"p": text})))
	roughness_browse_button.pressed.connect(func() -> void: _show_file_dialog(roughness_file_dialog, IMAGE_FILTERS))

	fbx_dir_line_edit.text_changed.connect(func(text: String) -> void: fbx_directory_internal = text; _print_debug("FBX directory set to: {d}".format({"d": text})))
	fbx_dir_browse_button.pressed.connect(func() -> void: _show_dir_dialog(fbx_dir_dialog))

	material_dir_line_edit.text_changed.connect(func(text: String) -> void: material_directory_internal = text; _print_debug("Material directory set to: {d}".format({"d": text})))
	material_dir_browse_button.pressed.connect(func() -> void: _show_dir_dialog(material_dir_dialog))

	output_scene_dir_line_edit.text_changed.connect(func(text: String) -> void: output_scene_directory_internal = text; _print_debug("Output scene directory set to: {d}".format({"d": text})))
	output_scene_dir_browse_button.pressed.connect(func() -> void: _show_dir_dialog(output_scene_dir_dialog))

	prep_material_button.pressed.connect(_on_prep_material_button_pressed)
	process_fbx_button.pressed.connect(_on_process_fbx_button_pressed)

	# Initialize internal variables from LineEdits if they have default text
	_on_albedo_path_changed(albedo_line_edit.text)
	auto_fill_textures_internal = auto_fill_check_box.button_pressed
	normal_map_path_internal = normal_line_edit.text
	metal_map_path_internal = metal_line_edit.text
	emission_map_path_internal = emission_line_edit.text
	roughness_map_path_internal = roughness_line_edit.text
	fbx_directory_internal = fbx_dir_line_edit.text
	material_directory_internal = material_dir_line_edit.text
	output_scene_directory_internal = output_scene_dir_line_edit.text

	if Engine.is_editor_hint():
		_print_debug("Auto-fill textures initial state: {b}".format({"b": auto_fill_textures_internal}))


# --- Helpers for File/Dir Dialogs ---
func _set_line_edit_text(target_line_edit: LineEdit, path: String) -> void:
	target_line_edit.text = path
	target_line_edit.text_changed.emit(path)


func _show_file_dialog(dialog: FileDialog, filters: PackedStringArray) -> void:
	dialog.clear_filters()
	for f: String in filters:
		dialog.add_filter(f)
	dialog.popup_centered_ratio()


func _show_dir_dialog(dialog: FileDialog) -> void:
	dialog.popup_centered_ratio()


# --- Signal Handlers for UI ---
func _on_collision_shape_selected(index: int) -> void:
	current_shape = index as CollisionShapes
	_print_debug("Collision shape type set to {v}".format({"v": CollisionShapes.keys()[current_shape]}))


func _on_mesh_only_toggled(button_pressed: bool) -> void:
	mesh_only = button_pressed
	_print_debug("Mesh only mode set to: {b}".format({"b": mesh_only}))


func _on_verbosity_selected(index: int) -> void:
	current_verbosity = index as Verbosity
	_update_verbosity_debug_print()


func _update_verbosity_debug_print() -> void:
	if Engine.is_editor_hint():
		_print_debug("Verbosity set to {v}".format({"v": Verbosity.keys()[current_verbosity]}))


func _on_albedo_path_changed(new_path: String) -> void:
	albedo_or_material_path_internal = new_path
	if Engine.is_editor_hint():
		_print_debug("Albedo/Material path set to: {p}".format({"p": albedo_or_material_path_internal}))

	self.original_path = convert_uid(albedo_or_material_path_internal)

	if auto_fill_textures_internal and not self.original_path.is_empty():
		_auto_fill_texture_paths()


func _on_auto_fill_toggled(button_pressed: bool) -> void:
	auto_fill_textures_internal = button_pressed
	if Engine.is_editor_hint():
		_print_debug("Auto-fill textures set to: {b}".format({"b": auto_fill_textures_internal}))
	if auto_fill_textures_internal and not albedo_or_material_path_internal.is_empty():
		self.original_path = convert_uid(albedo_or_material_path_internal)
		if not self.original_path.is_empty():
			_auto_fill_texture_paths()


# --- Get Methods for each input field ---
func get_albedo_or_material_path() -> String:
	if albedo_line_edit != null:
		return albedo_line_edit.text
	return ""


func get_normal_map_path() -> String:
	if normal_line_edit != null:
		return normal_line_edit.text
	return ""


func get_metal_map_path() -> String:
	if metal_line_edit != null:
		return metal_line_edit.text
	return ""


func get_emission_map_path() -> String:
	if emission_line_edit != null:
		return emission_line_edit.text
	return ""


func get_roughness_map_path() -> String:
	if roughness_line_edit != null:
		return roughness_line_edit.text
	return ""


func get_fbx_directory() -> String:
	if fbx_dir_line_edit != null:
		return fbx_dir_line_edit.text
	return ""


func get_material_directory() -> String:
	if material_dir_line_edit != null:
		return material_dir_line_edit.text
	return ""


func get_output_scene_directory() -> String:
	if output_scene_dir_line_edit != null:
		return output_scene_dir_line_edit.text
	return ""


# --- Action Button Handlers ---
func _on_prep_material_button_pressed() -> void:
	self.original_path = convert_uid(get_albedo_or_material_path())
	if self.original_path.is_empty() and not albedo_or_material_path_internal.is_empty():
		_print_error("Albedo/Material path '{path}' could not be resolved. Cannot prepare material.".format({"path": albedo_or_material_path_internal}))
		return
	if self.original_path.is_empty():
		_print_error("Albedo/Material path is empty. Cannot prepare material.")
		return

	var mat: Material = _prep_material()
	if mat != null:
		_set_line_edit_text(albedo_line_edit, albedo_or_material_path_internal)
		_refresh_editor_filesystem()
		_print_info("Material processing complete. Current material path: " + albedo_or_material_path_internal)
	else:
		_print_error("Material processing failed or material not saved.")


func _on_process_fbx_button_pressed() -> void:
	self.mesh_only = mesh_only_checkbox.button_pressed
	self.original_path = convert_uid(get_albedo_or_material_path())
	if self.original_path.is_empty() and not albedo_or_material_path_internal.is_empty():
		_print_error("Albedo/Material path '{path}' could not be resolved. Cannot process FBX files.".format({"path": albedo_or_material_path_internal}))
		return
	if self.original_path.is_empty():
		_print_error("Albedo/Material path is empty. Cannot process FBX files.")
		return

	process_fbx_files()


# --- UID & Path Helpers ---
func convert_uid(item_path: String) -> String:
	_print_debug("Attempting to convert UID for: " + item_path)
	if item_path.begins_with("uid://"):
		_print_debug("Path begins with 'uid://'")
		var uid_val: int = ResourceUID.text_to_id(item_path)
		_print_debug("UID integer = " + str(uid_val))
		if uid_val != ResourceUID.INVALID_ID and ResourceUID.has_id(uid_val):
			var resolved_path: String = ResourceUID.get_id_path(uid_val)
			if resolved_path.is_empty():
				_print_error("ResourceUID could not resolve UID {uid} to a path.".format({"uid": item_path}))
				return ""
			_print_debug("Resolved UID {uid} to path: {p}".format({"uid": item_path, "p": resolved_path}))
			return resolved_path
		else:
			_print_error("Unregistered or invalid UID: {uid}".format({"uid": item_path}))
			return ""
	return item_path


func _is_material_path(path: String) -> bool:
	var lower_path: String = path.to_lower()
	for ext: String in MATERIAL_EXTENSIONS:
		if lower_path.ends_with(ext):
			return true
	return false


func _ensure_dir_exists(dir_path: String) -> bool:
	if dir_path.is_empty():
		return false
	var abs_dir: String = ProjectSettings.globalize_path(dir_path)
	if DirAccess.dir_exists_absolute(abs_dir):
		return true
	var err: Error = DirAccess.make_dir_recursive_absolute(abs_dir)
	if err != OK:
		_print_error("Failed to create directory '{d}': {e}".format({"d": dir_path, "e": error_string(err)}))
		return false
	return true


func _refresh_editor_filesystem() -> void:
	if Engine.is_editor_hint() and EditorInterface.get_resource_filesystem() != null:
		EditorInterface.get_resource_filesystem().scan()


# --- Material Prep Section ---
func _prep_material() -> Material:
	_print_info("--- Preparing Material ---")
	if self.original_path.is_empty():
		_print_error("Resolved Albedo/Material path is empty. Cannot prepare material.")
		return null

	var loaded_resource: Resource = ResourceLoader.load(self.original_path)
	if loaded_resource == null:
		_print_error("Failed to load resource at resolved path: {p}".format({"p": self.original_path}))
		return null

	if loaded_resource is Material:
		_print_info("Provided resource is an existing Material. Using it directly.")
		albedo_or_material_path_internal = self.original_path
		return loaded_resource as Material
	elif loaded_resource is Texture2D:
		_print_info("Provided resource is a Texture2D. Creating a new StandardMaterial3D.")
		return _create_material_from_textures(loaded_resource as Texture2D)
	else:
		_print_warning("Provided resource at '{p}' is not a Material or Texture2D. Attempting material creation.".format({"p": self.original_path}))
		return _create_material_from_textures(null)


func _create_material_from_textures(albedo_texture_resource: Texture2D = null) -> StandardMaterial3D:
	var new_material: StandardMaterial3D = StandardMaterial3D.new()
	_print_debug("Created new StandardMaterial3D.")

	var albedo_tex_to_use: Texture2D = albedo_texture_resource
	if albedo_tex_to_use == null and not self.original_path.is_empty() and not _is_material_path(self.original_path):
		var loaded_albedo: Resource = ResourceLoader.load(self.original_path)
		if loaded_albedo is Texture2D:
			albedo_tex_to_use = loaded_albedo as Texture2D
			_print_debug("Loaded albedo texture from path: {p}".format({"p": self.original_path}))
		else:
			_print_warning("Could not load albedo texture from path: {p}".format({"p": self.original_path}))

	if albedo_tex_to_use != null:
		new_material.albedo_texture = albedo_tex_to_use
		_print_info("Albedo texture set.")
	elif self.original_path.is_empty() or _is_material_path(self.original_path):
		_print_warning("No albedo texture provided or resolved from albedo/material path.")

	var resolved_normal_path: String = convert_uid(get_normal_map_path())
	if not resolved_normal_path.is_empty():
		var normal_res: Resource = ResourceLoader.load(resolved_normal_path)
		if normal_res is Texture2D:
			new_material.normal_enabled = true
			new_material.normal_texture = normal_res as Texture2D
			_print_info("Normal map texture set from: " + resolved_normal_path)
		else:
			_print_warning("Could not load normal map texture from path: {p}".format({"p": resolved_normal_path}))

	var resolved_metal_path: String = convert_uid(get_metal_map_path())
	if not resolved_metal_path.is_empty():
		var metal_res: Resource = ResourceLoader.load(resolved_metal_path)
		if metal_res is Texture2D:
			new_material.metallic_texture = metal_res as Texture2D
			new_material.metallic_texture_channel = StandardMaterial3D.TEXTURE_CHANNEL_RED
			new_material.metallic = 1.0
			_print_info("Metal map texture set from: " + resolved_metal_path)
		else:
			_print_warning("Could not load metal map texture from path: {p}".format({"p": resolved_metal_path}))

	var resolved_emission_path: String = convert_uid(get_emission_map_path())
	if not resolved_emission_path.is_empty():
		var emission_res: Resource = ResourceLoader.load(resolved_emission_path)
		if emission_res is Texture2D:
			new_material.emission_enabled = true
			new_material.emission_texture = emission_res as Texture2D
			new_material.emission_energy_multiplier = 1.0
			_print_info("Emission map texture set from: " + resolved_emission_path)
		else:
			_print_warning("Could not load emission map texture from path: {p}".format({"p": resolved_emission_path}))

	var resolved_roughness_path: String = convert_uid(get_roughness_map_path())
	if not resolved_roughness_path.is_empty():
		var roughness_res: Resource = ResourceLoader.load(resolved_roughness_path)
		if roughness_res is Texture2D:
			new_material.roughness_texture = roughness_res as Texture2D
			new_material.roughness_texture_channel = StandardMaterial3D.TEXTURE_CHANNEL_GREEN
			new_material.roughness = 1.0
			_print_info("Roughness map texture set from: " + resolved_roughness_path)
		else:
			_print_warning("Could not load roughness map texture from path: {p}".format({"p": resolved_roughness_path}))

	var resolved_material_dir: String = convert_uid(get_material_directory())
	if resolved_material_dir.is_empty():
		_print_warning("Material output directory is not set. New material will not be saved to disk.")
		return new_material

	var base_filename_for_mat: String = ""
	if not self.original_path.is_empty() and not _is_material_path(self.original_path):
		base_filename_for_mat = self.original_path.get_file().get_basename()
	elif albedo_tex_to_use != null and not albedo_tex_to_use.resource_path.is_empty():
		base_filename_for_mat = albedo_tex_to_use.resource_path.get_file().get_basename()
	else:
		_print_warning("Could not determine a base filename for the new material from '{orig}'. It will not be saved.".format({"orig": self.original_path}))
		return new_material

	if base_filename_for_mat.is_empty():
		_print_warning("Base filename for material is empty. Material will not be saved.")
		return new_material

	if not _ensure_dir_exists(resolved_material_dir):
		return new_material

	var material_save_path: String = resolved_material_dir.path_join(base_filename_for_mat + ".material")
	var save_flags: int = ResourceSaver.FLAG_CHANGE_PATH | ResourceSaver.FLAG_REPLACE_SUBRESOURCE_PATHS
	var save_error: Error = ResourceSaver.save(new_material, material_save_path, save_flags)
	if save_error != OK:
		_print_error("Failed to save new material to: {p} Error: {e}".format({"p": material_save_path, "e": error_string(save_error)}))
	else:
		new_material.take_over_path(material_save_path)
		_print_info("Saved new material to: {p}".format({"p": material_save_path}))
		albedo_or_material_path_internal = material_save_path
	return new_material


func _candidate_stems_from_albedo(base_name: String) -> Array[String]:
	var stems: Array[String] = []
	for suffix: String in ALBEDO_SUFFIXES:
		if base_name.ends_with(suffix):
			var stripped: String = base_name.substr(0, base_name.length() - suffix.length())
			if not stripped.is_empty() and not stripped in stems:
				stems.append(stripped)
	if not base_name in stems:
		stems.append(base_name)
	return stems


func _find_matching_texture(base_dir: String, stems: Array[String], suffixes: Array[String], preferred_ext: String, actual_files_lower: Dictionary = {}) -> String:
	var ext_order: Array[String] = []
	if not preferred_ext.is_empty():
		ext_order.append(preferred_ext)
	for ext: String in COMMON_IMAGE_EXTENSIONS:
		if ext != preferred_ext:
			ext_order.append(ext)

	for stem: String in stems:
		for ext: String in ext_order:
			for suffix: String in suffixes:
				var candidate_name: String = stem + suffix + "." + ext
				if not actual_files_lower.is_empty():
					var lower_name: String = candidate_name.to_lower()
					if actual_files_lower.has(lower_name):
						return base_dir.path_join(str(actual_files_lower[lower_name]))
				else:
					var potential_path: String = base_dir.path_join(candidate_name)
					if FileAccess.file_exists(potential_path):
						return potential_path
	return ""


func _auto_fill_texture_paths() -> void:
	if self.original_path.is_empty() or _is_material_path(self.original_path):
		_print_debug("Albedo/Material path '{p}' is empty or a material resource, skipping auto-fill.".format({"p": self.original_path}))
		return

	var base_dir: String = self.original_path.get_base_dir()
	var file_name_no_ext: String = self.original_path.get_file().get_basename()
	var original_ext: String = self.original_path.get_extension().to_lower()

	if not original_ext in COMMON_IMAGE_EXTENSIONS:
		_print_debug("Original path '{p}' extension is not a common image type, skipping auto-fill.".format({"p": self.original_path}))
		return

	var actual_files_lower: Dictionary = {}
	for fname: String in DirAccess.get_files_at(base_dir):
		actual_files_lower[fname.to_lower()] = fname

	var stems: Array[String] = _candidate_stems_from_albedo(file_name_no_ext)

	var found_normal: String = _find_matching_texture(base_dir, stems, NORMAL_SUFFIXES, original_ext, actual_files_lower)
	if not found_normal.is_empty() and normal_line_edit.text.is_empty():
		_set_line_edit_text(normal_line_edit, found_normal)

	var found_metal: String = _find_matching_texture(base_dir, stems, METAL_SUFFIXES, original_ext, actual_files_lower)
	if not found_metal.is_empty() and metal_line_edit.text.is_empty():
		_set_line_edit_text(metal_line_edit, found_metal)

	var found_emission: String = _find_matching_texture(base_dir, stems, EMISSION_SUFFIXES, original_ext, actual_files_lower)
	if not found_emission.is_empty() and emission_line_edit.text.is_empty():
		_set_line_edit_text(emission_line_edit, found_emission)

	var found_roughness: String = _find_matching_texture(base_dir, stems, ROUGHNESS_SUFFIXES, original_ext, actual_files_lower)
	if not found_roughness.is_empty() and roughness_line_edit.text.is_empty():
		_set_line_edit_text(roughness_line_edit, found_roughness)

	_print_debug("Auto-filled texture paths based on albedo path: {p}".format({"p": self.original_path}))
	_print_debug("Found Normal: {n}, Metal: {m}, Emission: {e}, Roughness: {r}".format({
		"n": found_normal if not found_normal.is_empty() else "None",
		"m": found_metal if not found_metal.is_empty() else "None",
		"e": found_emission if not found_emission.is_empty() else "None",
		"r": found_roughness if not found_roughness.is_empty() else "None",
	}))


## --- FBX Texturing Section ---
func process_fbx_files() -> void:
	_print_info("--- Starting FBX Batch Processing ---")

	var resolved_fbx_dir: String = convert_uid(get_fbx_directory())
	var resolved_output_scene_dir: String = convert_uid(get_output_scene_directory())

	if resolved_fbx_dir.is_empty():
		_print_error("FBX directory is not set or could not be resolved.")
		return
	if resolved_output_scene_dir.is_empty():
		_print_error("Output scene directory is not set or could not be resolved.")
		return
	if self.original_path.is_empty():
		_print_error("Albedo or Material path (resolved) is not set.")
		return
	if not _ensure_dir_exists(resolved_output_scene_dir):
		return

	var target_material: Material = _prep_material()
	if target_material == null:
		_print_error("Material preparation failed. Aborting FBX processing.")
		return

	var dir: DirAccess = DirAccess.open(resolved_fbx_dir)
	if dir != null:
		dir.list_dir_begin()
		var file_name: String = dir.get_next()
		while not file_name.is_empty():
			if not dir.current_is_dir() and file_name.to_lower().ends_with(".fbx"):
				_print_debug("Identified FBX file: " + file_name)
				var fbx_full_path: String = resolved_fbx_dir.path_join(file_name)
				_print_debug("Processing FBX at: " + fbx_full_path)
				_process_single_fbx(fbx_full_path, target_material, resolved_output_scene_dir)
			file_name = dir.get_next()
		dir.list_dir_end()
		_refresh_editor_filesystem()
		_print_info("--- FBX Batch Processing Finished ---")
	else:
		_print_error("Could not open FBX directory: {d}".format({"d": resolved_fbx_dir}))


func _process_single_fbx(fbx_path: String, target_material: Material, resolved_output_dir: String) -> void:
	_print_info("Processing FBX: {p}".format({"p": fbx_path}))

	var fbx_resource: PackedScene = ResourceLoader.load(fbx_path, "PackedScene", ResourceLoader.CACHE_MODE_IGNORE) as PackedScene
	if fbx_resource == null:
		_print_error("Failed to load FBX resource as PackedScene: {p}".format({"p": fbx_path}))
		return

	var fbx_scene_instance: Node = fbx_resource.instantiate(PackedScene.GEN_EDIT_STATE_DISABLED)
	if fbx_scene_instance == null:
		_print_error("Failed to instantiate FBX scene: {p}".format({"p": fbx_path}))
		return

	var source_meshes: Array[MeshInstance3D] = []
	_collect_mesh_instances(fbx_scene_instance, source_meshes)
	if source_meshes.is_empty():
		_print_warning("No MeshInstance3D found in FBX file: {p}. Skipping.".format({"p": fbx_path}))
		fbx_scene_instance.free()
		return

	var prepared_meshes: Array[MeshInstance3D] = []
	for orig_mi: MeshInstance3D in source_meshes:
		if orig_mi.mesh == null:
			_print_warning("Original MeshInstance '{n}' in {p} has no mesh resource. Skipping mesh.".format({"n": orig_mi.name, "p": fbx_path}))
			continue
		var new_mesh_instance: MeshInstance3D = MeshInstance3D.new()
		var duplicated_mesh: Mesh = orig_mi.mesh.duplicate(true) as Mesh
		new_mesh_instance.mesh = duplicated_mesh
		new_mesh_instance.name = orig_mi.name
		new_mesh_instance.transform = _compute_relative_transform(fbx_scene_instance, orig_mi)

		if duplicated_mesh != null:
			var surface_count: int = duplicated_mesh.get_surface_count()
			if surface_count > 0:
				# Clear embedded FBX default materials so only the chosen target_material is serialized.
				for s: int in range(surface_count):
					duplicated_mesh.surface_set_material(s, null)
				new_mesh_instance.material_override = target_material
				_print_info("Applied material override to MeshInstance3D '{name}'.".format({"name": new_mesh_instance.name}))
			else:
				_print_warning("MeshInstance3D '{name}' has no surfaces.".format({"name": new_mesh_instance.name}))
		prepared_meshes.append(new_mesh_instance)

	if prepared_meshes.is_empty():
		_print_warning("All MeshInstance3D nodes in {p} lacked mesh resources. Skipping.".format({"p": fbx_path}))
		fbx_scene_instance.free()
		return

	var scene_name: String = fbx_path.get_file().get_basename()
	var root_node: Node3D = null

	if mesh_only and prepared_meshes.size() == 1:
		_print_debug("Using mesh-only mode for {name}".format({"name": scene_name}))
		root_node = prepared_meshes[0]
		root_node.name = scene_name
	else:
		_print_debug("Creating {mode} scene for {name}".format({
			"mode": "multi-mesh" if mesh_only else "physics-enabled",
			"name": scene_name
		}))
		root_node = Node3D.new()
		root_node.name = scene_name
		for new_mesh_instance: MeshInstance3D in prepared_meshes:
			root_node.add_child(new_mesh_instance)
			new_mesh_instance.owner = root_node
			if not mesh_only:
				_add_physics_components(new_mesh_instance)
			_set_owner_recursive(new_mesh_instance, root_node)

	var scene_save_path: String = resolved_output_dir.path_join(scene_name + ".tscn")
	var packed_scene_to_save: PackedScene = PackedScene.new()

	var pack_error: Error = packed_scene_to_save.pack(root_node)
	if pack_error != OK:
		_print_error("Failed to pack scene for saving: {p} Error: {e}".format({"p": scene_save_path, "e": error_string(pack_error)}))
	else:
		var save_error: Error = ResourceSaver.save(packed_scene_to_save, scene_save_path, ResourceSaver.FLAG_REPLACE_SUBRESOURCE_PATHS)
		if save_error != OK:
			_print_error("Failed to save scene to: {p} Error: {e}".format({"p": scene_save_path, "e": error_string(save_error)}))
		else:
			_print_info("Successfully saved scene to: {p}".format({"p": scene_save_path}))

	# Clean up out-of-tree temporary nodes synchronously to prevent orphan accumulation.
	fbx_scene_instance.free()
	root_node.free()


func _collect_mesh_instances(node: Node, out: Array[MeshInstance3D]) -> void:
	if node is MeshInstance3D:
		out.append(node as MeshInstance3D)
	for child: Node in node.get_children():
		_collect_mesh_instances(child, out)


func _compute_relative_transform(root: Node, target: Node3D) -> Transform3D:
	var xf: Transform3D = target.transform
	var cur: Node = target.get_parent()
	while cur != null and cur != root:
		if cur is Node3D:
			xf = (cur as Node3D).transform * xf
		cur = cur.get_parent()
	if root is Node3D:
		xf = (root as Node3D).transform * xf
	return xf


func _set_owner_recursive(node: Node, scene_owner: Node) -> void:
	for child: Node in node.get_children():
		child.owner = scene_owner
		_set_owner_recursive(child, scene_owner)


## --- Verbosity Helpers ---
func _print_error(message: String) -> void:
	if current_verbosity >= Verbosity.ERRORS:
		printerr("ERROR (FBX Importer): {msg}".format({"msg": message}))


func _print_warning(message: String) -> void:
	if current_verbosity >= Verbosity.WARNINGS:
		print("WARNING (FBX Importer): {msg}".format({"msg": message}))


func _print_info(message: String) -> void:
	if current_verbosity >= Verbosity.INFO:
		print("INFO (FBX Importer): {msg}".format({"msg": message}))


func _print_debug(message: String) -> void:
	if current_verbosity >= Verbosity.DEBUG:
		print("DEBUG (FBX Importer): {msg}".format({"msg": message}))


func _add_physics_components(mesh_instance: MeshInstance3D) -> void:
	_print_debug("Adding physics components to {name} with collision type: {type}".format({
		"name": mesh_instance.name,
		"type": CollisionShapes.keys()[current_shape]
	}))

	match current_shape:
		CollisionShapes.TRIMESH_COLLISION:
			mesh_instance.create_trimesh_collision()
			_print_debug("Created trimesh collision for {name}".format({"name": mesh_instance.name}))
		CollisionShapes.SINGLE_CONVEX_COLLISION:
			mesh_instance.create_convex_collision(true, false)
			_print_debug("Created single convex collision for {name}".format({"name": mesh_instance.name}))
		CollisionShapes.SIMPLIFIED_CONVEX_COLLISION:
			mesh_instance.create_convex_collision(true, true)
			_print_debug("Created simplified convex collision for {name}".format({"name": mesh_instance.name}))
		CollisionShapes.MULTIPLE_CONVEX_COLLISION:
			mesh_instance.create_multiple_convex_collisions()
			_print_debug("Created multiple convex collisions for {name}".format({"name": mesh_instance.name}))
		_:
			_print_warning("Unknown collision shape type selected: {t}".format({"t": current_shape}))
			mesh_instance.create_trimesh_collision()
