extends Control
class_name Codex

@export var codexTheme: Theme
@export var infoButtonsVBOX: VBoxContainer
@export var infoTextBox: Label

var knowledge: Dictionary[String, String] = {}


func _ready() -> void:
	SignalBus.add_codex_knowledge.connect(_add_knowledge)


func _add_knowledge(btnName: String, knowledgeStr: String) -> void:
	if knowledge.has(btnName): return
	knowledge[btnName] = knowledgeStr

	var btn := Button.new()
	btn.text = btnName
	btn.theme = codexTheme
	btn.pressed.connect(_button_pressed.bind(btnName))
	infoButtonsVBOX.add_child(btn)
	
	for child in infoButtonsVBOX.get_children():
		if child is Label:
			child.queue_free()


func _button_pressed(buttonName: String):
	if !knowledge.has(buttonName): return
	infoTextBox.text = knowledge[buttonName]


func _on_hide_text_pressed() -> void:
	infoTextBox.text = ""
