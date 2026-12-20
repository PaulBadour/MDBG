extends Node2D

const TRANSPARENCY = .8

const MAX_ROW = 8
const START_LOC = Vector2(100, 200)
const X_INCR = 200
const Y_INCR = 300

const BUTTON_LOCATION = Vector2(1700, 400)

var customButtons = []
var inCustom = false

var isCovered = false
var shownCards = []
var lastLocations = []
var lastIndexes = []

var isClickable = false
var clicked = []
var maxClick

var globalChoice

var onlineCheck = false
signal unlockOnline
var skipChecks = 0

var responseInt = -1

#signal finishCustom

func _input(event):
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.is_pressed() and isClickable:
		var c = $"../CardManager".findCard()
		if c in clicked:
			clicked.erase(c)
			c.get_node("Highlight").visible = false
		elif c and (clicked.size() < maxClick or maxClick == 0) and c in shownCards:
			clicked.append(c)
			c.get_node("Highlight").visible = true

func _ready():
	get_node("Drapes").color = Color(0.0, 0.0, 0.0, TRANSPARENCY)
	get_node("DiscardButton").add_theme_font_size_override("font_size", 50)
	disappear()

# Sends server info to make sure all players finish black screen events before proceeding
func toggleLockCheck(r=null):
	if $"../..".playerCount > 1:
		if r != null:
			onlineCheck = r
		elif onlineCheck:
			onlineCheck = false
		else:
			onlineCheck = true

func addLockSkip(num=1):
	skipChecks += num

func lock():
	if !onlineCheck:
		onlineCheck = true
		await showCards([], false)
		await stopShowCards()
		onlineCheck = false

func unlock():
	emit_signal("unlockOnline")

# Make black screen appear, potentially with text
func appear(displayText=null):
	if $"../CardManager".isHovering:
		$"../CardManager".isHovering = false
		$"../CardManager".cardHovering = false
		$"../PlayerHand".updateHandPositions(true)
		#await get_tree().create_timer(1).timeout
	if displayText:
		$DisplayLabel.text = displayText
	position = Vector2(0, 0)
	isCovered = true

# Make black screen disappear
func disappear():
	$DisplayLabel.text = ""
	position = Vector2(2000, 2000)
	isCovered = false

# Displays a list of cards in the black screen, along with display text with the cards
func showCards(cards, clickable=false, displayText=null):
	await appear(displayText)
	var currX = START_LOC.x
	var currY = START_LOC.y
	
	if clickable:
		isClickable = true
	if $"../..".playerCount > 1 and (clickable or inCustom) and onlineCheck:
		$"../..".socket.send_text("BlackscreenLock")
	
	for i in cards:
		
		lastLocations.append(i.position)
		lastIndexes.append(i.z_index)
		if i.isMoving:
			await i.moveTween.finished
		i.position = Vector2(currX, currY)
		i.z_index = 21
		
		shownCards.append(i)
		if shownCards.size() % MAX_ROW == 0:
			currY += Y_INCR
			currX = START_LOC.x
		else:
			currX += X_INCR
	#print(lastLocations)

func stopShowCards(ignoreClickedCards=true):
	if $"../CardManager".cardZoomed:
		$"../CardManager".unzoomCard()
	for i in range(shownCards.size()):
		if shownCards[i] in clicked:
			shownCards[i].get_node("Highlight").visible = false
		if (!shownCards[i] in clicked or !ignoreClickedCards) or shownCards[i].identifier == "Mastermind":
			shownCards[i].position = lastLocations[i]
		shownCards[i].z_index = lastIndexes[i]
		
	if onlineCheck:
		if skipChecks > 0:
			skipChecks -= 1
		else:
			$"../..".socket.send_text("BlackscreenUnlock")
			print("Unlocked")
			await unlockOnline

	isClickable = false
	shownCards.clear()
	lastLocations.clear()
	lastIndexes.clear()
	clicked.clear()
	disappear()






