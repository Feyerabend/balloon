"The piano roll (S5.3): a score's performance, the notes as they were
played or read from a MIDI file, each a Note with its times in
milliseconds, kept beside the notation as Mockingbird kept them. Roll,
in the score's header, shows one or the other; a score with no
performance is given one from its notes, to be seen and changed there.

The roll is drawn in lines, as the score is in systems: time across, a
pixel to ten milliseconds, a line as many whole seconds as the window
is wide; pitch up, three pixels a half step, the lowest and highest
notes played with a little room, and each C named at the left. The
beats are dotted and the bars drawn, at the score's tempo and meter. A
note is a bar from where it begins to where it ends.

The red button on a note selects it; dragged, the note moves in time and
pitch, or, taken by its last few pixels, is made longer or shorter.
The arrows go from note to note and move the one selected a half step up
or down; Backspace or DELETE takes it away; UNDO takes a change back.
Play plays it, from the note selected; Export writes it as a MIDI file.
A MIDI file dropped on the page becomes a score of its own, on the
desktop, with the file's notes for its performance."!

!StarScore class methodsFor: 'instance creation'!
fromMidi: aMidiFile named: aString
	"A score with the file's notes for its performance, shown as a roll;
	the tempo and meter of the file where the sheet has them; the piano's
	two staves if it goes well below middle C and above it."
	| s t m low high |
	s := self named: aString.
	s performance: aMidiFile notes; showRoll: true.
	aMidiFile notes isEmpty ifFalse: [
		low := aMidiFile notes inject: 127 into: [:a :n | a min: n pitch].
		high := aMidiFile notes inject: 0 into: [:a :n | a max: n pitch].
		(low < 57 and: [high > 64]) ifTrue: [s clef: 'Piano']].
	t := aMidiFile tempo printString.
	(self tempos includes: t) ifTrue: [s tempo: t].
	aMidiFile meter == nil ifFalse: [
		m := (aMidiFile meter at: 1) printString , '/' , (aMidiFile meter at: 2) printString.
		(self meters includes: m) ifTrue: [s meter: m]].
	^s! !

!StarScore class methodsFor: 'roll layout'!
rollScale
	"Milliseconds a pixel."
	^10!
rollGutter
	"The pixels at the left of a line, for the names of the Cs."
	^28!
rollStep
	"Pixels a half step."
	^3! !

