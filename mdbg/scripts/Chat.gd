extends Node2D

var label
var turnCounter = 1
var manager

var hoveredMeta = null

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	label = $ChatLabel
	manager = $CardZoomManager

func addText(text):
	label.text = label.text + '\n' + text

func linkCard(c):
	var idx = manager.prepCard(c)
	var s = "[b][url=" + str(idx) + "]" + getLinkCardName(c) + "[/url][/b]"
	return s

func getLinkCardName(c):
	var cardName = ""
	if c.identifier == "Hero" or c.identifier == "Villain":
		cardName = c.cardName
	elif c.identifier == "Tactic":
		cardName = c.tName
	else:
		cardName = c.identifier
	return cardName

func newTurn():
	addText("----------\nTurn " + turnCounter)
	turnCounter += 1

func _on_chat_label_meta_hover_started(meta: Variant) -> void:
	hoveredMeta = int(meta)

func _on_chat_label_meta_hover_ended(meta: Variant) -> void:
	if hoveredMeta == int(meta):
		hoveredMeta = null
