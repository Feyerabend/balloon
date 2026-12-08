"Sound: notes played by the host, and a player that plays a list of them
in a process of its own. A note is a pitch (a MIDI key number: 60 is
the middle C, 69 the A of 440 Hz), a velocity (1 to 127), when it
begins and how long it lasts, in milliseconds. The host is told of each
note a little before it is due (Lead), with the time on the machine's
clock at which it is to begin, so that the rhythm does not depend on
how the machine's slices fall. In the browser the notes are heard (once
the page has been clicked or typed into); natively they are written to
the console."!

Object subclass: #Sound
	instanceVariableNames: ''
	classVariableNames: ''
	poolDictionaries: ''
	category: 'System-Sound'!

Object subclass: #Note
	instanceVariableNames: 'pitch velocity start length'
	classVariableNames: ''
	poolDictionaries: ''
	category: 'System-Sound'!

Object subclass: #NotePlayer
	instanceVariableNames: 'notes process'
	classVariableNames: 'Lead Playing'
	poolDictionaries: ''
	category: 'System-Sound'!

!Sound class methodsFor: 'playing'!
play: pitch for: milliseconds
	"Play a note now."
	^self note: pitch velocity: 80 at: System millisecondClock for: milliseconds!
note: pitch velocity: velocity at: milliseconds for: length
	"Have the host play a note at a time on the machine's clock (a time
	passed is now). Answers the receiver, or false if the host has no
	sound or the note is not one (a pitch from 0 to 127, a velocity
	from 1 to 127, a length of at least a millisecond)."
	<primitive: 161>
	^false!
silence
	"Stop every note, sounding or still to come."
	<primitive: 162>
	^false!
scale
	"The scale of C major, up, an eighth note each at 120 beats a minute."
	| notes |
	notes := Array new: 8.
	#(60 62 64 65 67 69 71 72) doWithIndex: [:pitch :i |
		notes at: i put: (Note pitch: pitch start: i - 1 * 250 length: 230)].
	^NotePlayer new notes: notes; play! !

!Note class methodsFor: 'instance creation'!
pitch: pitch start: start length: length
	^self pitch: pitch velocity: 80 start: start length: length!
pitch: pitch velocity: velocity start: start length: length
	^self new setPitch: pitch velocity: velocity start: start length: length! !

!Note methodsFor: 'accessing'!
pitch
	^pitch!
velocity
	^velocity!
start
	"When it begins, in milliseconds from the beginning of the music."
	^start!
length
	^length!
stop
	"When it ends."
	^start + length! !

!Note methodsFor: 'comparing'!
<= aNote
	"Earlier, or as early and as low or lower; for sorting."
	start = aNote start ifTrue: [^pitch <= aNote pitch].
	^start < aNote start! !

!Note methodsFor: 'printing'!
printOn: aStream
	aStream nextPutAll: 'a Note '; print: pitch; nextPutAll: ' at '; print: start;
		nextPutAll: ' for '; print: length! !

!Note methodsFor: 'private'!
setPitch: p velocity: v start: s length: l
	pitch := p.
	velocity := v.
	start := s.
	length := l! !

!NotePlayer class methodsFor: 'instance creation'!
new
	Lead == nil ifTrue: [Lead := 200].
	^self basicNew setNotes: #()!
lead
	"How long before a note is due the host is told of it, in milliseconds."
	^Lead!
lead: milliseconds
	Lead := milliseconds!
playing
	"The players playing now."
	Playing == nil ifTrue: [Playing := OrderedCollection new].
	^Playing!
stopAll
	"Stop every player; answer whether one was playing."
	| was |
	was := self playing asArray.
	was do: [:p | p stop].
	^was isEmpty not!
forget: aPlayer
	| kept |
	kept := OrderedCollection new.
	self playing do: [:p | p == aPlayer ifFalse: [kept add: p]].
	Playing := kept! !

!NotePlayer methodsFor: 'accessing'!
notes
	^notes!
notes: aCollection
	notes := aCollection asSortedArray! !

!NotePlayer methodsFor: 'playing'!
play
	"Play the notes in a process of its own, and answer the receiver at
	once. Playing again first stops what is playing."
	self stop.
	NotePlayer playing add: self.
	process := [self playNotes. process := nil. NotePlayer forget: self] newProcess.
	process priority: Processor userInterruptPriority.
	process resume!
stop
	"Stop playing, and silence what was sent."
	| p |
	p := process.
	process := nil.
	NotePlayer forget: self.
	p == nil ifFalse: [p terminate. Sound silence]!
isPlaying
	^process notNil!
waitUntilDone
	"Wait (letting other processes run) until the notes have all been
	sent and the last has ended."
	[process notNil] whileTrue: [System yield]! !

!NotePlayer methodsFor: 'private'!
setNotes: anArray
	notes := anArray!
playNotes
	"Send each note Lead milliseconds before it is due, with the time it
	is due; then wait until the last has ended."
	| begin end |
	begin := System millisecondClock + Lead.
	end := begin.
	notes do: [:n |
		self waitUntil: begin + n start - Lead.
		Sound note: n pitch velocity: n velocity at: begin + n start for: n length.
		end := end max: begin + n stop].
	self waitUntil: end!
waitUntil: milliseconds
	| now |
	now := System millisecondClock.
	now < milliseconds ifTrue: [(Delay forMilliseconds: milliseconds - now) wait]! !
