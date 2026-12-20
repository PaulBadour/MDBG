extends Node2D

var preppedCards = []
var zoomedCard
var cardScene

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	cardScene = preload("res://Scenes/Card.tscn")

func prepCard(c) -> int:
	if c.chatLinkIdx:
		return c.chatLinkIdx
	var cSprite = c.spritePath
	#var cName = $"..".getLinkCardName(c)
	preppedCards.append(cSprite)
	c.chatLinkIdx = preppedCards.size()
	return c.chatLinkIdx

func zoomCard():
	print('Zooming')
	var card = cardScene.instantiate()
	card.initSprite(preppedCards[$"..".hoveredMeta - 1])
	$"../../PlayerHand".addCardToManager(card)
	zoomedCard = card
	await $"../../CardManager".zoomCard(card)

func unzoomCard():
	print('Unzooming')
	await $"../../CardManager".unzoomCard()
	zoomedCard.queue_free()
	zoomedCard = null