# Bug if played card is played where a choice may be
# Choose a number of cards to discard form hand. Exclude means ignore the card that was played to trigger this event
func chooseCardDiscard(minDisc, maxDisc, exclude=true, displayText=null):
	var hand = $"../PlayerHand".playerHand.duplicate(true)
	if exclude:
		hand.erase($"../PlayerHand".cardBeingPlayed)
	maxClick = maxDisc
	if hand.size() == 0:
		return false

	await showCards(hand, true, displayText)
	get_node("DiscardButton").position = BUTTON_LOCATION
	var valid = false
	while !valid:
		await get_node("DiscardButton").pressed
		if clicked.size() >= minDisc:
			valid = true

	get_node("DiscardButton").position = Vector2(1000, -200)
	#print(clicked)
	
	for i in clicked:
		await $"../PlayerHand".discardCard(i)
		i.position = Vector2(-500, -500)

	stopShowCards()
	
	
	$"../PlayerHand".updateHandPositions(true)
	return true

# possible locations: "hand", "discard", "Played"
# Filter is a function used to determine what cards are elligible to be KOd
func chooseCardKO(minKO, maxKO, locations, filter=null, displayText=null):
	var hand = $"../PlayerHand".playerHand
	
	var stack = []

	for i in locations:
		if i == "hand":
			stack.append_array(hand)
		if i == "discard":
			stack.append_array($"../PlayerHand".deck.discard)
		if i == "played":
			stack.append_array($"../PlayerHand".played)
	

	if filter:

		var newStack = []
		for i in stack:
			if filter.call(i):
				newStack.append(i)
		stack = newStack
	maxClick = maxKO
	if stack.size() == 0:
		return false
	
	if stack.size() < minKO:
		minKO = stack.size()
	
	await showCards(stack, true, displayText)
	get_node("KOButton").position = BUTTON_LOCATION
	var valid = false
	while !valid:
		await get_node("KOButton").pressed
		if clicked.size() >= minKO:
			valid = true

	get_node("KOButton").position = Vector2(1000, -200)
	#print(clicked)
	
	for i in clicked:
		
		$"../KODeck".addCards(i)
		#print("Adding ", i, " To KO")
		if i in hand:
			#print("Removing hand wound")
			$"../PlayerHand".deleteCard(i)
			await $"../PlayerHand".updateHandPositions()
			#i.position = Vector2(-500, -500)
		if i in $"../PlayerHand".deck.discard:
			#print("Removing deck wound")
			$"../PlayerHand".deck.discard.erase(i)
			#i.position = Vector2(-500, -500)
			$"../PlayerHand".updateDiscardCount($"../PlayerHand".deck.discard.size())
		#if i in $"../PlayerHand".played:
			#$"../PlayerHand".played.erase(i)
		i.position = Vector2(-500, -500)
		

	
	var c = clicked.size()
	stopShowCards()
	$"../PlayerHand".updateHandPositions()
	if c == 0:
		return false
	
	return true

# Choose the order of the top n cards in your deck
func orderTopDeck(num):
	var hand = $"../PlayerHand"
	#print("num is ", num)
	await showCards(hand.deck.getTop(num), true, "Choose order to put back on deck (First selection will be on top)")
	maxClick = num
	
	get_node("OrderButton").position = BUTTON_LOCATION
	
	var valid = false
	while !valid:
		await get_node("OrderButton").pressed
		if clicked.size() == num:
			valid = true

	get_node("OrderButton").position = Vector2(1000, -200)

	for i in range(clicked.size()):
		hand.deck.cards[i] = clicked[i]
		clicked[i].position = Vector2(2500, 0)
	stopShowCards()
	return true

# Ko cards from deck
# Not really sure why this is seperate from the other KO function
func KOFromDeck(minKO, maxKO, number, displayText=null):
	maxClick = maxKO
	var deck = $"../PlayerHand".deck
	
	var stack = deck.getTop(number)
	
	if stack == null:
		return false

	await showCards(stack, true, displayText)
	get_node("KOButton").position = BUTTON_LOCATION
	var valid = false
	while !valid:
		await get_node("KOButton").pressed
		if clicked.size() >= minKO:
			valid = true

	get_node("KOButton").position = Vector2(1000, -200)
	
	for i in clicked:
		
		$"../KODeck".addCards(i)
		i.position = Vector2(-5, -500)
		deck.cards.erase(i)
	deck.updateDrawCount()

	stopShowCards()

	if clicked.size() == 0:
		return false
	
	return true

