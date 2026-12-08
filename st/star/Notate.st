"Notating a performance (S5.4): the notes as played, in the roll,
written out as the score's notes, as Mockingbird did it in steps the
composer could see and correct. Notate, in the score's header:

- The beat. The first note played is taken to begin a bar, at the
  tempo on the sheet; then the beat is followed as the music goes: each
  note's place is worked out from the last one's, and the time a whole
  note takes is moved halfway towards what that note's place says it
  was. A player slowing down, or a file whose tempo was not the
  sheet's, is followed, as Mockingbird's composer followed it by
  beating in the bars.
- The grid. Each note begins and ends on the grid chosen on the sheet:
  quarters, eighths or sixteenths.
- The hands. With the piano's staves (Piano, on the sheet), the notes
  from middle C up are the right hand's, on the upper staff, and those
  below the left's; else all are on one staff.
- Chords. In a hand, notes that begin on the same place are a chord,
  as long as its longest note.
- The rests. A note held to the next is written to it; a silence
  before the next shorter than a quarter, and no longer than the note,
  is taken as the note let go early, not as a rest.
- The values. A note longer than a value or across a bar line is
  written as values tied: each a whole, half, quarter, eighth or
  sixteenth, dotted or not, the longest that fits; a note off the beat
  is written up to the next beat first, so that the beats can be seen.
- The spelling, as for any note of the score, is the key's.

The beams are drawn as the score is: eighths and sixteenths of a voice
in the same beat (a quarter, or in 6/8 a dotted quarter) under one
beam, the stems all one way. A tie is drawn from a note to the same
note in the next item; t ties the item selected to the next, or unties
it. UNDO takes the whole notation back."!

!StarScore class methodsFor: 'choices'!
grids
	^#('Quarters' 'Eighths' 'Sixteenths')!
writableValues
	"The values a note is written in, longest first: (value dotted)."
	| out |
	out := OrderedCollection new.
	out add: (Array with: 1 with: false).
	#(2 4 8) do: [:d |
		out add: (Array with: 1 / d with: true); add: (Array with: 1 / d with: false)].
	out add: (Array with: 1 / 16 with: false).
	^out asArray! !

!StarScore methodsFor: 'notating'!
grid
	"The grid notes are placed on: one of StarScore grids."
	grid == nil ifTrue: [^'Eighths'].
	^grid!
gridName
	^self grid!
grid: aString
	grid := aString!
