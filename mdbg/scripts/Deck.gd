extends "res://scripts/Pile.gd"

var discard = []

const OOS = Vector2(-500, 500)

# Good test cards:
# High Damage: IMPOSSIBLE_TRICKSHOT
# Making Wounds: CRAZED_RAMPAGE
# Testing reveal: WEB_SHOOTERS

var debugCards = []

func initStarterDeck():
	var heroScene = preload("res://Scenes/Hero.tscn")
	for i in range(8): # 8
		var newCard = heroScene.instantiate()
		newCard.initHero(GameData.SHIELD_AGENT) # SHIELD_AGENT
		get_parent().addCardToManager(newCard)
		addCards(newCard)

	for i in range(4): # 4
		var newCard = heroScene.instantiate()
		newCard.initHero(GameData.SHIELD_TROOPER) # SHIELD_TROOPER
		get_parent().addCardToManager(newCard)
		addCards(newCard)
	
	for i in debugCards:
		var newCard = heroScene.instantiate()
		newCard.initHero(i)
		get_parent().addCardToManager(newCard)
		addCards(newCard)

	for i in cards:
		i.position = OOS

	shuffle()

# Grossly oversimplified and overwriting the super class
func draw(c=null):
	if c:
		if c in cards:
			cards.erase(c)
			updateDrawCount()
			return c
		return null
	if cards.size() == 0:
		resetDiscardDraw()
		if cards.size() == 0:
			return null
	
	var drawn_c = cards.pop_front()
	updateDrawCount()
	return drawn_c

func resetDiscardDraw(keepTop=false):
	if discard.size() == 0 or (cards.size() > 0 and not keepTop):
		return
	discard.shuffle()

	if keepTop:
		cards.append_array(discard)
	else:
		addCards(discard)
	discard.clear()
	updateDiscardCount()
	updateDrawCount()
	print(cards.size(), discard.size())

func discardCard(card):
	discard.insert(0, card)
	#card.position = OOS
	get_parent().animateCard(card, OOS)
	updateDiscardCount()

# This is gonna need to allow for discard shuffle mid get
func getTop(num=1):
	if cards.size() < num:
		resetDiscardDraw(true)
		if cards.size() < num:
			print("inner clause")
			if cards.size() > 0:
				return cards
			return null
	return cards.slice(0, num)
	#if cards.size() == 0:
		#if discard.size() == 0:
			#return null
		#resetDiscardDraw()
	#if num == 1:
		#if cards[0].identifier == "Hero":
			#print(cards[0].getFuncName())
		#else:
			#print(cards[0].identifier)
		#return cards[0]
	#if num <= cards.size():
		#var c = cards.slice(0, num)
		#return c
	#else:
		#var c = cards.duplicate()
		#resetDiscardDraw()
		#c.append_array(cards)
		#cards = c.duplicate()
		#updateDrawCount()
		#c = cards.slice(0, num)
		#return c

func reveal(n=1):
	var c = getTop(n)
	if not c:
		return
	await $"../../BlackScreen".revealFromDeck(c)
	return c if c.size() != 1 else c[0]

func updateDiscardCount():
	get_parent().updateDiscardCount(discard.size())
	
func updateDrawCount():
	get_parent().updateDeckCount(cards.size())
