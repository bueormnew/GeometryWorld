## Educational Popup: A fullscreen overlay that displays geometry information.
## Pauses gameplay while visible. Closes on close button or interact input.
## process_mode is ALWAYS so it works while the tree is paused.
extends CanvasLayer

## Emitted when the popup is closed by the player.
signal popup_closed

## Reference to the title label.
@onready var _title_label: Label = $Overlay/PanelContainer/VBoxContainer/TitleLabel

## Reference to the content text.
@onready var _content_label: RichTextLabel = $Overlay/PanelContainer/VBoxContainer/ContentLabel

## Reference to the optional illustration.
@onready var _illustration: TextureRect = $Overlay/PanelContainer/VBoxContainer/Illustration

## Reference to the close button.
@onready var _close_button: Button = $Overlay/PanelContainer/VBoxContainer/CloseButton


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_close_button.pressed.connect(_on_close_pressed)
	_illustration.visible = false


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("interact"):
		_on_close_pressed()
		get_viewport().set_input_as_handled()


## Populates the popup with the sign's educational content.
## Parameters:
##   title: The title displayed at the top.
##   content: The educational text (≤60 words).
##   illustration: Optional texture to display.
func show_content(title: String, content: String, illustration: Texture2D = null) -> void:
	_title_label.text = title
	_content_label.text = content

	if illustration != null:
		_illustration.texture = illustration
		_illustration.visible = true
	else:
		_illustration.visible = false


## Handles closing the popup and emitting the popup_closed signal.
func _on_close_pressed() -> void:
	popup_closed.emit()
