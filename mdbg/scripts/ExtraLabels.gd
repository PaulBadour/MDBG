extends Node2D

var cardInfo
var panel
var pos = Vector2(1500, 500)

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	cardInfo = get_node("PanelContainer/CardInfo")
	panel = get_node("PanelContainer")
	
	var style = StyleBoxFlat.new()
	style.bg_color = Color(0.1, 0.1, 0.1, 0.9)
	
	style.content_margin_left = 10
	style.content_margin_right = 10
	style.content_margin_top = 5
	style.content_margin_bottom = 5
	
	panel.add_theme_stylebox_override("panel", style)
	
	cardInfo.position = pos
	panel.position = pos
	
	cardInfo.visible = false
	panel.visible = false

func showLabel(string):
	cardInfo.text = string
	if string != "":
		cardInfo.visible = true
		panel.visible = true

func removeLabel():
	cardInfo.visible = false
	panel.visible = false
	cardInfo.text = ""
