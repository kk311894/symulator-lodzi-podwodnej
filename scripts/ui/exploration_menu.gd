class_name ExplorationMenu
extends Control
## Lightweight centered overlay menu opened via Esc in exploration mode.
## Lets user resume exploration or return to the configuration panel.

# Signals emitted upward to AppController when user clicks button.
signal resume_requested()
signal return_to_config_requested()

# Scene node references.
@onready var title_label: Label = %TitleLabel
@onready var controls_label: Label = %ControlsLabel
@onready var resume_button: Button = %ResumeButton
@onready var return_config_button: Button = %ReturnConfigButton


func _ready() -> void:
	visible = false
	if title_label != null:
		title_label.text = "Tryb eksploracji"
	if controls_label != null:
		controls_label.text = (
			"Esc - otwórz / zamknij menu\n"
			+ "F1 - ukryj / pokaż HUD"
		)
	if resume_button != null:
		resume_button.text = "Wznów eksplorację"
		resume_button.pressed.connect(func() -> void: resume_requested.emit())
	if return_config_button != null:
		return_config_button.text = "Powrót do konfiguracji"
		return_config_button.pressed.connect(func() -> void: return_to_config_requested.emit())


## Shows or hides the overlay and focuses the primary button when opened.
func set_open(open: bool) -> void:
	visible = open
	if open and resume_button != null:
		resume_button.grab_focus()


## Returns true while the overlay menu is currently visible.
func is_open() -> bool:
	return visible