"Scores (S5.2): music on one staff, after Mockingbird, the music editor
John Maxwell and Severo Ornstein made at PARC, in Mesa (1983). A
StarScore is a melody: notes and rests one after another, each a pitch
(a MIDI key number; nil for a rest) and a value, a Fraction of a whole
note, so that a dotted quarter is 3/8 and the notes' times are exact.
Its sheet chooses the clef, the key, the meter and the tempo; the key
decides how each pitch is spelled (C sharp or D flat), and the bars
which accidentals are shown.

Its window has the values on the left, as a painting has its tools: the
red button on a note selects it, and dragged up or down moves it;
elsewhere on the staff it puts a note of the value chosen at that
pitch, after the note to the left. The arrows go from note to note and move the one selected a
step up or down, # and - a half step; 1 to 5 choose the value, . the
dot, r a rest, Backspace or DELETE takes the selected note away. Play
plays it, from the note selected; STOP stops it. COPY it to a document
and it is a frame in the text; to the printer, and it prints.

Our own symbols throughout: the clefs, notes, rests and accidentals are
drawn below as rows of pixels."!

StarObject subclass: #StarScore
	instanceVariableNames: 'items clef keyName meter tempo entryValue dotted selection undoState player performance rollSelection showsRoll grid'
	classVariableNames: 'Glyphs'
	poolDictionaries: ''
	category: 'Star-Score'!

Object subclass: #StarScoreNote
	instanceVariableNames: 'pitch value dotted tied'
	classVariableNames: ''
	poolDictionaries: ''
	category: 'Star-Score'!

Object subclass: #StarScoreSpot
	instanceVariableNames: 'index system x width accidental barAfter'
	classVariableNames: ''
	poolDictionaries: ''
	category: 'Star-Score'!

View subclass: #StarScoreView
	instanceVariableNames: 'top'
	classVariableNames: ''
	poolDictionaries: ''
	category: 'Star-Score'!

Controller subclass: #StarScoreController
	instanceVariableNames: ''
	classVariableNames: ''
	poolDictionaries: ''
	category: 'Star-Score'!

!StarScoreNote class methodsFor: 'instance creation'!
pitch: anInteger value: aFraction
	^self new setPitch: anInteger value: aFraction dotted: false!
pitch: anInteger value: aFraction dotted: aBoolean
	^self new setPitch: anInteger value: aFraction dotted: aBoolean!
restOf: aFraction
	^self new setPitch: nil value: aFraction dotted: false! !

!StarScoreNote methodsFor: 'accessing'!
pitch
	"A MIDI key number, or nil for a rest."
	^pitch!
pitch: anInteger
	pitch := anInteger!
value
	"Its value without the dot: 1, 1/2, 1/4, 1/8 or 1/16 of a whole note."
	^value!
value: aFraction
	value := aFraction!
dotted
	^dotted == true!
dotted: aBoolean
	dotted := aBoolean!
duration
	"How long it lasts, as a Fraction of a whole note."
	self dotted ifTrue: [^value * 3 / 2].
	^value!
isRest
	^pitch == nil!
tied
	"Whether it is tied to the next: heard as one note with it, if the
	next is of the same pitch."
	^tied == true!
tied: aBoolean
	tied := aBoolean! !

!StarScoreNote methodsFor: 'copying'!
duplicate
	^(StarScoreNote pitch: pitch value: value dotted: self dotted) tied: self tied; yourself! !

!StarScoreNote methodsFor: 'printing'!
printOn: aStream
	pitch == nil
		ifTrue: [aStream nextPutAll: 'a rest']
		ifFalse: [aStream nextPutAll: 'a note '; print: pitch].
	aStream nextPutAll: ' of '; print: self duration.
	self tied ifTrue: [aStream nextPutAll: ' tied']! !

!StarScoreNote methodsFor: 'private'!
setPitch: p value: v dotted: d
	pitch := p.
	value := v.
	dotted := d! !

!StarScoreSpot methodsFor: 'accessing'!
index
	^index!
system
	^system!
x
	^x!
width
	^width!
accidental
	"nil, or -1, 0 or 1: a flat, a natural or a sharp before the note."
	^accidental!
barAfter
	^barAfter == true!
barAfter: aBoolean
	barAfter := aBoolean! !

!StarScoreSpot methodsFor: 'private'!
index: i system: s x: anX width: w accidental: a
	index := i.
	system := s.
	x := anX.
	width := w.
	accidental := a! !

!StarScore class methodsFor: 'choices'!
valueNames
	^#('Whole' 'Half' 'Quarter' 'Eighth' 'Sixteenth')!
