extends Door

func _ready() -> void:
	SignalBus.connect("level_generation_finished", open)

func open():
	animationPlayer.play("open")
	$Open.play()