# Choose some number of cards to discard from deck. Number is how many cards off the top
func discardFromDeck(minDisc, maxDisc, number):
	maxClick = maxDisc
	var deck = $"../PlayerHand".deck
	
	var stack = deck.getTop(number)
	
	if stack == null:
		return false

	await showCards(stack, true)
	get_node("DiscardButton").position = BUTTON_LOCATION
	var valid = false
	while !valid:
		await get_node("DiscardButton").pressed
		if clicked.size() >= minDisc:
			valid = true

	get_node("DiscardButton").position = Vector2(1000, -200)
	
	for i in clicked:
		
		deck.discard.append(i)
		deck.cards.erase(i)
		i.position = Vector2(-1130, 1224)
	deck.updateDrawCount()
	deck.updateDiscardCount()

	stopShowCards()

	if clicked.size() == 0:
		return false
	
	return true

func setResponseInt(i):
	responseInt = i
	$"../EffectManager".emitCustomSignalEnd()

# Basically a catchall for one-off black screen events. Show buttons and pass functions to apply if they are pressed
func customChoices(text : Array, funcs : Array, displayCard=null, displayText=null, intResponses=false):
	inCustom = true
	if not intResponses and text.size() != funcs.size():
		push_error("fucked up custom choices")
		return
	if intResponses:
		funcs = []
		for i in range(text.size()):
			funcs.append(func(): setResponseInt(i))
	showCards([], false, displayText)
	#customButtons = []
	var c = 0
	var offset = 150
	for i in text:
		var b = $DiscardButton.duplicate()
		add_child(b)
		b.text = i
		customButtons.append(b)
		b.position = Vector2(BUTTON_LOCATION.x - 700, BUTTON_LOCATION.y + (c * offset))
		b.button_down.connect(funcs[c])
		c += 1
	var oldpos
	var oldscale
	var oldz
	var oldisz
	if displayCard:
		oldpos = displayCard.position
		oldscale = displayCard.scale
		oldz = displayCard.z_index
		oldisz = displayCard.isZoomable
		displayCard.position = Vector2(1000 / 2.0, 1080 / 2.0)
		displayCard.scale = Vector2(1.5, 1.5)
		displayCard.z_index = 100
		displayCard.isZoomable = false
	#get_node("DiscardButton").position = BUTTON_LOCATION
	await $"../EffectManager".finishCustom
	
	if displayCard:
		displayCard.position = oldpos
		displayCard.scale = oldscale
		displayCard.z_index = oldz
		displayCard.isZoomable = oldisz
	deleteCustomButtons()
	stopShowCards()
	inCustom = false
	
	if responseInt != -1:
		var ret = responseInt
		responseInt = -1
		return ret

# Another catchall for weird choices of cards that dont fall in any of the usual categories.
# All or nothing means either 0 or max choices are only valid amounts, used for reveals mostly
func customCardChoices(minChoices, maxChoices, buttonText, cards, ignoreClickMoving=true, displayText=null, allOrNone=false):
	if cards.size() < maxChoices:
		maxChoices = cards.size()
	if minChoices > maxChoices:
		minChoices = maxChoices
	if maxChoices == 0:
		return null
	maxClick = maxChoices
	await showCards(cards, true, displayText)
	
	var button = $DiscardButton.duplicate()
	add_child(button)
	button.text = buttonText
	button.position = BUTTON_LOCATION
	var valid = false
	while !valid:
		await button.pressed
		if allOrNone:
			if clicked.size() == 0 or clicked.size() == maxClick:
				valid = true
		else:
			if clicked.size() >= minChoices:
				valid = true
	var c = clicked.duplicate(true)
	button.queue_free()
	stopShowCards(ignoreClickMoving)
	return c

# Shows a list of cards with custom buttons
func customChoicesWithCards(text : Array, funcs : Array, cards, displayText=null):
	inCustom = true
	if text.size() != funcs.size():
		push_error("fucked up custom choices")
		return
	await showCards(cards, false, displayText)
	#customButtons = []
	var c = 0
	var offset = 150
	for i in text:
		var b = $DiscardButton.duplicate()
		add_child(b)
		b.text = i
		customButtons.append(b)
		b.position = Vector2(BUTTON_LOCATION.x - 700, BUTTON_LOCATION.y + (c * offset))
		b.button_down.connect(funcs[c])
		c += 1
	#get_node("DiscardButton").position = BUTTON_LOCATION
	await $"../EffectManager".finishCustom
	
	deleteCustomButtons()
	stopShowCards()
	inCustom = false