!StarScore methodsFor: 'performance'!
performance
	"The notes as played: Notes, in milliseconds, in order."
	performance == nil ifTrue: [performance := #()].
	^performance!
performance: aCollection
	performance := aCollection asSortedArray.
	rollSelection := 0.
	self changed: #score!
showsRoll
	^showsRoll == true!
showRoll: aBoolean
	showsRoll := aBoolean.
	self changed: #score!
rollSelection
	"The index of the note of the performance selected, or 0."
	rollSelection == nil ifTrue: [^0].
	^rollSelection!
rollSelect: anIndex
	rollSelection := (anIndex max: 0) min: self performance size.
	self changed: #score.
	self rollSelection > 0 ifTrue: [self sound: self selectedNote pitch]!
selectedNote
	self rollSelection = 0 ifTrue: [^nil].
	^self performance at: self rollSelection!
playingNotes
	"What Play plays: the roll's notes from the one selected, or the
	score's."
	| first t0 |
	self showsRoll ifFalse: [^self notes].
	first := self rollSelection max: 1.
	first > self performance size ifTrue: [^#()].
	t0 := (self performance at: first) start.
	^(self performance copyFrom: first to: self performance size) collect: [:n |
		Note pitch: n pitch velocity: n velocity start: n start - t0 length: n length]!
duration
	"When the last note of the performance ends."
	^self performance inject: 0 into: [:m :n | m max: n stop]! !

!StarScore methodsFor: 'editing the roll'!
replaceNote: aNote with: newNote
	"The performance with newNote for aNote, sorted again, newNote
	selected."
	| notes |
	notes := self performance copy.
	notes at: (notes indexOf: aNote) put: newNote.
	performance := notes asSortedArray.
	rollSelection := performance indexOf: newNote.
	self changed: #score!
moveNote: aNote by: milliseconds pitch: halfSteps
	"aNote (of the performance) replaced by one later or earlier, and
	higher or lower: answers the new one."
	| n |
	n := Note
		pitch: (((aNote pitch + halfSteps) max: 21) min: 108)
		velocity: aNote velocity
		start: (aNote start + milliseconds max: 0)
		length: aNote length.
	self replaceNote: (self performance at: self rollSelection) with: n.
	^n!
stretchNote: aNote by: milliseconds
	| n |
	n := Note
		pitch: aNote pitch velocity: aNote velocity start: aNote start
		length: (aNote length + milliseconds max: self class rollScale).
	self replaceNote: (self performance at: self rollSelection) with: n.
	^n!
raiseNote: halfSteps
	| n |
	n := self selectedNote.
	n == nil ifTrue: [^self].
	self remember.
	n := self moveNote: n by: 0 pitch: halfSteps.
	self sound: n pitch!
deleteNote
	"The note selected taken out of the performance; answers whether
	there was one."
	| i |
	i := self rollSelection.
	i = 0 ifTrue: [^false].
	self remember.
	performance := (self performance copyFrom: 1 to: i - 1) , (self performance copyFrom: i + 1 to: self performance size).
	rollSelection := i min: performance size.
	self changed: #score.
	^true! !

!StarScore methodsFor: 'drawing the roll'!
rollRange
	"The lowest and highest pitches of the roll: those played, with two
	half steps of room, and an octave at least."
	| low high |
	self performance isEmpty ifTrue: [^Array with: 58 with: 74].
	low := self performance inject: 127 into: [:m :n | m min: n pitch].
	high := self performance inject: 0 into: [:m :n | m max: n pitch].
	low := low - 2.
	high := high + 2.
	high - low < 16 ifTrue: [low := low - (16 - (high - low) // 2). high := low + 16].
	^Array with: low with: high!
rollLineHeight
	| r |
	r := self rollRange.
	^(r last - r first + 1) * self class rollStep + 22!
rollSpan: width
	"The milliseconds a line of the roll holds: whole seconds."
	^((width - self class rollGutter - 4) * self class rollScale // 1000 max: 1) * 1000!
rollLines: width
	^self duration // (self rollSpan: width) + 1!
rollFormWidth: width
	| f r span lh |
	r := self rollRange.
	span := self rollSpan: width.
	lh := self rollLineHeight.
	f := Form width: width height: (self rollLines: width) * lh.
	f fillWhite.
	0 to: (self rollLines: width) - 1 do: [:k |
		self drawRollLine: k span: span top: k * lh range: r on: f].
	^f!
rollY: aPitch top: top range: r
	"The top of a note's bar."
	^top + ((r last - aPitch) * self class rollStep) + 8!
rollX: milliseconds from: t0
	^self class rollGutter + (milliseconds - t0 // self class rollScale)!
drawRollLine: k span: span top: top range: r on: aForm
	| t0 t1 y beat bar x right x0 x1 b |
	t0 := k * span.
	t1 := t0 + span.
	right := self rollX: t1 from: t0.
	"the Cs: named, and dotted across"
	r first to: r last do: [:p |
		p \\ 12 = 0 ifTrue: [
			y := (self rollY: p top: top range: r) + 1.
			StrikeFont default displayString: 'C' , (p // 12 - 1) printString on: aForm
				at: 2 @ (y - 6) clippingBox: aForm boundingBox rule: Form store.
			(self class rollGutter) to: right by: 3 do: [:i | aForm fill: (i @ y extent: 1 @ 1) mask: Form black]]].
	"the beats dotted, the bars drawn"
	beat := 60000 / self beatsPerMinute.
	bar := self measureLength * 4.
	b := (t0 / beat) ceiling.
	[(x := b * beat) < t1] whileTrue: [
		x0 := self rollX: x rounded from: t0.
		(b \\ bar) = 0
			ifTrue: [aForm fill: (x0 @ (top + 4) extent: 1 @ (r last - r first + 1 * self class rollStep + 6)) mask: Form black]
			ifFalse: [(top + 6) to: (top + ((r last - r first + 1) * self class rollStep) + 8) by: 4 do: [:i |
				aForm fill: (x0 @ i extent: 1 @ 1) mask: Form black]].
		b := b + 1].
	"the line's edges and its time"
	aForm fill: ((self class rollGutter - 1) @ top extent: 1 @ (self rollLineHeight - 14)) mask: Form black.
	aForm fill: (0 @ (top + self rollLineHeight - 14) extent: aForm width @ 1) mask: Form black.
	StrikeFont default displayString: (self timeString: t0) on: aForm
		at: self class rollGutter @ (top + self rollLineHeight - 13) clippingBox: aForm boundingBox rule: Form store.
	"the notes"
	self performance doWithIndex: [:n :i |
		(n stop > t0 and: [n start < t1]) ifTrue: [
			x0 := self rollX: (n start max: t0) from: t0.
			x1 := (self rollX: (n stop min: t1) from: t0) max: x0 + 1.
			y := self rollY: n pitch top: top range: r.
			aForm fill: (x0 @ y corner: x1 @ (y + 2)) mask: Form black.
			i = self rollSelection ifTrue: [
				aForm reverse: ((x0 - 1) @ (y - 2) corner: (x1 + 1) @ (y + 4))]]]!
timeString: milliseconds
	"As minutes and seconds: 1:05."
	| s |
	s := milliseconds // 1000 \\ 60.
	^(milliseconds // 60000) printString , ':' , (s < 10 ifTrue: ['0'] ifFalse: ['']) , s printString! !

!StarScore methodsFor: 'finding in the roll'!
rollNoteAt: aPoint width: width
	"The index of the note at aPoint, in the roll's own coordinates, and
	whether it is taken by its end (to stretch it): an Array of the two,
	or nil."
	| lh k top r span t0 p x0 x1 found |
	lh := self rollLineHeight.
	k := aPoint y // lh.
	top := k * lh.
	r := self rollRange.
	span := self rollSpan: width.
	t0 := k * span.
	p := r last - ((aPoint y - top - 7) // self class rollStep).
	found := nil.
	self performance doWithIndex: [:n :i |
		(n pitch = p and: [n stop > t0 and: [n start < (t0 + span)]]) ifTrue: [
			x0 := self rollX: (n start max: t0) from: t0.
			x1 := (self rollX: (n stop min: t0 + span) from: t0) max: x0 + 1.
			(aPoint x between: x0 - 1 and: x1) ifTrue: [
				found := Array with: i with: (n stop <= (t0 + span) and: [x1 - x0 >= 8 and: [aPoint x >= (x1 - 3)]])]]].
	^found! !

!StarScore methodsFor: 'commands in windows'!
switchView: aController
	"Roll, in the header: the piano roll, or back to the score. A score
	with no performance is given its notes, from the beginning."
	| was |
	self stopPlaying.
	self showsRoll ifTrue: [
		self showRoll: false.
		^self desktop say: 'The score of ' , name , '.'].
	self performance isEmpty ifTrue: [
		was := self selection.
		selection := 0.
		self totalDuration > 0 ifTrue: [performance := self notes].
		selection := was].
	self showRoll: true.
	self desktop say: 'The piano roll of ' , name , ': its notes as played, ' ,
		(self performance size = 1 ifTrue: ['one note'] ifFalse: [self performance size printString , ' notes']) , '.'!
export: aController
	"What is shown, the roll or the score, written as a MIDI file among
	the files, and given to the person at the computer."
	| m file |
	m := MidiFile notes: (self showsRoll ifTrue: [self performance] ifFalse: [self allNotes]).
	m name: name.
	m notes isEmpty ifTrue: [^self desktop say: name , ' has no notes to export.'].
	file := self fileName.
	Disk at: file put: m contents.
	Disk export: file.
	self desktop say: 'Exported ' , name , ' as ' , file , ', a MIDI file.'!
allNotes
	| was all |
	was := self selection.
	selection := 0.
	all := self notes.
	selection := was.
	^all!
fileName
	| s |
	s := WriteStream on: (String new: name size).
	name do: [:c | (c isLetter or: [c isDigit])
		ifTrue: [s nextPut: c]
		ifFalse: [(c value = 32 or: [c = $-]) ifTrue: [s nextPut: $-]]].
	^(s contents isEmpty ifTrue: ['score'] ifFalse: [s contents]) , '.mid'! !

!StarScoreView methodsFor: 'roll'!
rollOrigin
	^(frame left + 2) @ (frame top + 2 - self top)!
rollWidth
	^frame width - 4 max: 160!
rollForm
	^model rollFormWidth: self rollWidth!
rollPoint: aPoint
	^aPoint - self rollOrigin!
displayRoll
	| box r f |
	box := self insideFrame.
	Display fill: box mask: Form white.
	f := self rollForm.
	r := self rollOrigin extent: f extent.
	(r intersects: box) ifTrue: [
		Display copy: (r intersect: box) from: (r intersect: box) origin - r origin in: f rule: Form store]! !

!StarScoreController methodsFor: 'roll'!
rollButtonActivity
	"On a note, select it, and drag it in time and pitch, or by its end
	to stretch it; elsewhere, select nothing."
	| p hit note start dx dy now moved |
	p := view rollPoint: Sensor mousePoint.
	view topView controller takeFocus.
	hit := model rollNoteAt: p width: view rollWidth.
	hit == nil ifTrue: [model rollSelect: 0. ^Sensor waitNoButton].
	model rollSelect: (hit at: 1).
	note := model selectedNote.
	start := p.
	moved := false.
	[Sensor redButtonPressed] whileTrue: [
		now := view rollPoint: Sensor mousePoint.
		dx := now x - start x * StarScore rollScale.
		dy := (start y - now y) // StarScore rollStep.
		(dx ~= 0 or: [dy ~= 0 or: [moved]]) ifTrue: [
			moved ifFalse: [model remember. moved := true].
			(hit at: 2)
				ifTrue: [model stretchNote: note by: dx]
				ifFalse: [
					(model selectedNote pitch ~= (note pitch + dy)) ifTrue: [model sound: note pitch + dy].
					model moveNote: note by: dx pitch: dy]].
		System yield]!
rollTyped: aCharacter
	| code |
	code := aCharacter value.
	code = 28 ifTrue: [^model rollSelect: model rollSelection - 1].
	code = 29 ifTrue: [^model rollSelect: model rollSelection + 1].
	code = 30 ifTrue: [^model raiseNote: 1].
	code = 31 ifTrue: [^model raiseNote: -1].
	(code = 8 or: [code = 127]) ifTrue: [^model starDeleteIn: view topView controller].
	code = 32 ifTrue: [model isPlaying ifTrue: [^model stopPlaying]. ^model play: view topView controller]! !

!StarDesktop methodsFor: 'files'!
lookForFiles
	"Once a second, when nothing else is going on: a MIDI file new among
	the files (dropped on the page, say) becomes a score on the desktop."
	| now names |
	now := System millisecondClock.
	(filesLooked notNil and: [(now - filesLooked) abs < 1000]) ifTrue: [^self].
	filesLooked := now.
	names := Disk fileNames.
	filesSeen == nil ifTrue: [^filesSeen := names].
	names do: [:f | (filesSeen includes: f) ifFalse: [self newFile: f]].
	filesSeen := names!
newFile: aString
	| ext bytes s |
	ext := 0.
	(aString size > 4 and: [(aString copyFrom: aString size - 3 to: aString size) asLowercase = '.mid']) ifTrue: [ext := 4].
	(aString size > 5 and: [(aString copyFrom: aString size - 4 to: aString size) asLowercase = '.midi']) ifTrue: [ext := 5].
	ext = 0 ifTrue: [^self].
	bytes := Disk contentsOf: aString.
	(MidiFile isMidi: bytes) ifFalse: [^self say: aString , ' is not a MIDI file.'].
	s := StarScore fromMidi: (MidiFile fromString: bytes) named: (aString copyFrom: 1 to: aString size - ext).
	selection := self add: s at: self freePlace.
	self say: s name , ', from the file ' , aString , ', is on the desktop: OPEN it for its piano roll.'!
freePlace
	"The first place on the desktop's grid with no icon at it, left of
	the windows; if there is none, by the In basket, where things come
	to the desktop."
	| p in |
	1 to: 6 do: [:c |
		1 to: 8 do: [:r |
			p := self gridOrigin + ((c - 1 * 88) @ (r - 1 * 76)).
			((self area containsPoint: p + (72 @ 64))
				and: [p x + 72 <= self windowArea left
				and: [(self iconAt: p + (36 @ 24)) == nil]]) ifTrue: [^p]]].
	in := self icons detect: [:i | i object kindName = 'in-basket'] ifNone: [nil].
	in == nil ifTrue: [^self gridOrigin].
	^self keepInArea: in location + (24 @ 24)! !
