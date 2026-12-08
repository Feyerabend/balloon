"Scores (S5.2, S5.4b): music after Mockingbird, the music editor John
Maxwell and Severo Ornstein made at PARC, in Mesa (1983). A StarScore
has two voices, each its items one after another: a note, a chord or a
rest, each of pitches (MIDI key numbers; none for a rest) and a value,
a Fraction of a whole note, so that a dotted quarter is 3/8 and the
notes' times are exact. Its sheet chooses the clef (treble, bass, or
the piano's two staves), the key, the meter and the tempo; the key
decides how each pitch is spelled (C sharp or D flat), and the bars
which accidentals are shown. The voices are laid out together, in
columns of what begins at the same time, as Mockingbird's syncs: on
one staff the first voice's stems go up and the second's down; on the
piano's, the first is the upper staff and the second the lower.

Its window has the values on the left, as a painting has its tools, and
below them the voice written in. The red button on a note selects it,
and dragged up or down moves it, a chord all together; in the column
of the note selected it adds a note to it, a chord; elsewhere on the
staff it puts a note of the value chosen at that pitch, after the note
to the left. On the piano's staves, the staff clicked is the voice
written in. The arrows go from note to note and move the one selected a
step up or down, # and - a half step; 1 to 5 choose the value, . the
dot, r a rest, t a tie, v the other voice; Backspace or DELETE takes
the selected note away. Play plays both voices, from the note
selected; STOP stops it. COPY it to a document and it is a frame in the
text; to the printer, and it prints.

Our own symbols throughout: the clefs, notes, rests and accidentals are
drawn below as rows of pixels."!

StarObject subclass: #StarScore
	instanceVariableNames: 'voices voice clef keyName meter tempo entryValue dotted selection undoState player performance rollSelection showsRoll grid'
	classVariableNames: 'Glyphs'
	poolDictionaries: ''
	category: 'Star-Score'!

Object subclass: #StarScoreNote
	instanceVariableNames: 'pitch value dotted tied others'
	classVariableNames: ''
	poolDictionaries: ''
	category: 'Star-Score'!

Object subclass: #StarScoreSpot
	instanceVariableNames: 'index system x width accidental barAfter voice shift'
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
	^self new setPitch: nil value: aFraction dotted: false!
pitches: anArray value: aFraction dotted: aBoolean
	"A chord of the pitches (one, a note; nil, a rest)."
	| n |
	n := self new setPitch: nil value: aFraction dotted: aBoolean.
	anArray == nil ifFalse: [n pitches: anArray].
	^n! !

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
	tied := aBoolean!