func deleteCustomButtons():
	for i in customButtons:
		i.queue_free()
	customButtons.clear()

# Standard func for KOing from HQ
func KOfromHQ(filter, displayText=null):
	maxClick = 1
	var stack = $"../HQ".hq
	if filter:
		var newStack = []
		for i in stack:
			if filter.call(i):
				newStack.append(i)
		stack = newStack
	await showCards(stack, true, displayText)
	get_node("KOButton").position = BUTTON_LOCATION
	var valid = false
	while !valid:
		await get_node("KOButton").pressed
		if clicked.size() == 1:
			valid = true

	get_node("KOButton").position = Vector2(1000, -200)
	#var ind = $"../HQ".hq.find(clicked[0])
	$"../HQ".KOhero(clicked[0])
	
	
	stopShowCards()
	return true

# Used when you get to choose allocation of attack/recruit points
func attackRecruitSplit(cost):
	appear()
	$Sliders.setup(cost, $"../Resources".attack, $"../Resources".recruit)
	var r = await $Sliders.sliderFinished
	disappear()
	return r

# Choosing a player name from list
func choosePlayerName(excludeSelf, optional, displayText=null):
	assert(optional != null)
	var buttons = []
	var text = []
	for i in $"../..".playerList:
		if excludeSelf and i == $"../..".username:
			continue
		text.append(i)
		var newf = func():
			globalChoice = i
			$"../EffectManager".emitCustomSignalEnd()
		buttons.append(newf)
	await customChoices(text, buttons, null, displayText)
	var c = globalChoice
	globalChoice = null
	return c

func revealFromDeck(cards):
	await customChoicesWithCards(["Confirm"], [$"../EffectManager".emitCustomSignalEnd], cards, "Revealed Card" if cards.size() == 1 else "Revealed Cards")

# Choice is either no cards or exactly rnum cards
func revealCards(rnum, displayText, filterFunc=null):
	var cards = $"../PlayerHand".playerHand + $"../PlayerHand".played
	var list = null
	if filterFunc:
		var newList = []
		for i in cards:
			if filterFunc.call(i):
				newList.append(i)
		list = newList
	else:
		list = cards.duplicate()
	var c = await customCardChoices(0, rnum, "Reveal", list, false, displayText, true)
	if c == null:
		await customChoices(["Confirm"], [$"../EffectManager".emitCustomSignalEnd], null, "No cards available to reveal")
	elif c.size() > 0:
		print('Revealed ', c)
		return true
	print('Nothing revealed')
	return false

func endGameScreen(text):
	appear()
	var l = get_node("Info").duplicate()
	add_child(l)
	l.position = Vector2(1000, 500)
	l.text = text

func showInfoPanel():
	var l = get_node("Info")
	var schemeText = str("Scheme: ", $"../..".scheme.sName, "\n")
	var mastermindText = str("Mastermind: ", $"../..".mastermind.mName, "\n")
	
	var heroText = "Heros: "
	for i in $"../..".heros:
		if $"../..".heros[0] == i:
			heroText = str(heroText, GameData.BASE_HEROS[i][0].heroName)
		else:
			heroText = str(heroText, ", ", GameData.BASE_HEROS[i][0].heroName)
	heroText = str(heroText, "\n")
	
	var villainText = "Villains: "
	for i in $"../..".villains:
		if "team" in i.keys():
			villainText = str(villainText, i.name)
		else:
			villainText = str(villainText, i.keys()[0].team)
		if i != $"../..".villains[-1]:
			villainText = str(villainText, ", ")
	villainText = str(villainText, "\n")
	
	await appear()
	l.position = Vector2(1000, 500)
	l.text = str(schemeText, mastermindText, heroText, villainText, "Player Count: ", $"../..".playerCount)

func stopShowInfoPanel():
	var l = get_node("Info")
	l.position = Vector2(1225, 2025)
	await disappear()

func showControls():
	var l = get_node("Info")
	l.text = "A = Autoplay\nD = view Discard pile\nE = End turn\nI = game Info\nK = view Ko pile\nP = view Played cards\nS = view eScape pile\nT = view Tactics left\nV = view Victory pile\nSpace or Middle Mouse = Zoom in on card"
	await appear()
	l.position = Vector2(1000, 500)

func stopShowControls():
	var l = get_node("Info")
	l.position = Vector2(1225, 2026)
	await disappear()
