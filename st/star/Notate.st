"Notating a performance (S5.4a): the notes as played, in the roll,
written out as a melody in the score, as Mockingbird did it in steps
the composer could see and correct. Notate, in the score's header:

- The beat. The first note played is taken to begin a bar, at the
  tempo on the sheet; then the beat is followed as the music goes: each
  note's place is worked out from the last one's, and the time a whole
  note takes is moved halfway towards what that note's place says it
  was. A player slowing down, or a file whose tempo was not the
  sheet's, is followed, as Mockingbird's composer followed it by
  beating in the bars.
- The grid. Each note begins and ends on the grid chosen on the sheet:
  quarters, eighths or sixteenths. Notes that begin on the same place
  are a chord; the melody takes the highest (chords come later, S5.4b).
- The rests. A note held to the next is written to it; a silence
  before the next shorter than a quarter,
  and no longer than the note, is taken as the note let go early, not
  as a rest.
- The values. A note longer than a value or across a bar line is
  written as values tied: each a whole, half, quarter, eighth or
  sixteenth, dotted or not, the longest that fits; a note off the beat
  is written up to the next beat first, so that the beats can be seen.
- The spelling, as for any note of the score, is the key's.

The beams are drawn as the score is: eighths and sixteenths in the
same beat (a quarter, or in 6/8 a dotted quarter) under one beam, the
stems all one way. A tie is drawn from a note to the next of the same
pitch; t ties the note selected to the next, or unties it. UNDO takes
the whole notation back."!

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
melody
	"The performance as a melody on the grid: an Array of Arrays (pitch
	place end), places and ends as Fractions of a whole note from the
	first, and how many notes were left out of chords."
	| notes g whole anchor at out place last end dropped n q span |
	notes := self performance.
	out := OrderedCollection new.
	dropped := 0.
	notes isEmpty ifTrue: [^Array with: #() with: 0].
	g := self gridValue.
	whole := 240000 / self beatsPerMinute.
	anchor := notes first start.
	at := 0.
	notes do: [:note |
		q := at + (self round: note start - anchor / whole to: g).
		place := q.
		(out notEmpty and: [(out last at: 2) = place])
			ifTrue: [
				dropped := dropped + 1.
				note pitch > (out last at: 1) ifTrue: [out last at: 1 put: note pitch]]
			ifFalse: [
				"the beat followed: halfway towards what this note says"
				(out notEmpty and: [place > at]) ifTrue: [
					whole := whole + ((note start - anchor / (place - at)) - whole / 2)].
				span := (self round: note length / whole to: g) max: g.
				out add: (Array with: note pitch with: place with: place + span).
				anchor := note start.
				at := place]].
	"each note to the next, or a rest if it was let go a while before"
	out doWithIndex: [:m :i |
		i < out size ifTrue: [
			n := out at: i + 1.
			end := m at: 3.
			last := n at: 2.
			(end >= last or: [last - end < (1 / 4) and: [last - end <= (end - (m at: 2))]])
				ifTrue: [m at: 3 put: last]]].
	^Array with: out asArray with: dropped!
round: aNumber to: g
	"aNumber to the nearest multiple of g, a half up."
	^(aNumber / g + (1 / 2)) floor * g!
itemsFor: aMelody
	"The melody's notes and the rests between them, as items: values
	tied across bars and where one value is not enough."
	| out pos |
	out := OrderedCollection new.
	pos := 0.
	aMelody do: [:m |
		(m at: 2) > pos ifTrue: [out addAll: (self write: nil from: pos to: (m at: 2))].
		out addAll: (self write: (m at: 1) from: (m at: 2) to: (m at: 3)).
		pos := m at: 3].
	^out asArray!
write: aPitch from: start to: stop
	"A note (or a rest, for nil) from start to stop, as items: split at
	the bar lines, then into values; a note's pieces tied."
	| out pos bar piece end items |
	out := OrderedCollection new.
	bar := self measureLength.
	pos := start.
	[pos < stop] whileTrue: [
		end := ((pos / bar) floor + 1) * bar min: stop.
		[pos < end] whileTrue: [
			piece := self valueAt: pos \\ bar for: end - pos.
			out add: (StarScoreNote pitch: aPitch value: (piece at: 1) dotted: (piece at: 2)).
			pos := pos + (out last duration)]].
	items := out asArray.
	aPitch == nil ifFalse: [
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
	comment); answers how many notes were left out of chords."
	| m |
	m := self melody.
	self remember.
	items := self itemsFor: (m at: 1).
	selection := 0.
	self changed: #score.
	^m at: 2!
toggleTie
	| n |
	n := self selectedItem.
	(n == nil or: [n isRest]) ifTrue: [^self].
	self remember.
	n tied: n tied not.
	self changed: #score! !

!StarScore methodsFor: 'drawing beams and ties'!
headX: spot
	"Where the item's head is drawn, after its accidental."
	^spot x + (spot accidental == nil ifTrue: [0] ifFalse: [9])!
beamGroupsIn: spots
	"The items beamed together: Arrays of indexes, two or more eighths
	and sixteenths in the same beat and system, rests ending them."
	| groups current starts b item place k beatOf |
	groups := OrderedCollection new.
	current := OrderedCollection new.
	starts := self starts.
	b := self beat.
	beatOf := nil.
	spots do: [:spot |
		item := self items at: spot index.
		place := (starts at: spot index) \\ self measureLength.
		k := (place / b) floor.
		(item isRest not and: [item value <= (1 / 8) and: [place + item duration <= (k + 1 * b)]])
			ifTrue: [
				(current notEmpty and: [k = beatOf and: [(spots at: current last) system = spot system and: [current last = (spot index - 1)]]])
					ifFalse: [
						current size >= 2 ifTrue: [groups add: current asArray].
						current := OrderedCollection new.
						beatOf := k].
				current add: spot index]
			ifFalse: [
				current size >= 2 ifTrue: [groups add: current asArray].
				current := OrderedCollection new]].
	current size >= 2 ifTrue: [groups add: current asArray].
	^groups asArray!
drawBeam: groupSpots on: f
	"Stems to one beam, straight across, above the notes if most are low;
	a second beam between sixteenths, or a short one for one alone."
	| ys up xs by sixteenth y n x |
	ys := groupSpots collect: [:spot |
		StarScore y: (self positionOf: (self items at: spot index) pitch) system: spot system].
	up := (groupSpots inject: 0 into: [:sum :spot |
		sum + (self positionOf: (self items at: spot index) pitch)]) < (4 * groupSpots size).
	xs := groupSpots collect: [:spot | up ifTrue: [(self headX: spot) + 8] ifFalse: [self headX: spot]].
	by := up
		ifTrue: [(ys inject: 9999 into: [:m :v | m min: v]) - 26]
		ifFalse: [(ys inject: -9999 into: [:m :v | m max: v]) + 26].
	n := groupSpots size.
	1 to: n do: [:i |
		x := xs at: i.
		y := ys at: i.
		up
			ifTrue: [f fill: (x @ by corner: (x + 1) @ y) mask: Form black]
			ifFalse: [f fill: (x @ (y + 1) corner: (x + 1) @ (by + 1)) mask: Form black]].
	f fill: ((xs at: 1) @ (up ifTrue: [by] ifFalse: [by - 2]) corner: ((xs at: n) + 1) @ (up ifTrue: [by + 3] ifFalse: [by + 1])) mask: Form black.
	sixteenth := groupSpots collect: [:spot | (self items at: spot index) value = (1 / 16)].
	y := up ifTrue: [by + 5] ifFalse: [by - 7].
	1 to: n do: [:i |
		(sixteenth at: i) ifTrue: [
			(i < n and: [sixteenth at: i + 1])
				ifTrue: [f fill: ((xs at: i) @ y corner: ((xs at: i + 1) + 1) @ (y + 3)) mask: Form black]
				ifFalse: [
					((i > 1 and: [sixteenth at: i - 1]) or: [false]) ifFalse: [
						i < n
							ifTrue: [f fill: ((xs at: i) @ y extent: 6 @ 3) mask: Form black]
							ifFalse: [f fill: (((xs at: i) - 5) @ y extent: 6 @ 3) mask: Form black]]]]]!
drawTiesIn: spots width: w on: f
	"A curve from each note tied to the next of the same pitch, below
	the heads (above, for notes whose stems go down); to the end of the
	system, if the next is on the next."
	| item next spot a b y down |
	1 to: spots size do: [:i |
		spot := spots at: i.
		item := self items at: spot index.
		(item tied and: [i < spots size and: [(next := self items at: spot index + 1) pitch = item pitch and: [item isRest not]]]) ifTrue: [
			y := StarScore y: (self positionOf: item pitch) system: spot system.
			down := (self positionOf: item pitch) < 4.
			a := (self headX: spot) + 9.
			b := (spots at: i + 1) system = spot system
				ifTrue: [(self headX: (spots at: i + 1)) - 1]
				ifFalse: [w - 10].
			self drawTieFrom: a to: b at: (down ifTrue: [y + 5] ifFalse: [y - 6]) down: down on: f]]!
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
	| dropped |
	self stopPlaying.
	self performance isEmpty ifTrue: [
		^self desktop say: name , ' has no performance to notate: it has its notes already, or none.'].
	dropped := self notate.
	self showRoll: false.
	self desktop say: 'Notated ' , name , ' from its performance, on a grid of ' , self gridName asLowercase ,
		(dropped = 0 ifTrue: ['.'] ifFalse: [', the highest note of each chord (' , dropped printString , ' left out).']) ,
		' UNDO takes it back.'! !
