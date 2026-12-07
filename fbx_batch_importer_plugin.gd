# filename: addons/fbx_batch_importer/fbx_batch_importer_plugin.gd
@tool
extends EditorPlugin

var popup_window_scene: PackedScene = null
var popup_instance: Window = null
var _menu_registered: bool = false


func _get_popup_scene_path() -> String:
	var plugin_script: Script = get_script() as Script
	if plugin_script != null and not plugin_script.resource_path.is_empty():
		return plugin_script.resource_path.get_base_dir().path_join("fbx_batch_importer_popup.tscn")
	return "res://addons/fbx_batch_importer/fbx_batch_importer_popup.tscn"


func _enter_tree() -> void:
	var scene_path: String = _get_popup_scene_path()
	popup_window_scene = load(scene_path) as PackedScene
	if popup_window_scene == null:
		printerr("FBX Batch Importer Plugin: Failed to load popup scene at: ", scene_path)
		return

	add_tool_menu_item("FBX Batch Importer...", _on_tool_menu_item_pressed)
	_menu_registered = true


func _exit_tree() -> void:
	if _menu_registered:
		remove_tool_menu_item("FBX Batch Importer...")
		_menu_registered = false
	if is_instance_valid(popup_instance):
		popup_instance.queue_free()
		popup_instance = null


func _on_tool_menu_item_pressed() -> void:
	if popup_window_scene != null:
		if not is_instance_valid(popup_instance):
			popup_instance = popup_window_scene.instantiate() as Window
			if popup_instance == null:
				printerr("FBX Batch Importer Plugin: Popup root node is not a Window.")
				return
			EditorInterface.get_base_control().add_child(popup_instance)

		popup_instance.popup_centered()
	else:
		printerr("FBX Batch Importer Plugin: Popup scene not loaded or invalid.")
