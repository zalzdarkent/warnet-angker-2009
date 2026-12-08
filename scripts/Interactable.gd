class_name Interactable
extends StaticBody3D

@export var interaction_id: String = ""
@export var prompt_text: String = "Tekan [E] untuk berinteraksi"

signal interacted(interaction_id: String)

func get_prompt() -> String:
	return prompt_text

func trigger_interact() -> void:
	emit_signal("interacted", interaction_id)