pitches
	"Its pitches, lowest first: one for a note, more for a chord, none
	for a rest. pitch is the highest."
	pitch == nil ifTrue: [^#()].
	others == nil ifTrue: [^Array with: pitch].
	^(others copyWith: pitch) asSortedArray!
pitches: anArray
	| sorted |
	sorted := anArray asSortedArray.
	pitch := sorted last.
	others := sorted size > 1 ifTrue: [sorted copyFrom: 1 to: sorted size - 1] ifFalse: [nil]!
isChord
	^others notNil and: [others notEmpty]!
addPitch: aPitch
	(self pitches includes: aPitch) ifFalse: [self pitches: (self pitches copyWith: aPitch)]!
transpose: halfSteps
	"Up or down by half steps, every note of it."
	self pitches: (self pitches collect: [:p | ((p + halfSteps) max: 21) min: 108])! !

!StarScoreNote methodsFor: 'copying'!
duplicate
	^(StarScoreNote pitches: (pitch == nil ifTrue: [nil] ifFalse: [self pitches]) value: value dotted: self dotted)
		tied: self tied; yourself! !

!StarScoreNote methodsFor: 'printing'!
printOn: aStream
	pitch == nil
		ifTrue: [aStream nextPutAll: 'a rest']
		ifFalse: [self isChord
			ifTrue: [aStream nextPutAll: 'a chord '; print: self pitches]
			ifFalse: [aStream nextPutAll: 'a note '; print: pitch]].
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
	"nil, or -1, 0 or 1: a flat, a natural or a sharp before the note
	(the highest, in a chord)."
	accidental == nil ifTrue: [^nil].
	^accidental last!
accidentals
	"For each of the item's notes, lowest first, its accidental or nil;
	nil if there are none."
	^accidental!
voice
	^voice == nil ifTrue: [1] ifFalse: [voice]!
voice: k
	voice := k!
shift
	"How far right of x the heads are: past the accidentals of the column."
	^shift == nil ifTrue: [0] ifFalse: [shift]!
shift: n
	shift := n!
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
voices
	"The two voices: each its items, one after another. On one staff the
	second has its stems down; on the piano's two, it is the left hand's."
	voices == nil ifTrue: [voices := Array with: #() with: #()].
	^voices!
voice
	"The voice being written in: 1 or 2."
	voice == nil ifTrue: [^1].
	^voice!
voice: k
	k = self voice ifTrue: [^self].
	voice := k.
	selection := 0.
	self changed: #score; changed: #palette!
items
	"The items of the voice being written in."
	^self voices at: self voice!
items: aCollection
	self setItems: aCollection.
	selection := 0.
	self changed: #score!
setItems: aCollection
	voices := self voices copy.
	voices at: self voice put: aCollection asArray!
itemOf: aSpot
	^(self voices at: aSpot voice) at: aSpot index!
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
	^(self voices inject: 0 into: [:n :v | n + v size]) printString , ' notes and rests, ' ,
		(bars truncated = bars ifTrue: [bars printString] ifFalse: [bars truncated printString , ' and a part']) ,
		(bars = 1 ifTrue: [' bar'] ifFalse: [' bars'])! !

!StarScore methodsFor: 'properties'!
properties
	| keys rows |
	keys := StarScore keyNames.
	rows := Array new: 9.
	rows at: 1 put: #('Name' #name #text).
	rows at: 2 put: #('Kind' #kindName #info).
	rows at: 3 put: (Array with: 'Clef' with: #clef with: #choice with: #('Treble' 'Bass' 'Piano')).
	rows at: 4 put: (Array with: 'Key' with: #keyName with: #choice with: (keys copyFrom: 1 to: 4)).
	rows at: 5 put: (Array with: '' with: #keyName with: #choice with: (keys copyFrom: 5 to: 7)).
	rows at: 6 put: (Array with: 'Meter' with: #meter with: #choice with: StarScore meters).
	rows at: 7 put: (Array with: 'Tempo' with: #tempo with: #choice with: StarScore tempos).
	rows at: 8 put: (Array with: 'Grid' with: #grid with: #choice with: StarScore grids).
	rows at: 9 put: #('Length' #lengthString #info).
	^rows! !

!StarScore methodsFor: 'staves'!
isPiano
	"The piano's two staves, treble and bass: the first voice on the
	upper, the second on the lower."
	^self clef = 'Piano'!
staves
	self isPiano ifTrue: [^2].
	^1!
staffOf: aVoice
	self isPiano ifTrue: [^aVoice].
	^1!
sharesStaff
	"Whether two voices are on one staff, the first's stems up and the
	second's down."
	^self isPiano not and: [(self voices at: 2) notEmpty]!
clefOfStaff: k
	self isPiano ifTrue: [k = 1 ifTrue: [^'Treble']. ^'Bass'].
	^self clef!
systemHeight
	"A staff and room for ledger lines; the piano's two, 64 apart."
	^StarScore systemHeight + (self staves - 1 * 64)!
staffTop: s staff: k
	^s - 1 * self systemHeight + 36 + (k - 1 * 64)!
staffBottom: s staff: k
	^(self staffTop: s staff: k) + 32!
y: aPosition system: s staff: k
	"The y of a staff position: 0 is the bottom line, 8 the top."
	^(self staffBottom: s staff: k) - (aPosition * 4)!
systemAt: y
	^(y - 8 // self systemHeight + 1) max: 1!
staffAt: y system: s
	"The staff a point is nearer: on the piano's, the upper or the lower."
	self isPiano ifFalse: [^1].
	y > ((self staffBottom: s staff: 1) + 16) ifTrue: [^2].
	^1!
positionAt: y system: s staff: k
	^(((self staffBottom: s staff: k) - y + 2) // 4 max: -6) min: 16! !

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
	"The length of the longer voice."
	^self voices inject: 0 into: [:m :v | m max: (v inject: 0 into: [:sum :n | sum + n duration])]!
starts
	^self startsOf: self voice!
startsOf: k
	"When each item of voice k begins, as a Fraction of a whole note from
	the start."
	| t items out |
	t := 0.
	items := self voices at: k.
	out := Array new: items size.
	items doWithIndex: [:n :i | out at: i put: t. t := t + n duration].
	^out!
bottomStep
	^self bottomStepOf: (self staffOf: self voice)!
bottomStepOf: k
	"The diatonic step (an octave is 7, C is 0) of the bottom line of
	staff k: E4 in the treble clef, G2 in the bass."
	(self clefOfStaff: k) = 'Bass' ifTrue: [^18].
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
	"Where the pitch is on the staff of the voice: 0 the bottom line."
	^self positionOf: aPitch staff: (self staffOf: self voice)!
positionOf: aPitch staff: k
	^(self spell: aPitch) first - (self bottomStepOf: k)!
pitchAt: aPosition
	^self pitchAt: aPosition staff: (self staffOf: self voice)!
pitchAt: aPosition staff: k
	"The pitch at a place on staff k, as the key signature has it."
	| step letter |
	step := (self bottomStepOf: k) + aPosition.
	letter := step \\ 7.
	^step // 7 + 1 * 12 + (StarScore naturals at: letter + 1) + (self keyAlteration: letter)!
accidentalsOf: anItem in: aDictionary
	"The accidentals the item's notes need, lowest first, nil where none;
	nil if none needs one."
	| out any a |
	anItem isRest ifTrue: [^nil].
	any := false.
	out := anItem pitches collect: [:p |
		a := self accidentalOfPitch: p in: aDictionary.
		a == nil ifFalse: [any := true].
		a].
	any ifFalse: [^nil].
	^out!
accidentalOf: anItem in: aDictionary
	anItem isRest ifTrue: [^nil].
	^self accidentalOfPitch: anItem pitch in: aDictionary!
accidentalOfPitch: aPitch in: aDictionary
	"The accidental the pitch needs, in a bar where aDictionary has the
	alterations shown so far, by step; nil if none. It is remembered."
	| s step alt shown |
	s := self spell: aPitch.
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
	now := self snapshot.
	voices := undoState at: 1.
	voice := undoState at: 2.
	selection := undoState at: 3.
	performance := undoState at: 4.
	rollSelection := undoState at: 5.
	undoState := now.
	self changed: #score.
	^true!
remember
	"Before a change: the voices and the performance as they were, for
	UNDO. (A performance's Notes are not changed, but replaced.)"
	undoState := self snapshot!
snapshot
	| a |
	a := Array new: 5.
	a at: 1 put: (self voices collect: [:v | v collect: [:n | n duplicate]]).
	a at: 2 put: self voice.
	a at: 3 put: self selection.
	a at: 4 put: self performance.
	a at: 5 put: self rollSelection.
	^a!
newItem: aPitch
	^StarScoreNote pitch: aPitch value: (StarScore valueOf: self entryValue) dotted: self dotted!
insert: anItem
	"After the selection, or at the end if nothing is selected; the new
	item is selected."
	| i |
	self remember.
	i := self selection = 0 ifTrue: [self items size] ifFalse: [self selection].
	self setItems: (self items copyFrom: 1 to: i) , (Array with: anItem) , (self items copyFrom: i + 1 to: self items size).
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
	self setItems: (self items copyFrom: 1 to: i - 1) , (self items copyFrom: i + 1 to: self items size).
	selection := i - 1.
	self changed: #score.
	^true!
moveSelectionTo: aPosition
	"The note selected, to another place on the staff: a chord with it,
	each of its notes as many steps."
	| n p steps |
	n := self selectedItem.
	(n == nil or: [n isRest]) ifTrue: [^self].
	p := self pitchAt: aPosition.
	p = n pitch ifTrue: [^self].
	steps := aPosition - (self positionOf: n pitch).
	n pitches: (n pitches collect: [:q | self pitchAt: (self positionOf: q) + steps]).
	self changed: #score.
	self sound: p!
addToChord: aPosition
	"A note at aPosition added to the item selected, making it a chord;
	answers whether it was."
	| n p |
	n := self selectedItem.
	(n == nil or: [n isRest]) ifTrue: [^false].
	p := self pitchAt: aPosition.
	(n pitches includes: p) ifTrue: [^false].
	self remember.
	n addPitch: p.
	self changed: #score.
	self sound: p.
	^true!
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
	n transpose: halfSteps.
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
	"The notes to play, of both voices, from where the item selected
	begins, or from the beginning: Notes, in milliseconds, each a little
	shorter than its value, so that repeated notes are heard apart; notes
	tied, as one; every note of a chord."
	| out from |
	out := OrderedCollection new.
	from := self selection = 0 ifTrue: [0] ifFalse: [self starts at: self selection].
	1 to: self voices size do: [:k | self notesOf: k from: from into: out].
	^out asArray asSortedArray!
notesOf: k from: from into: out
	| items starts whole begin length |
	items := self voices at: k.
	starts := self startsOf: k.
	whole := self wholeMilliseconds.
	begin := nil.
	items doWithIndex: [:item :i |
		((starts at: i) >= from and: [item isRest not]) ifTrue: [
			begin == nil ifTrue: [begin := starts at: i. length := 0].
			length := length + item duration.
			(item tied and: [i < items size and: [(items at: i + 1) pitches = item pitches]]) ifFalse: [
				item pitches do: [:p |
					out add: (Note
						pitch: p
						start: ((begin - from) * whole) rounded
						length: ((length * whole) - (item duration * whole / 10)) rounded)].
				begin := nil]]]!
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
	^(self spaceOf: anItem) + (self extraOf: anItem)!
spaceOf: anItem
	"The room its value takes: longer values more."
	^#(40 30 22 18 16) at: (#(1 2 4 8 16) indexOf: 1 / anItem value)!
extraOf: anItem
	"The room its dot and a head beside the stem take."
	| w |
	w := 0.
	anItem dotted ifTrue: [w := w + 6].
	(self hasSecond: anItem) ifTrue: [w := w + 8].
	^w!
widthOfColumn: someItems
	"A column of items beginning together is as wide as its shortest
	value needs, the next column coming when that ends; a longer one's
	room is in the columns after. Its dots and heads beside the stem
	take room too."
	^(someItems inject: 999 into: [:m :i | m min: (self spaceOf: i)]) +
		(someItems inject: 0 into: [:m :i | m max: (self extraOf: i)])!
accidentalOffsets: anItem accidentals: accs staff: k
	"How far left, past the first place, each accidental is put: from the
	highest down, the next of two closer than six steps one place further
	left, so that they do not touch."
	| ps out lastPos lastOff |
	accs == nil ifTrue: [^nil].
	ps := anItem pitches collect: [:p | self positionOf: p staff: k].
	out := Array new: ps size.
	lastPos := nil.
	lastOff := 0.
	ps size to: 1 by: -1 do: [:i |
		(accs at: i) == nil ifFalse: [
			lastOff := (lastPos notNil and: [lastPos - (ps at: i) < 6]) ifTrue: [lastOff + 7 \\ 14] ifFalse: [0].
			out at: i put: lastOff.
			lastPos := ps at: i]].
	^out!
accidentalRoom: anItem accidentals: accs staff: k
	"The room the item's accidentals need before its heads."
	| offs |
	offs := self accidentalOffsets: anItem accidentals: accs staff: k.
	offs == nil ifTrue: [^0].
	^9 + (offs inject: 0 into: [:m :o | o == nil ifTrue: [m] ifFalse: [m max: o]])!
hasSecond: anItem
	"Whether two of a chord's notes are a step apart, so that one head is
	put beside the stem."
	| steps |
	steps := anItem pitches collect: [:p | (self spell: p) first].
	2 to: steps size do: [:i | (steps at: i) - (steps at: i - 1) = 1 ifTrue: [^true]].
	^false!
layoutWidth: w
	"Where each item goes, at a width: StarScoreSpots, in systems that
	break where the next column does not fit. The items of both voices
	are put in columns by when they begin, as Mockingbird's syncs were,
	each column as wide as its widest; a bar line where a bar ends."
	| events spots system x nextBar states i t sync accs width shift column last |
	events := OrderedCollection new.
	1 to: self voices size do: [:k |
		(self startsOf: k) doWithIndex: [:st :n | events add: (Array with: st with: k with: n)]].
	events := self byTime: events asArray.
	spots := OrderedCollection new.
	system := 1.
	x := self headerWidth: true.
	nextBar := self measureLength.
	states := Array with: Dictionary new with: Dictionary new.
	last := #().
	i := 1.
	[i <= events size] whileTrue: [
		t := (events at: i) at: 1.
		sync := OrderedCollection new.
		[i <= events size and: [((events at: i) at: 1) = t]] whileTrue: [
			sync add: (events at: i).
			i := i + 1].
		t >= nextBar ifTrue: [
			last do: [:sp | sp barAfter: true].
			x := x + 8.
			states := Array with: Dictionary new with: Dictionary new.
			[t >= nextBar] whileTrue: [nextBar := nextBar + self measureLength]].
		accs := sync collect: [:e |
			self accidentalsOf: ((self voices at: (e at: 2)) at: (e at: 3)) in: (states at: (self staffOf: (e at: 2)))].
		shift := 0.
		sync doWithIndex: [:e :k |
			shift := shift max: (self accidentalRoom: ((self voices at: (e at: 2)) at: (e at: 3)) accidentals: (accs at: k) staff: (self staffOf: (e at: 2)))].
		width := self widthOfColumn: (sync collect: [:e | (self voices at: (e at: 2)) at: (e at: 3)]).
		width := width + shift.
		x + width > (w - 14) ifTrue: [
			system := system + 1.
			x := self headerWidth: false].
		column := OrderedCollection new.
		sync doWithIndex: [:e :k |
			column add: ((StarScoreSpot new index: (e at: 3) system: system x: x width: width accidental: (accs at: k))
				voice: (e at: 2); shift: shift; yourself)].
		spots addAll: column.
		last := column.
		x := x + width].
	(events notEmpty and: [self totalDuration >= nextBar]) ifTrue: [last do: [:sp | sp barAfter: true]].
	^spots asArray!
byTime: events
	"The events, (time voice index), in order of time, the voices in
	order where they begin together."
	| a j e |
	a := events copy.
	2 to: a size do: [:n |
		e := a at: n.
		j := n - 1.
		[j >= 1 and: [((a at: j) at: 1) > (e at: 1)]] whileTrue: [
			a at: j + 1 put: (a at: j).
			j := j - 1].
		a at: j + 1 put: e].
	^a!
systemsIn: spots
	spots isEmpty ifTrue: [^1].
	^spots last system!
formWidth: w selection: anIndex
	"The score drawn at a width, as many systems high as it needs, with
	the item at anIndex (0 for none) of the voice being written in shown
	reversed."
	| spots systems f groups beamed selected |
	spots := self layoutWidth: w.
	systems := self systemsIn: spots.
	f := Form width: w height: systems * self systemHeight + 8.
	f fillWhite.
	1 to: systems do: [:s | self drawSystem: s width: w on: f].
	groups := self beamGroupsIn: spots.
	beamed := Set new.
	groups do: [:g | g do: [:sp | beamed add: sp]].
	spots do: [:spot | self draw: spot on: f beamed: (beamed includes: spot)].
	groups do: [:g | self drawBeam: g on: f].
	self drawTiesIn: spots width: w on: f.
	spots isEmpty ifFalse: [self drawEnd: spots last on: f].
	selected := spots detect: [:sp | sp voice = self voice and: [sp index = anIndex]] ifNone: [nil].
	selected == nil ifFalse: [f reverse: (self boxOf: selected)].
	^f!
headYs: spot
	"The y of each of the item's heads, the highest first."
	| k |
	k := self staffOf: spot voice.
	^((self itemOf: spot) pitches collect: [:p |
		self y: (self positionOf: p staff: k) system: spot system staff: k]) asSortedArray!
restY: spot
	"The middle of the staff, for a rest; above or below it where two
	voices share the staff."
	| y |
	y := (self staffTop: spot system staff: (self staffOf: spot voice)) + 16.
	self sharesStaff ifTrue: [^y + (spot voice = 1 ifTrue: [-8] ifFalse: [8])].
	^y!
boxOf: spot
	"Where the item selected is shown reversed: about its heads, or for a
	rest the middle of the staff."
	| ys |
	(self itemOf: spot) isRest ifTrue: [^((spot x - 3) @ ((self restY: spot) - 8)) extent: (spot width - 2) @ 17].
	ys := self headYs: spot.
	^((spot x - 3) @ (ys first - 8)) corner: ((spot x + spot width - 5) @ (ys last + 9))!
stemUp: spot
	"Up, for the first of two voices on a staff, down for the second;
	else up if the notes are mostly below the middle line."
	| ps k |
	self sharesStaff ifTrue: [^spot voice = 1].
	k := self staffOf: spot voice.
	ps := (self itemOf: spot) pitches collect: [:p | self positionOf: p staff: k].
	^(ps first + ps last) < 8!
drawSystem: s width: w on: f
	"The staves, each with its clef and the key signature, and on the
	first the meter; the piano's two joined at the left."
	| top x font parts bass |
	1 to: self staves do: [:k |
		top := self staffTop: s staff: k.
		bass := (self clefOfStaff: k) = 'Bass'.
		0 to: 4 do: [:n | f fill: (8 @ (top + (n * 8)) extent: (w - 16) @ 1) mask: Form black].
		f fill: (8 @ top extent: 1 @ 33) mask: Form black.
		StarScore draw: (bass ifTrue: [#bass] ifFalse: [#treble]) on: f at: 13 @ top.
		x := 34.
		(self fifths > 0
			ifTrue: [#(8 5 9 6 3 7 4) copyFrom: 1 to: self fifths]
			ifFalse: [#(4 7 3 6 2 5 1) copyFrom: 1 to: self fifths negated]) do: [:p |
				StarScore
					draw: (self fifths > 0 ifTrue: [#sharp] ifFalse: [#flat])
					on: f
					at: x @ (self y: (bass ifTrue: [p - 2] ifFalse: [p]) system: s staff: k).
				x := x + 7].
		s = 1 ifTrue: [
			font := StrikeFont emphasis: 5.
			parts := Array with: (self meter copyFrom: 1 to: (self meter indexOf: $/) - 1)
				with: (self meter copyFrom: (self meter indexOf: $/) + 1 to: self meter size).
			parts doWithIndex: [:digits :n |
				font displayString: digits on: f
					at: (x + 4 + (14 - (font widthOf: digits) // 2)) @ (top + (n - 1 * 16) - 1)
					clippingBox: f boundingBox rule: Form paint]]].
	self isPiano ifTrue: [
		f fill: (8 @ (self staffTop: s staff: 1) corner: 9 @ ((self staffBottom: s staff: 2) + 1)) mask: Form black.
		f fill: (3 @ ((self staffTop: s staff: 1) - 2) corner: 6 @ ((self staffBottom: s staff: 2) + 3)) mask: Form black]!
drawBarAt: x system: s on: f
	"A bar line, through both staves of the piano."
	f fill: (x @ (self staffTop: s staff: 1) corner: (x + 1) @ ((self staffBottom: s staff: self staves) + 1)) mask: Form black!
draw: spot on: f beamed: isBeamed
	"An item: its accidentals, ledger lines, heads and dots, and its stem
	and flags, unless it is beamed (drawBeam:on: draws those). In a chord,
	a head a step from the one below is put beside the stem."
	| item k x0 ps accs offs up glyph prev moved dx ys top bottom stemX flags dotX |
	item := self itemOf: spot.
	k := self staffOf: spot voice.
	x0 := self headX: spot.
	spot barAfter ifTrue: [self drawBarAt: spot x + spot width + 2 system: spot system on: f].
	item isRest ifTrue: [^self drawRest: item at: x0 spot: spot on: f].
	ps := item pitches collect: [:p | self positionOf: p staff: k].
	accs := spot accidentals.
	accs == nil ifFalse: [
		offs := self accidentalOffsets: item accidentals: accs staff: k.
		ps doWithIndex: [:p :i | (accs at: i) == nil ifFalse: [
			StarScore draw: (#(#flat #natural #sharp) at: (accs at: i) + 2) on: f
				at: (x0 - 9 - (offs at: i)) @ (self y: p system: spot system staff: k)]]].
	-2 to: ps first by: -2 do: [:q | f fill: ((x0 - 3) @ (self y: q system: spot system staff: k) extent: 15 @ 1) mask: Form black].
	10 to: ps last by: 2 do: [:q | f fill: ((x0 - 3) @ (self y: q system: spot system staff: k) extent: 15 @ 1) mask: Form black].
	up := self stemUp: spot.
	glyph := item value = 1 ifTrue: [#wholeHead] ifFalse: [item value = (1 / 2) ifTrue: [#halfHead] ifFalse: [#head]].
	prev := nil.
	moved := false.
	dotX := x0 + (item value = 1 ifTrue: [13] ifFalse: [11]).
	ps do: [:p |
		moved := prev notNil and: [p - prev = 1 and: [moved not]].
		dx := moved ifTrue: [up ifTrue: [8] ifFalse: [-8]] ifFalse: [0].
		(moved and: [up]) ifTrue: [dotX := x0 + 19].
		StarScore draw: glyph on: f at: (x0 + dx) @ (self y: p system: spot system staff: k).
		prev := p].
	item dotted ifTrue: [
		ps do: [:p |
			f fill: (dotX @ ((self y: p system: spot system staff: k) - (p even ifTrue: [5] ifFalse: [1])) extent: 2 @ 2) mask: Form black]].
	(item value = 1 or: [isBeamed]) ifTrue: [^self].
	ys := self headYs: spot.
	top := ys first.
	bottom := ys last.
	stemX := up ifTrue: [x0 + 8] ifFalse: [x0].
	up
		ifTrue: [f fill: (stemX @ (top - 26) corner: (stemX + 1) @ bottom) mask: Form black]
		ifFalse: [f fill: (stemX @ (top + 1) corner: (stemX + 1) @ (bottom + 27)) mask: Form black].
	flags := item value = (1 / 8) ifTrue: [1] ifFalse: [item value = (1 / 16) ifTrue: [2] ifFalse: [0]].
	1 to: flags do: [:n |
		up
			ifTrue: [StarScore draw: #flagUp on: f at: stemX @ (top - 26 + (n - 1 * 6))]
			ifFalse: [StarScore draw: #flagDown on: f at: stemX @ (bottom + 26 - (n - 1 * 6))]]!
drawRest: item at: x0 spot: spot on: f
	| middle i |
	middle := self restY: spot.
	i := #(1 2 4 8 16) indexOf: 1 / item value.
	i = 1 ifTrue: [StarScore draw: #wholeRest on: f at: x0 @ (middle - 8)].
	i = 2 ifTrue: [StarScore draw: #halfRest on: f at: x0 @ (middle - 4)].
	i > 2 ifTrue: [StarScore draw: (#(#quarterRest #eighthRest #sixteenthRest) at: i - 2) on: f at: x0 @ middle].
	item dotted ifTrue: [f fill: ((x0 + 10) @ (middle - 5) extent: 2 @ 2) mask: Form black]!
drawEnd: spot on: f
	"The double bar at the end: a thin line and a thick one."
	| x |
	x := spot x + spot width + 2.
	spot barAfter ifFalse: [self drawBarAt: x system: spot system on: f].
	f fill: ((x + 3) @ (self staffTop: spot system staff: 1) corner: (x + 6) @ ((self staffBottom: spot system staff: self staves) + 1)) mask: Form black! !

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
		setVoices: (self voices collect: [:v | v collect: [:n | n duplicate]]);
		clef: self clef; keyName: self keyName; meter: self meter; tempo: self tempo;
		performance: self performance; showRoll: self showsRoll; grid: self grid;
		yourself! !

!StarScore methodsFor: 'private'!
setVoices: anArray
	voices := anArray! !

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
	^StarScore valueNames , #('Dot' 'Rest' 'Voice')!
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
	"The item of the voice being written in, in whose column aPoint is,
	in the score's own coordinates, or nil."
	| s |
	s := model systemAt: aPoint y.
	(model layoutWidth: self scoreWidth) do: [:spot |
		(spot voice = model voice and: [spot system = s and: [aPoint x >= (spot x - 3) and: [aPoint x < (spot x - 3 + spot width)]]]) ifTrue: [^spot]].
	^nil! !

!StarScoreView methodsFor: 'layout'!
indexBefore: aPoint
	"Where a note put at aPoint goes after: the last item of its system
	that begins left of it; before the system's first, the one before
	that; on an empty system, the last item."
	| s spots before first |
	s := model systemAt: aPoint y.
	spots := model layoutWidth: self scoreWidth.
	before := nil.
	first := nil.
	spots do: [:spot |
		(spot system = s and: [spot voice = model voice]) ifTrue: [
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
	aString = 'Voice' ifTrue: [
		StrikeFont default displayString: 'v' , model voice printString on: f at: 8 @ 5
			clippingBox: f boundingBox rule: Form paint.
		^f].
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
	in the column of the note selected, add a note to it, a chord;
	elsewhere on the staff, put a new note there. On the piano's staves,
	the staff clicked is the voice written in."
	| p i spot q s k pos now |
	model showsRoll ifTrue: [^self rollButtonActivity].
	p := Sensor mousePoint.
	view topView controller takeFocus.
	i := view paletteAt: p.
	i > 0 ifTrue: [self choose: (view paletteNames at: i). ^Sensor waitNoButton].
	(view inScore: p) ifFalse: [^Sensor waitNoButton].
	q := view scorePoint: p.
	s := model systemAt: q y.
	k := model staffAt: q y system: s.
	model isPiano ifTrue: [model voice: k].
	k := model staffOf: model voice.
	pos := model positionAt: q y system: s staff: k.
	spot := view spotAt: q.
	(spot notNil and: [(model boxOf: spot) containsPoint: q]) ifFalse: [
		(spot notNil and: [spot index = model selection]) ifTrue: [
			model addToChord: pos.
			^Sensor waitNoButton].
		model select: (view indexBefore: q).
		model insertNoteAt: pos.
		^Sensor waitNoButton].
	model select: spot index.
	model selectedItem isRest ifTrue: [^Sensor waitNoButton].
	model remember.
	[Sensor redButtonPressed] whileTrue: [
		q := view scorePoint: Sensor mousePoint.
		now := model positionAt: q y system: spot system staff: k.
		now = pos ifFalse: [
			model moveSelectionTo: (model positionOf: model selectedItem pitch) + (now - pos).
			pos := now].
		System yield]!
choose: aString
	aString = 'Dot' ifTrue: [^model toggleDot].
	aString = 'Rest' ifTrue: [^model insertRest].
	aString = 'Voice' ifTrue: [^model voice: 3 - model voice].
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
	(c = $v or: [c = $V]) ifTrue: [^model voice: 3 - model voice].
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