valueOf: aString
	^1 / (#(1 2 4 8 16) at: (self valueNames indexOf: aString))!
nameOfValue: aFraction
	^self valueNames at: (#(1 2 4 8 16) indexOf: 1 / aFraction)!
keyNames
	^#('C major' 'G major' 'D major' 'A major' 'F major' 'B flat major' 'E flat major')!
keyFifths
	"Sharps (more than 0) or flats (less) of each key, in keyNames' order."
	^#(0 1 2 3 -1 -2 -3)!
meters
	^#('4/4' '3/4' '2/4' '6/8')!
tempos
	^#('60' '90' '120' '160')!
naturals
	"The pitch classes of C D E F G A B."
	^#(0 2 4 5 7 9 11)!
sharpOrder
	"The letters (C is 0) of the sharps of a key signature, in order: F C G D A E B."
	^#(3 0 4 1 5 2 6)!
flatOrder
	"B E A D G C F."
	^#(6 2 5 1 4 0 3)! !

!StarScore class methodsFor: 'glyphs'!
glyph: aSymbol
	"A symbol's Form, made from its rows of pixels the first time."
	| rows f |
	Glyphs == nil ifTrue: [Glyphs := Dictionary new].
	^Glyphs at: aSymbol ifAbsent: [
		rows := self perform: aSymbol.
		f := Form width: (rows at: 1) size height: rows size.
		f fillWhite.
		rows doWithIndex: [:row :y |
			1 to: row size do: [:x |
				(row at: x) = $# ifTrue: [f fill: ((x - 1) @ (y - 1) extent: 1 @ 1) mask: Form black]]].
		Glyphs at: aSymbol put: f.
		f]!
anchorOf: aSymbol
	"The point of a glyph that is put at the place it is drawn: for a
	clef the staff's top line, for a head or an accidental its middle."
	aSymbol == #treble ifTrue: [^0 @ 12].
	aSymbol == #bass ifTrue: [^0 @ 1].
	aSymbol == #sharp ifTrue: [^0 @ 5].
	aSymbol == #flat ifTrue: [^0 @ 8].
	aSymbol == #natural ifTrue: [^0 @ 6].
	aSymbol == #flagDown ifTrue: [^0 @ 9].
	aSymbol == #quarterRest ifTrue: [^0 @ 8].
	aSymbol == #eighthRest ifTrue: [^0 @ 4].
	aSymbol == #sixteenthRest ifTrue: [^0 @ 6].
	(#(#head #halfHead #wholeHead) includes: aSymbol) ifTrue: [^0 @ 3].
	^0 @ 0!
draw: aSymbol on: aForm at: aPoint
	(self glyph: aSymbol) displayOn: aForm at: aPoint - (self anchorOf: aSymbol) rule: Form paint!
treble
	^#('...............' '.......##......' '......##.#.....' '......#..#.....' '......#..#.....' '......#..##....' '......#..##....' '......#..##....' '......#..##....' '......#..##....' '......#..##....' '......#..##....' '......##.##....' '.......#.#.....' '.......###.....' '.......###.....' '.......###.....' '.......###.....' '.......##......' '......###......' '......###......' '.....####......' '.....####......' '....#####......' '...####.#......' '...###..#......' '..####..#......' '..###...#......' '.####...#......' '.###....#......' '.###....###....' '.###...#####...' '###...###..##..' '###...###..##..' '###...#.#...##.' '###...#.#...##.' '###...###...##.' '.###..####..##.' '.###....##..##.' '.###....##..#..' '..###...##.##..' '...####.####...' '....#######....' '.........#.....' '.........#.....' '.........#.....' '.........#.....' '....#....#.....' '...###...#.....' '...###..##.....' '...##...#......' '....#####......' '...............' '...............')!
bass
	^#('..................' '......###.........' '....#######.......' '...##....###......' '..##......##......' '..##......###..##.' '.###.......##.....' '.###.......##.....' '.####......##.....' '.####......##.....' '..##.......##.....' '..........###.....' '..........###..##.' '..........###.....' '.........###......' '.........###......' '........###.......' '.......####.......' '.......###........' '......###.........' '.....###..........' '...####...........' '..###.............' '.###..............' '..................' '..................')!
head
	^#('...####..' '.#######.' '#########' '#########' '#########' '.#######.' '..####...')!
halfHead
	^#('...####..' '.###..##.' '##.....##' '#.......#' '##.....##' '.##..###.' '..####...')!
wholeHead
	^#('...#####...' '.###...###.' '###.....###' '##.......##' '###.....###' '.###...###.' '...#####...')!
sharp
	^#('..#..#.' '..#..#.' '..#..##' '..####.' '####.#.' '..#..#.' '..#..##' '..####.' '####.#.' '..#..#.' '..#..#.')!
flat
	^#('#.....' '#.....' '#.....' '#.....' '#.....' '#.###.' '##..##' '#...##' '#..##.' '#.##..' '##....' '#.....')!
natural
	^#('#....' '#....' '#....' '#..##' '####.' '#...#' '#...#' '#..##' '####.' '....#' '....#' '....#')!
flagUp
	^#('#.....' '##....' '.##...' '..##..' '...##.' '....##' '....##' '...##.' '...#..' '..#...')!
flagDown
	^self flagUp reversed!
wholeRest
	^#('#########' '#########' '#########' '#########')!
halfRest
	^self wholeRest!
quarterRest
	^#('.#.....' '..#....' '..##...' '...##..' '...###.' '..###..' '.###...' '.##....' '..##...' '...##..' '...###.' '..##...' '.##....' '.##....' '..##...' '...#...')!
eighthRest
	^#('.##...#' '####..#' '.##..##' '...###.' '....#..' '...##..' '...#...' '..##...' '..#....' '.##....')!
sixteenthRest
	^#('..##...#' '.####..#' '..##..##' '....###.' '.##..#..' '####.#..' '.##.##..' '...###..' '....#...' '...##...' '...#....' '..##....' '..#.....' '.##.....')! !

!StarScore class methodsFor: 'layout'!
systemHeight
	"A staff and the room above and below it for ledger lines."
	^88!
staffTop: aSystem
	^aSystem - 1 * self systemHeight + 8 + 28!
staffBottom: aSystem
	^(self staffTop: aSystem) + 32!
y: aPosition system: aSystem
	"The y of a staff position: 0 is the bottom line, 1 the space above
	it, 8 the top line."
	^(self staffBottom: aSystem) - (aPosition * 4)!
systemAt: y
	^(y - 8 // self systemHeight + 1) max: 1!
positionAt: y system: aSystem
	^(((self staffBottom: aSystem) - y + 2) // 4 max: -6) min: 16! !

!StarScore methodsFor: 'accessing'!
items
	items == nil ifTrue: [items := #()].
	^items!
items: aCollection
	items := aCollection asArray.
	selection := 0.
	self changed: #score!
clef
	clef == nil ifTrue: [^'Treble'].
	^clef!
clef: aString
	clef := aString.
	self changed: #score!
keyName
	keyName == nil ifTrue: [^'C major'].
	^keyName!
keyName: aString
	keyName := aString.
	self changed: #score!
meter
	meter == nil ifTrue: [^'4/4'].
	^meter!
meter: aString
	meter := aString.
	self changed: #score!
tempo
	"Quarter notes a minute, as a String: one of StarScore tempos."
	tempo == nil ifTrue: [^'120'].
	^tempo!
tempo: aString
	tempo := aString!
entryValue
	"The value a new note has: one of StarScore valueNames."
	entryValue == nil ifTrue: [^'Quarter'].
	^entryValue!
entryValue: aString
	entryValue := aString.
	self changed: #palette!
dotted
	^dotted == true!
dotted: aBoolean
	dotted := aBoolean.
	self changed: #palette!
selection
	"The index of the note selected, or 0."
	selection == nil ifTrue: [^0].
	^selection!
select: anIndex
	selection := (anIndex max: 0) min: self items size.
	self changed: #score!
selectedItem
	self selection = 0 ifTrue: [^nil].
	^self items at: self selection!
iconKind
	^#Score!
kindName
	^'score'!
lengthString
	| bars |
	bars := self totalDuration / self measureLength.
	^self items size printString , ' notes and rests, ' ,
		(bars truncated = bars ifTrue: [bars printString] ifFalse: [bars truncated printString , ' and a part']) ,
		(bars = 1 ifTrue: [' bar'] ifFalse: [' bars'])! !

!StarScore methodsFor: 'properties'!
properties
	| keys rows |
	keys := StarScore keyNames.
	rows := Array new: 9.
	rows at: 1 put: #('Name' #name #text).
	rows at: 2 put: #('Kind' #kindName #info).
	rows at: 3 put: (Array with: 'Clef' with: #clef with: #choice with: #('Treble' 'Bass')).
	rows at: 4 put: (Array with: 'Key' with: #keyName with: #choice with: (keys copyFrom: 1 to: 4)).
	rows at: 5 put: (Array with: '' with: #keyName with: #choice with: (keys copyFrom: 5 to: 7)).
	rows at: 6 put: (Array with: 'Meter' with: #meter with: #choice with: StarScore meters).
	rows at: 7 put: (Array with: 'Tempo' with: #tempo with: #choice with: StarScore tempos).
	rows at: 8 put: (Array with: 'Grid' with: #grid with: #choice with: StarScore grids).
	rows at: 9 put: #('Length' #lengthString #info).
	^rows! !

!StarScore methodsFor: 'music'!
fifths
	^StarScore keyFifths at: (StarScore keyNames indexOf: self keyName)!
measureLength
	"A bar, as a Fraction of a whole note: 4/4 is 1, 6/8 is 3/4."
	| i |
	i := StarScore meters indexOf: self meter.
	^(#(4 3 2 6) at: i) / (#(4 4 4 8) at: i)!
beatsPerMinute
	^#(60 90 120 160) at: (StarScore tempos indexOf: self tempo)!
wholeMilliseconds
	"How long a whole note lasts: four beats of a quarter note."
	^240000 // self beatsPerMinute!
totalDuration
	^self items inject: 0 into: [:sum :n | sum + n duration]!
starts
	"When each item begins, as a Fraction of a whole note from the start."
	| t out |
	t := 0.
	out := Array new: self items size.
	self items doWithIndex: [:n :i | out at: i put: t. t := t + n duration].
	^out!
bottomStep
	"The diatonic step (an octave is 7, C is 0) of the staff's bottom line:
	E4 in the treble clef, G2 in the bass."
	self clef = 'Bass' ifTrue: [^18].
	^30!
keyAlteration: aLetter
	"What the key signature does to a letter (C is 0): 1 sharp, -1 flat, 0."
	| f |
	f := self fifths.
	f > 0 ifTrue: [((StarScore sharpOrder copyFrom: 1 to: f) includes: aLetter) ifTrue: [^1]].
	f < 0 ifTrue: [((StarScore flatOrder copyFrom: 1 to: f negated) includes: aLetter) ifTrue: [^-1]].
	^0!
spell: aPitch
	"The pitch as written in the key: its diatonic step and its
	alteration (-1, 0 or 1). Sharp keys spell with sharps, flat keys with
	flats, and C major has C#, Eb, F#, G# and Bb."
	| pc letters letter |
	pc := aPitch \\ 12.
	letters := self fifths > 0
		ifTrue: [#(0 0 1 1 2 3 3 4 4 5 5 6)]
		ifFalse: [self fifths < 0
			ifTrue: [#(0 1 1 2 2 3 4 4 5 5 6 6)]
			ifFalse: [#(0 0 1 2 2 3 3 4 4 5 6 6)]].
	letter := letters at: pc + 1.
	^Array
		with: aPitch // 12 - 1 * 7 + letter
		with: pc - (StarScore naturals at: letter + 1)!
positionOf: aPitch
	"Where the pitch is on the staff: 0 the bottom line."
	^(self spell: aPitch) first - self bottomStep!
pitchAt: aPosition
	"The pitch at a place on the staff, as the key signature has it."
	| step letter |
	step := self bottomStep + aPosition.
	letter := step \\ 7.
	^step // 7 + 1 * 12 + (StarScore naturals at: letter + 1) + (self keyAlteration: letter)!
accidentalOf: anItem in: aDictionary
	"The accidental the item needs, in a bar where aDictionary has the
	alterations shown so far, by step; nil if none. It is remembered."
	| s step alt shown |
	anItem isRest ifTrue: [^nil].
	s := self spell: anItem pitch.
	step := s first.
	alt := s last.
	shown := aDictionary at: step ifAbsent: [self keyAlteration: step \\ 7].
	alt = shown ifTrue: [^nil].
	aDictionary at: step put: alt.
	^alt! !

!StarScore methodsFor: 'editing'!
undo
	"The items as they were before the last change; again, as they were
	after. Answers whether there was a change to take back."
	| now |
	undoState == nil ifTrue: [^false].
	now := Array with: self items with: self selection with: self performance with: self rollSelection.
	items := undoState at: 1.
	selection := undoState at: 2.
	performance := undoState at: 3.
	rollSelection := undoState at: 4.
	undoState := now.
	self changed: #score.
	^true!
remember
	"Before a change: the items and the performance as they were, for
	UNDO. (A performance's Notes are not changed, but replaced.)"
	undoState := Array
		with: (self items collect: [:n | n duplicate]) with: self selection
		with: self performance with: self rollSelection!
newItem: aPitch
	^StarScoreNote pitch: aPitch value: (StarScore valueOf: self entryValue) dotted: self dotted!
insert: anItem
	"After the selection, or at the end if nothing is selected; the new
	item is selected."
	| i |
	self remember.
	i := self selection = 0 ifTrue: [self items size] ifFalse: [self selection].
	items := (self items copyFrom: 1 to: i) , (Array with: anItem) , (self items copyFrom: i + 1 to: self items size).
	selection := i + 1.
	self changed: #score!
insertNoteAt: aPosition
	| p |
	p := self pitchAt: aPosition.
	self insert: (self newItem: p).
	self sound: p!
insertRest
	self insert: (self newItem: nil)!
deleteSelection
	| i |
	i := self selection.
	i = 0 ifTrue: [^false].
	self remember.
	items := (self items copyFrom: 1 to: i - 1) , (self items copyFrom: i + 1 to: self items size).
	selection := i - 1.
	self changed: #score.
	^true!
moveSelectionTo: aPosition
	"The note selected, to another place on the staff."
	| n p |
	n := self selectedItem.
	(n == nil or: [n isRest]) ifTrue: [^self].
	p := self pitchAt: aPosition.
	p = n pitch ifTrue: [^self].
	n pitch: p.
	self changed: #score.
	self sound: p!
stepSelection: steps
	"Up or down by steps of the staff."
	| n |
	n := self selectedItem.
	(n == nil or: [n isRest]) ifTrue: [^self].
	self remember.
	self moveSelectionTo: (self positionOf: n pitch) + steps!
raiseSelection: halfSteps
	"Up or down by half steps: a sharp, a flat, or one taken back."
	| n |
	n := self selectedItem.
	(n == nil or: [n isRest]) ifTrue: [^self].
	self remember.
	n pitch: (((n pitch + halfSteps) max: 21) min: 108).
	self changed: #score.
	self sound: n pitch!
chooseValue: aString
	"The value of new notes, and of the one selected."
	| n |
	self entryValue: aString.
	n := self selectedItem.
	n == nil ifTrue: [^self].
	self remember.
	n value: (StarScore valueOf: aString).
	self changed: #score!
toggleDot
	| n |
	self dotted: self dotted not.
	n := self selectedItem.
	n == nil ifTrue: [^self].
	self remember.
	n dotted: self dotted.
	self changed: #score!
sound: aPitch
	"The note, heard as it is put or moved."
	Sound play: aPitch for: 250! !

!StarScore methodsFor: 'playing'!
notes
	"The notes to play from the item selected, or from the beginning:
	Notes, in milliseconds, each a little shorter than its value, so that
	repeated notes are heard apart; notes tied, as one."
	| out starts first whole item begin length |
	out := OrderedCollection new.
	starts := self starts.
	first := self selection max: 1.
	whole := self wholeMilliseconds.
	begin := nil.
	first to: self items size do: [:i |
		item := self items at: i.
		item isRest ifFalse: [
			begin == nil ifTrue: [begin := starts at: i. length := 0].
			length := length + item duration.
			(item tied and: [i < self items size and: [(self items at: i + 1) pitch = item pitch]]) ifFalse: [
				out add: (Note
					pitch: item pitch
					start: ((begin - (starts at: first)) * whole) rounded
					length: ((length * whole) - (item duration * whole / 10)) rounded).
				begin := nil]]].
	^out asArray!
play
	self stopPlaying.
	player := NotePlayer new notes: self playingNotes.
	player play!
stopPlaying
	player == nil ifFalse: [player stop].
	player := nil!
isPlaying
	^player notNil and: [player isPlaying]! !

!StarScore methodsFor: 'drawing'!
headerWidth: isFirst
	"Where the notes of a system begin: after the clef, the key signature
	and, on the first, the meter."
	^34 + (self fifths abs * 7) + (isFirst ifTrue: [22] ifFalse: [0]) + 6!
widthOf: anItem
	| w |
	w := #(40 30 22 18 16) at: (#(1 2 4 8 16) indexOf: 1 / anItem value).
	anItem dotted ifTrue: [w := w + 6].
	^w!
layoutWidth: w
	"Where each item goes, at a width: StarScoreSpots, in systems that
	break where the next item does not fit; a bar line after each bar."
	| spots system x pos state spot width acc |
	spots := OrderedCollection new.
	system := 1.
	x := self headerWidth: true.
	pos := 0.
	state := Dictionary new.
	self items doWithIndex: [:item :i |
		acc := self accidentalOf: item in: state.
		width := (self widthOf: item) + (acc == nil ifTrue: [0] ifFalse: [9]).
		x + width > (w - 14) ifTrue: [
			system := system + 1.
			x := self headerWidth: false].
		spot := StarScoreSpot new index: i system: system x: x width: width accidental: acc.
		spots add: spot.
		x := x + width.
		pos := pos + item duration.
		pos >= self measureLength ifTrue: [
			pos := pos - self measureLength.
			state := Dictionary new.
			spot barAfter: true.
			x := x + 8]].
	^spots asArray!
systemsIn: spots
	spots isEmpty ifTrue: [^1].
	^spots last system!
formWidth: w selection: anIndex
	"The score drawn at a width, as many systems high as it needs, with
	the item at anIndex (0 for none) shown reversed."
	| spots systems f groups beamed |
	spots := self layoutWidth: w.
	systems := self systemsIn: spots.
	f := Form width: w height: systems * StarScore systemHeight + 8.
	f fillWhite.
	1 to: systems do: [:s | self drawSystem: s width: w on: f].
	groups := self beamGroupsIn: spots.
	beamed := Set new.
	groups do: [:g | g do: [:i | beamed add: i]].
	spots do: [:spot | self draw: spot on: f beamed: (beamed includes: spot index)].
	groups do: [:g | self drawBeam: (g collect: [:i | spots at: i]) on: f].
	self drawTiesIn: spots width: w on: f.
	spots isEmpty ifFalse: [self drawEnd: spots last on: f].
	(anIndex between: 1 and: spots size) ifTrue: [f reverse: (self boxOf: (spots at: anIndex))].
	^f!
boxOf: spot
	"Where the item selected is shown reversed: about its head, or for a
	rest the middle of the staff."
	| item y |
	item := self items at: spot index.
	y := item isRest
		ifTrue: [(StarScore staffTop: spot system) + 16]
		ifFalse: [StarScore y: (self positionOf: item pitch) system: spot system].
	^((spot x - 3) @ (y - 8)) extent: (spot width - 2) @ 17!
drawSystem: s width: w on: f
	"Five lines, the clef, the key signature, and on the first the meter."
	| top x font parts |
	top := StarScore staffTop: s.
	0 to: 4 do: [:k | f fill: (8 @ (top + (k * 8)) extent: (w - 16) @ 1) mask: Form black].
	f fill: (8 @ top extent: 1 @ 33) mask: Form black.
	StarScore draw: (self clef = 'Bass' ifTrue: [#bass] ifFalse: [#treble]) on: f at: 13 @ top.
	x := 34.
	(self fifths > 0
		ifTrue: [#(8 5 9 6 3 7 4) copyFrom: 1 to: self fifths]
		ifFalse: [#(4 7 3 6 2 5 1) copyFrom: 1 to: self fifths negated]) do: [:p |
			StarScore
				draw: (self fifths > 0 ifTrue: [#sharp] ifFalse: [#flat])
				on: f
				at: x @ (StarScore y: (self clef = 'Bass' ifTrue: [p - 2] ifFalse: [p]) system: s).
			x := x + 7].
	s = 1 ifFalse: [^self].
	font := StrikeFont emphasis: 5.
	parts := Array with: (self meter copyFrom: 1 to: (self meter indexOf: $/) - 1)
		with: (self meter copyFrom: (self meter indexOf: $/) + 1 to: self meter size).
	parts doWithIndex: [:digits :k |
		font displayString: digits on: f
			at: (x + 4 + (14 - (font widthOf: digits) // 2)) @ (top + (k - 1 * 16) - 1)
			clippingBox: f boundingBox rule: Form paint]!
draw: spot on: f beamed: isBeamed
	"An item: its accidental, ledger lines, head, dot, and its stem and
	flags, unless it is beamed (drawBeam:on: draws those)."
	| item x0 p y up stemX flags glyph |
	item := self items at: spot index.
	x0 := spot x + (spot accidental == nil ifTrue: [0] ifFalse: [9]).
	spot barAfter ifTrue: [
		f fill: ((spot x + spot width + 2) @ (StarScore staffTop: spot system) extent: 1 @ 33) mask: Form black].
	item isRest ifTrue: [^self drawRest: item at: x0 system: spot system on: f].
	p := self positionOf: item pitch.
	y := StarScore y: p system: spot system.
	spot accidental == nil ifFalse: [
		StarScore draw: (#(#flat #natural #sharp) at: spot accidental + 2) on: f at: spot x @ y].
	"ledger lines, below and above the staff"
	-2 to: p by: -2 do: [:q | f fill: ((x0 - 3) @ (StarScore y: q system: spot system) extent: 15 @ 1) mask: Form black].
	10 to: p by: 2 do: [:q | f fill: ((x0 - 3) @ (StarScore y: q system: spot system) extent: 15 @ 1) mask: Form black].
	glyph := item value = 1 ifTrue: [#wholeHead] ifFalse: [item value = (1 / 2) ifTrue: [#halfHead] ifFalse: [#head]].
	StarScore draw: glyph on: f at: x0 @ y.
	item dotted ifTrue: [
		f fill: ((x0 + (item value = 1 ifTrue: [13] ifFalse: [11])) @ (y - (p even ifTrue: [5] ifFalse: [1])) extent: 2 @ 2) mask: Form black].
	(item value = 1 or: [isBeamed]) ifTrue: [^self].
	up := p < 4.
	stemX := up ifTrue: [x0 + 8] ifFalse: [x0].
	up
		ifTrue: [f fill: (stemX @ (y - 26) extent: 1 @ 26) mask: Form black]
		ifFalse: [f fill: (stemX @ (y + 1) extent: 1 @ 26) mask: Form black].
	flags := item value = (1 / 8) ifTrue: [1] ifFalse: [item value = (1 / 16) ifTrue: [2] ifFalse: [0]].
	1 to: flags do: [:k |
		up
			ifTrue: [StarScore draw: #flagUp on: f at: stemX @ (y - 26 + (k - 1 * 6))]
			ifFalse: [StarScore draw: #flagDown on: f at: stemX @ (y + 26 - (k - 1 * 6))]]!
drawRest: item at: x0 system: s on: f
	| top middle i |
	top := StarScore staffTop: s.
	middle := top + 16.
	i := #(1 2 4 8 16) indexOf: 1 / item value.
	i = 1 ifTrue: [StarScore draw: #wholeRest on: f at: x0 @ (top + 8)].
	i = 2 ifTrue: [StarScore draw: #halfRest on: f at: x0 @ (middle - 4)].
	i > 2 ifTrue: [StarScore draw: (#(#quarterRest #eighthRest #sixteenthRest) at: i - 2) on: f at: x0 @ middle].
	item dotted ifTrue: [f fill: ((x0 + 10) @ (middle - 5) extent: 2 @ 2) mask: Form black]!
drawEnd: spot on: f
	"The double bar at the end: a thin line and a thick one."
	| x top |
	top := StarScore staffTop: spot system.
	x := spot x + spot width + 2.
	spot barAfter ifFalse: [f fill: (x @ top extent: 1 @ 33) mask: Form black].
	f fill: ((x + 3) @ top extent: 3 @ 33) mask: Form black! !

!StarScore methodsFor: 'windows'!
window
	| v |
	v := StarWindow on: self commands: #(('Play' #play:) ('Roll' #switchView:) ('Notate' #notate:) ('Export' #export:) ('Props' #props) ('Close' #close)).
	v addSubView: (StarScoreView new model: self; yourself).
	^v!
play: aController
	| from |
	self playingNotes isEmpty ifTrue: [^self desktop say: name , ' has no notes to play.'].
	self play.
	from := self showsRoll ifTrue: [self rollSelection] ifFalse: [self selection].
	self desktop say: 'Playing ' , name , (from > 1 ifTrue: [', from the note selected.'] ifFalse: ['.']) , ' STOP stops it.'! !

!StarScore methodsFor: 'commands in windows'!
starUndoIn: aController
	self undo ifFalse: [^self desktop say: 'There is nothing to undo in ' , name , '.'].
	self desktop say: 'Took back the last change to ' , name , '.'!
starDeleteIn: aController
	self deleteSelection ifFalse: [^self desktop say: 'Select a note in ' , name , ' to DELETE it.'].
	self desktop say: 'Took a note out of ' , name , '. UNDO brings it back.'!
starAgainIn: aController
	self desktop say: 'There is nothing to do again in a score.'! !

!StarScore methodsFor: 'copying'!
duplicate
	^(StarScore named: name)
		items: (self items collect: [:n | n duplicate]);
		clef: self clef; keyName: self keyName; meter: self meter; tempo: self tempo;
		performance: self performance; showRoll: self showsRoll; grid: self grid;
		yourself! !

!StarScore methodsFor: 'printing'!
isPicture
	^true!
pictureForm
	"The score as wide as a page's text, for a frame in a document."
	^self formWidth: 288 selection: 0!
asText
	| t |
	t := StarText fromString: 'x'.
	t replaceFrom: 1 to: 1 with: (StarText withFrame: (StarFrame on: self pictureForm)).
	t lookAt: 2 put: 16.
	^t! !

!StarScoreView methodsFor: 'accessing'!
defaultControllerClass
	^StarScoreController!
top
	top == nil ifTrue: [top := 0].
	^top!
scroll: pixels
	| h |
	h := model showsRoll ifTrue: [self rollForm height] ifFalse: [self scoreForm height].
	top := ((self top + pixels) min: (h - (frame height - 12) max: 0)) max: 0.
	self display! !

!StarScoreView methodsFor: 'layout'!
paletteNames
	^StarScore valueNames , #('Dot' 'Rest')!
paletteBox: i
	"The values, two to a row, at the left; the dot and the rest below."
	^((frame left + 4 + (i - 1 \\ 2 * 37)) @ (frame top + 4 + (i - 1 // 2 * 27))) extent: 36 @ 26!
paletteAt: aPoint
	1 to: self paletteNames size do: [:i | ((self paletteBox: i) containsPoint: aPoint) ifTrue: [^i]].
	^0!
scoreOrigin
	^(frame left + 84) @ (frame top + 2 - self top)!
scoreWidth
	^frame width - 86 max: 160!
scoreForm
	^model formWidth: self scoreWidth selection: model selection!
scorePoint: aPoint
	^aPoint - self scoreOrigin!
inScore: aPoint
	^aPoint x >= (frame left + 84) and: [self insideFrame containsPoint: aPoint]!
spotAt: aPoint
	"The item in whose column aPoint is, in the score's own coordinates,
	or nil."
	| s |
	s := StarScore systemAt: aPoint y.
	(model layoutWidth: self scoreWidth) do: [:spot |
		(spot system = s and: [aPoint x >= (spot x - 3) and: [aPoint x < (spot x - 3 + spot width)]]) ifTrue: [^spot]].
	^nil! !

!StarScoreView methodsFor: 'layout'!
indexBefore: aPoint
	"Where a note put at aPoint goes after: the last item of its system
	that begins left of it; before the system's first, the one before
	that; on an empty system, the last item."
	| s spots before first |
	s := StarScore systemAt: aPoint y.
	spots := model layoutWidth: self scoreWidth.
	before := nil.
	first := nil.
	spots do: [:spot |
		spot system = s ifTrue: [
			first == nil ifTrue: [first := spot].
			spot x - 3 <= aPoint x ifTrue: [before := spot]]].
	before == nil ifFalse: [^before index].
	first == nil ifFalse: [^first index - 1].
	^model items size! !

!StarScoreView methodsFor: 'displaying'!
displayView
	"The palette, then the score on white; or the piano roll."
	| box r f |
	model showsRoll ifTrue: [^self displayRoll].
	box := self insideFrame.
	Display fill: box mask: Form white.
	self displayPalette.
	f := self scoreForm.
	r := self scoreOrigin extent: f extent.
	(r intersects: box) ifTrue: [
		Display copy: (r intersect: box) from: (r intersect: box) origin - r origin in: f rule: Form store]!
displayPalette
	| r f |
	Display fill: ((frame left + 1) @ (frame top + 1) extent: 79 @ (frame height - 2)) mask: Form lightGray.
	Display fillBlack: ((frame left + 80) @ (frame top + 1) extent: 1 @ (frame height - 2)).
	self paletteNames doWithIndex: [:name :i |
		r := self paletteBox: i.
		Display fillWhite: r.
		f := self iconFor: name.
		f displayOn: Display at: r origin + (r extent - f extent // 2) rule: Form paint.
		Display border: r width: 1.
		((name = model entryValue) or: [name = 'Dot' and: [model dotted]]) ifTrue: [Display reverse: (r insetBy: 1)]]!
iconFor: aString
	"A value's note, as in the score, or the dot, or a quarter rest."
	| f item |
	f := Form width: 30 height: 22.
	f fillWhite.
	aString = 'Dot' ifTrue: [f fill: (13 @ 9 extent: 4 @ 4) mask: Form black. ^f].
	aString = 'Rest' ifTrue: [StarScore draw: #quarterRest on: f at: 12 @ 11. ^f].
	item := StarScoreNote pitch: 60 value: (StarScore valueOf: aString).
	StarScore draw: (item value = 1 ifTrue: [#wholeHead] ifFalse: [item value = (1 / 2) ifTrue: [#halfHead] ifFalse: [#head]]) on: f at: 8 @ 17.
	item value = 1 ifTrue: [^f].
	f fill: (16 @ 1 extent: 1 @ 16) mask: Form black.
	item value = (1 / 8) ifTrue: [StarScore draw: #flagUp on: f at: 16 @ 1].
	item value = (1 / 16) ifTrue: [StarScore draw: #flagUp on: f at: 16 @ 1. StarScore draw: #flagUp on: f at: 16 @ 6].
	^f! !

!StarScoreView methodsFor: 'updating'!
update: aParameter
	frame == nil ifTrue: [^self].
	(aParameter == #score or: [aParameter == #palette]) ifTrue: [self display]! !

!StarScoreController methodsFor: 'control'!
controlActivity
	| key |
	(Sensor anyButtonPressed and: [view topView controller starButton]) ifTrue: [^self].
	Sensor blueButtonPressed ifTrue: [^view topView controller blueButtonActivity].
	Sensor redButtonPressed ifTrue: [^self redButtonActivity].
	Sensor anyButtonPressed ifTrue: [^Sensor waitNoButton].
	key := Sensor keyboard.
	key == nil ifFalse: [self typed: key]!
redButtonActivity
	"In the palette, choose; on a note, select it and drag it up or down;
	elsewhere on the staff, put a new note there."
	| p i spot q s pos |
	model showsRoll ifTrue: [^self rollButtonActivity].
	p := Sensor mousePoint.
	view topView controller takeFocus.
	i := view paletteAt: p.
	i > 0 ifTrue: [self choose: (view paletteNames at: i). ^Sensor waitNoButton].
	(view inScore: p) ifFalse: [^Sensor waitNoButton].
	q := view scorePoint: p.
	s := StarScore systemAt: q y.
	spot := view spotAt: q.
	(spot notNil and: [(model boxOf: spot) containsPoint: q]) ifFalse: [
		model select: (view indexBefore: q).
		model insertNoteAt: (StarScore positionAt: q y system: s).
		^Sensor waitNoButton].
	model select: spot index.
	model selectedItem isRest ifTrue: [^Sensor waitNoButton].
	model remember.
	pos := StarScore positionAt: q y system: s.
	[Sensor redButtonPressed] whileTrue: [
		q := view scorePoint: Sensor mousePoint.
		(StarScore positionAt: q y system: spot system) = pos ifFalse: [
			pos := StarScore positionAt: q y system: spot system.
			model moveSelectionTo: pos].
		System yield]!
choose: aString
	aString = 'Dot' ifTrue: [^model toggleDot].
	aString = 'Rest' ifTrue: [^model insertRest].
	model chooseValue: aString!
typed: aCharacter
	| code c |
	code := aCharacter value.
	(code between: 128 and: 135) ifTrue: [^view topView controller starKey: code].
	view topView controller takeFocus.
	c := aCharacter.
	code = 17 ifTrue: [^view scroll: -20].
	code = 18 ifTrue: [^view scroll: 20].
	model showsRoll ifTrue: [^self rollTyped: aCharacter].
	code = 28 ifTrue: [^model select: model selection - 1].
	code = 29 ifTrue: [^model select: model selection + 1].
	code = 30 ifTrue: [^model stepSelection: 1].
	code = 31 ifTrue: [^model stepSelection: -1].
	(code = 8 or: [code = 127]) ifTrue: [^model starDeleteIn: view topView controller].
	c = $# ifTrue: [^model raiseSelection: 1].
	c = $- ifTrue: [^model raiseSelection: -1].
	c = $. ifTrue: [^model toggleDot].
	(c = $t or: [c = $T]) ifTrue: [^model toggleTie].
	(c = $r or: [c = $R]) ifTrue: [^model insertRest].
	code = 32 ifTrue: [model isPlaying ifTrue: [^model stopPlaying]. ^model play: view topView controller].
	(code between: 49 and: 53) ifTrue: [^model chooseValue: (StarScore valueNames at: code - 48)]! !

!StarObject methodsFor: 'printing'!
isPicture
	"Whether it goes into a document as a picture in a frame, and to the
	printer as one: paintings and scores."
	^false! !

!StarPainting methodsFor: 'printing'!
isPicture
	^true!
pictureForm
	^self copyOf: self form! !

!StarObject class methodsFor: 'icons'!
drawScore: pen
	"A sheet of music: a staff, and notes on it."
	pen defaultNib: 1.
	pen place: 6 @ 4; goto: 42 @ 4; goto: 42 @ 44; goto: 6 @ 44; goto: 6 @ 4.
	#(12 16 20 24 28) do: [:y | pen place: 9 @ y; goto: 39 @ y].
	#((14 26) (22 22) (30 18)) do: [:xy |
		pen destForm fill: (((xy at: 1) - 2) @ ((xy at: 2) - 1) extent: 5 @ 3) mask: Form black.
		pen place: ((xy at: 1) + 2) @ (xy at: 2); goto: ((xy at: 1) + 2) @ ((xy at: 2) - 11)].
	pen place: 32 @ 7; goto: 36 @ 11.
	#(34 38) do: [:y | pen place: 9 @ y; goto: 39 @ y]! !

!StarDesktop class methodsFor: 'instance creation'!
odeToJoy
	"A score to begin with: the tune of Beethoven's Ninth, its last
	movement, in C."
	| s q h |
	s := StarScore named: 'Ode to Joy'.
	q := 1 / 4.
	h := 1 / 2.
	s items: (#(64 64 65 67 67 65 64 62 60 60 62 64) collect: [:p | StarScoreNote pitch: p value: q]) ,
		(Array
			with: (StarScoreNote pitch: 64 value: q dotted: true)
			with: (StarScoreNote pitch: 62 value: 1 / 8)
			with: (StarScoreNote pitch: 62 value: h)).
	^s! !