gridValue
	^1 / (#(4 8 16) at: (StarScore grids indexOf: self gridName))!
beat
	"The value of a beat: a quarter, or in 6/8 a dotted quarter."
	self meter = '6/8' ifTrue: [^3 / 8].
	^1 / 4!
placed
	"Each note of the performance on the grid: Arrays (pitch place end),
	places and ends as Fractions of a whole note from the first note,
	the beat followed from note to note."
	| notes g whole anchor at out place span |
	notes := self performance.
	out := OrderedCollection new.
	notes isEmpty ifTrue: [^#()].
	g := self gridValue.
	whole := 240000 / self beatsPerMinute.
	anchor := notes first start.
	at := 0.
	notes do: [:note |
		place := at + (self round: note start - anchor / whole to: g).
		place > at ifTrue: [
			"the beat followed: halfway towards what this note says"
			whole := whole + ((note start - anchor / (place - at)) - whole / 2).
			anchor := note start.
			at := place].
		span := (self round: note length / whole to: g) max: g.
		out add: (Array with: note pitch with: place with: place + span)].
	^out asArray!
lineOf: placedNotes
	"Notes on the grid as one voice: those that begin together a chord,
	(pitches place end), lasting as long as its longest; each to the
	next, or a rest if it was let go a while before."
	| out m n end next |
	out := OrderedCollection new.
	placedNotes do: [:p |
		(out notEmpty and: [(out last at: 2) = (p at: 2)])
			ifTrue: [
				out last at: 1 put: ((out last at: 1) copyWith: (p at: 1)).
				out last at: 3 put: ((out last at: 3) max: (p at: 3))]
			ifFalse: [out add: (Array with: (Array with: (p at: 1)) with: (p at: 2) with: (p at: 3))]].
	1 to: out size - 1 do: [:i |
		m := out at: i.
		n := out at: i + 1.
		end := m at: 3.
		next := n at: 2.
		(end >= next or: [next - end < (1 / 4) and: [next - end <= (end - (m at: 2))]])
			ifTrue: [m at: 3 put: next]].
	^out asArray!
hands: placedNotes
	"The notes for each voice: on the piano's staves, from middle C up the
	right hand's, below it the left's; on one staff, all in the first."
	self isPiano ifFalse: [^Array with: placedNotes with: #()].
	^Array
		with: (placedNotes select: [:p | (p at: 1) >= 60])
		with: (placedNotes reject: [:p | (p at: 1) >= 60])!
round: aNumber to: g
	"aNumber to the nearest multiple of g, a half up."
	^(aNumber / g + (1 / 2)) floor * g!
itemsFor: aMelody
	"A line's notes and chords and the rests between them, as items:
	values tied across bars and where one value is not enough."
	| out pos |
	out := OrderedCollection new.
	pos := 0.
	aMelody do: [:m |
		(m at: 2) > pos ifTrue: [out addAll: (self write: nil from: pos to: (m at: 2))].
		out addAll: (self write: (m at: 1) from: (m at: 2) to: (m at: 3)).
		pos := m at: 3].
	^out asArray!
write: pitches from: start to: stop
	"A note or chord (or a rest, for nil) from start to stop, as items:
	split at the bar lines, then into values; a note's pieces tied."
	| out pos bar piece end items |
	out := OrderedCollection new.
	bar := self measureLength.
	pos := start.
	[pos < stop] whileTrue: [
		end := ((pos / bar) floor + 1) * bar min: stop.
		[pos < end] whileTrue: [
			piece := self valueAt: pos \\ bar for: end - pos.
			out add: (StarScoreNote pitches: pitches value: (piece at: 1) dotted: (piece at: 2)).
			pos := pos + (out last duration)]].
	items := out asArray.
	pitches == nil ifFalse: [
		1 to: items size - 1 do: [:i | (items at: i) tied: true]].
	^items!
valueAt: place for: length
	"The value to write at place (in the bar) for length: off the beat,
	no further than the next beat; else the longest that fits."
	| limit b |
	b := self beat.
	limit := length.
	place \\ b = 0 ifFalse: [limit := limit min: ((place / b) floor + 1) * b - place].
	StarScore writableValues do: [:v |
		((v at: 2) ifTrue: [(v at: 1) * 3 / 2] ifFalse: [v at: 1]) <= limit ifTrue: [^v]].
	^StarScore writableValues last!
notate
	"The performance written out as the score's notes (see the class's
	comment); answers how many chords there are."
	| lines chords |
	lines := (self hands: self placed) collect: [:h | self lineOf: h].
	self remember.
	voices := lines collect: [:line | self itemsFor: line].
	voice := 1.
	selection := 0.
	self changed: #score.
	chords := 0.
	lines do: [:line | line do: [:m | (m at: 1) size > 1 ifTrue: [chords := chords + 1]]].
	^chords!
toggleTie
	| n |
	n := self selectedItem.
	(n == nil or: [n isRest]) ifTrue: [^self].
	self remember.
	n tied: n tied not.
	self changed: #score! !

!StarScore methodsFor: 'drawing beams and ties'!
headX: spot
	"Where the item's heads are drawn, after the accidentals of its column."
	^spot x + spot shift!
beamGroupsIn: spots
	"The items beamed together, voice by voice: Arrays of their spots,
	two or more eighths and sixteenths in the same beat and system, rests
	ending them."
	| groups |
	groups := OrderedCollection new.
	1 to: self voices size do: [:k |
		groups addAll: (self beamGroupsIn: (spots select: [:sp | sp voice = k]) voice: k)].
	^groups asArray!
beamGroupsIn: spots voice: k
	| groups current starts items b item place n beatOf |
	groups := OrderedCollection new.
	current := OrderedCollection new.
	starts := self startsOf: k.
	items := self voices at: k.
	b := self beat.
	beatOf := nil.
	spots do: [:spot |
		item := items at: spot index.
		place := (starts at: spot index) \\ self measureLength.
		n := (place / b) floor.
		(item isRest not and: [item value <= (1 / 8) and: [place + item duration <= (n + 1 * b)]])
			ifTrue: [
				(current notEmpty and: [n = beatOf and: [current last system = spot system and: [current last index = (spot index - 1)]]])
					ifFalse: [
						current size >= 2 ifTrue: [groups add: current asArray].
						current := OrderedCollection new.
						beatOf := n].
				current add: spot]
			ifFalse: [
				current size >= 2 ifTrue: [groups add: current asArray].
				current := OrderedCollection new]].
	current size >= 2 ifTrue: [groups add: current asArray].
	^groups asArray!
drawBeam: groupSpots on: f
	"Stems to one beam, straight across: above the notes if most are low
	(or for the first of two voices on a staff); a second beam between
	sixteenths, or a short one for one alone."
	| k ps up heads xs by sixteenth y n x |
	k := self staffOf: groupSpots first voice.
	self sharesStaff
		ifTrue: [up := groupSpots first voice = 1]
		ifFalse: [
			ps := OrderedCollection new.
			groupSpots do: [:spot | (self itemOf: spot) pitches do: [:p | ps add: (self positionOf: p staff: k)]].
			up := (ps inject: 0 into: [:sum :p | sum + p]) < (4 * ps size)].
	heads := groupSpots collect: [:spot | self headYs: spot].
	xs := groupSpots collect: [:spot | up ifTrue: [(self headX: spot) + 8] ifFalse: [self headX: spot]].
	by := up
		ifTrue: [(heads inject: 9999 into: [:m :ys | m min: ys first]) - 26]
		ifFalse: [(heads inject: -9999 into: [:m :ys | m max: ys last]) + 26].
	n := groupSpots size.
	1 to: n do: [:i |
		x := xs at: i.
		up
			ifTrue: [f fill: (x @ by corner: (x + 1) @ (heads at: i) last) mask: Form black]
			ifFalse: [f fill: (x @ ((heads at: i) first + 1) corner: (x + 1) @ (by + 1)) mask: Form black]].
	f fill: ((xs at: 1) @ (up ifTrue: [by] ifFalse: [by - 2]) corner: ((xs at: n) + 1) @ (up ifTrue: [by + 3] ifFalse: [by + 1])) mask: Form black.
	sixteenth := groupSpots collect: [:spot | (self itemOf: spot) value = (1 / 16)].
	y := up ifTrue: [by + 5] ifFalse: [by - 7].
	1 to: n do: [:i |
		(sixteenth at: i) ifTrue: [
			(i < n and: [sixteenth at: i + 1])
				ifTrue: [f fill: ((xs at: i) @ y corner: ((xs at: i + 1) + 1) @ (y + 3)) mask: Form black]
				ifFalse: [
					(i > 1 and: [sixteenth at: i - 1]) ifFalse: [
						i < n
							ifTrue: [f fill: ((xs at: i) @ y extent: 6 @ 3) mask: Form black]
							ifFalse: [f fill: (((xs at: i) - 5) @ y extent: 6 @ 3) mask: Form black]]]]]!
drawTiesIn: spots width: w on: f
	"A curve from each note tied to the same note in the next item of its
	voice, below the heads if the stem is up, else above; to the end of
	the system, if the next is on the next."
	| byPlace item next spot k a b y up |
	byPlace := Dictionary new.
	spots do: [:sp | byPlace at: sp voice * 100000 + sp index put: sp].
	spots do: [:sp |
		item := self itemOf: sp.
		next := byPlace at: sp voice * 100000 + sp index + 1 ifAbsent: [nil].
		(item tied and: [item isRest not and: [next notNil]]) ifTrue: [
			k := self staffOf: sp voice.
			up := self stemUp: sp.
			a := (self headX: sp) + 9.
			b := next system = sp system
				ifTrue: [(self headX: next) - 1]
				ifFalse: [w - 10].
			item pitches do: [:p |
				((self itemOf: next) pitches includes: p) ifTrue: [
					y := self y: (self positionOf: p staff: k) system: sp system staff: k.
					self drawTieFrom: a to: b at: (up ifTrue: [y + 5] ifFalse: [y - 6]) down: up on: f]]]]!
drawTieFrom: a to: b at: y down: isDown on: f
	"A shallow arc, thicker in its middle."
	| t h |
	b <= a ifTrue: [^self].
	a to: b do: [:x |
		t := x - a / (b - a).
		h := (t * (1 - t) * 12) rounded.
		f fill: (x @ (isDown ifTrue: [y + h] ifFalse: [y - h]) extent: 1 @ (h >= 2 ifTrue: [2] ifFalse: [1])) mask: Form black]! !

!StarScore methodsFor: 'commands in windows'!
notate: aController
	"Notate, in the header: the performance written out as the score."
	| chords |
	self stopPlaying.
	self performance isEmpty ifTrue: [
		^self desktop say: name , ' has no performance to notate: it has its notes already, or none.'].
	chords := self notate.
	self showRoll: false.
	self desktop say: 'Notated ' , name , ' from its performance, on a grid of ' , self gridName asLowercase ,
		(chords = 0 ifTrue: [''] ifFalse: [', with ' , chords printString , (chords = 1 ifTrue: [' chord'] ifFalse: [' chords'])]) ,
		(self isPiano ifTrue: [', for two hands, parted at middle C'] ifFalse: ['']) ,
		'. UNDO takes it back.'! !
