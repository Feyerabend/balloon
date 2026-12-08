"A start for the sound test (see the Makefile). The native host has no
sound: it writes each note to the console, its time counted from the
first note after the last silence, and the Makefile compares those
lines with tests/sound.expected."!

Object subclass: #SoundTest
	instanceVariableNames: ''
	classVariableNames: 'Failures'
	poolDictionaries: ''
	category: 'Tests'!

!SoundTest class methodsFor: 'running'!
run
	Failures := 0.
	System startProcesses.
	self notes; scale; chord; stopping.
	Failures = 0
		ifTrue: [Transcript show: 'sound: all ok'; cr]
		ifFalse: [Transcript show: 'sound: '; print: Failures; show: ' failed'; cr]!
notes
	| n |
	n := Note pitch: 60 start: 500 length: 250.
	self check: 'a note ends where it begins and lasts' that: n stop = 750.
	self check: 'notes are sorted by when they begin, then by pitch' that:
		((NotePlayer new notes: (Array
			with: (Note pitch: 67 start: 0 length: 1)
			with: (Note pitch: 60 start: 10 length: 1)
			with: (Note pitch: 64 start: 0 length: 1))) notes collect: [:x | x pitch]) = #(64 67 60).
	self check: 'a pitch out of range is refused' that: (Sound note: 128 velocity: 80 at: 0 for: 100) == false.
	self check: 'and a velocity of 0' that: (Sound note: 60 velocity: 0 at: 0 for: 100) == false.
	self check: 'and a length of 0' that: (Sound note: 60 velocity: 80 at: 0 for: 0) == false.
	Sound silence!
scale
	| player t |
	t := System millisecondClock.
	player := Sound scale.
	self check: 'the player plays in a process of its own' that: player isPlaying.
	player waitUntilDone.
	self check: 'and is done when the last note has ended' that: player isPlaying not.
	self check: 'which took about two seconds' that: (System millisecondClock - t between: 2000 and: 2600).
	Sound silence!
chord
	(NotePlayer new notes: (Array
		with: (Note pitch: 67 velocity: 60 start: 0 length: 500)
		with: (Note pitch: 60 velocity: 100 start: 0 length: 1000)
		with: (Note pitch: 64 velocity: 60 start: 0 length: 500)
		with: (Note pitch: 72 velocity: 90 start: 500 length: 500))) play waitUntilDone.
	Sound silence!
stopping
	| player notes |
	notes := Array new: 10.
	1 to: 10 do: [:i | notes at: i put: (Note pitch: 47 + i start: i - 1 * 400 length: 300)].
	player := NotePlayer new notes: notes.
	player play.
	(Delay forMilliseconds: 500) wait.
	player stop.
	self check: 'a player stopped stops' that: player isPlaying not!
check: aString that: aBoolean
	aBoolean == true
		ifTrue: [Transcript show: 'ok: '; show: aString; cr]
		ifFalse: [Transcript show: 'FAIL: '; show: aString; cr. Failures := Failures + 1]! !
