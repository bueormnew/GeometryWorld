## Unit tests for Character Selection modal, settings, and player skin updates.
extends GutTest

const MODAL_SCENE = preload("res://scenes/ui/character_select_modal.tscn")
const PLAYER_SCENE = preload("res://scenes/player/player.tscn")

var _spawned_nodes: Array[Node] = []


func after_each() -> void:
	for node in _spawned_nodes:
		if is_instance_valid(node):
			node.queue_free()
	_spawned_nodes.clear()


func _spawn(node: Node) -> Node:
	_spawned_nodes.append(node)
	add_child(node)
	return node


func test_character_modal_nodes_exist() -> void:
	var modal = _spawn(MODAL_SCENE.instantiate())

	var btn_boy = modal.get_node_or_null("%BtnSelectBoy")
	var btn_girl = modal.get_node_or_null("%BtnSelectGirl")
	var card_boy = modal.get_node_or_null("%CardBoy")
	var card_girl = modal.get_node_or_null("%CardGirl")

	assert_not_null(btn_boy, "BtnSelectBoy should exist in CharacterSelectModal")
	assert_not_null(btn_girl, "BtnSelectGirl should exist in CharacterSelectModal")
	assert_not_null(card_boy, "CardBoy should exist in CharacterSelectModal")
	assert_not_null(card_girl, "CardGirl should exist in CharacterSelectModal")


func test_character_selection_boy_flow() -> void:
	SettingsManager.set_character_gender("girl")
	SettingsManager.set_character_selected(false)

	var modal = _spawn(MODAL_SCENE.instantiate())

	var btn_boy: Button = modal.get_node("%BtnSelectBoy")
	btn_boy.emit_signal("pressed")

	assert_eq(SettingsManager.get_character_gender(), "boy", "Gender should be boy after pressing boy button")
	assert_true(SettingsManager.is_character_selected(), "is_character_selected should be true")


func test_character_selection_girl_flow() -> void:
	SettingsManager.set_character_gender("boy")
	SettingsManager.set_character_selected(false)

	var modal = _spawn(MODAL_SCENE.instantiate())

	var btn_girl: Button = modal.get_node("%BtnSelectGirl")
	btn_girl.emit_signal("pressed")

	assert_eq(SettingsManager.get_character_gender(), "girl", "Gender should be girl after pressing girl button")
	assert_true(SettingsManager.is_character_selected(), "is_character_selected should be true")


func test_player_skin_swaps_on_settings_change() -> void:
	SettingsManager.set_character_gender("boy")
	var player = _spawn(PLAYER_SCENE.instantiate())

	var sprite: AnimatedSprite2D = player.get_node("PlayerVisual")
	assert_not_null(sprite.sprite_frames, "PlayerVisual should have SpriteFrames")
	var boy_frames = sprite.sprite_frames

	SettingsManager.set_character_gender("girl")
	assert_ne(sprite.sprite_frames, boy_frames, "PlayerVisual should change frames when switching to girl")
