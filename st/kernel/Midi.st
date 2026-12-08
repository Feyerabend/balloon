"MIDI files: the standard file of notes played, read into Notes (their
times in milliseconds) and written from them. A file is a header and
tracks; a track is events, each after a number of ticks from the last;
a quarter note is a number of ticks (the file's division) and lasts as
long as the tempo says, which may change as the file goes. Notes begin
with a note on and end with a note off, or a note on of velocity 0, of
the same key; the channels are kept apart while reading and then
merged. Formats 0 and 1 are read (2, independent tracks, is read as 1);
the file written is format 0, 500 ticks to a quarter at 120 beats a
minute, so that a tick is a millisecond and the Notes come back the
same."!

Object subclass: #MidiFile
	instanceVariableNames: 'notes name tempo meter division in tempos'
	classVariableNames: ''
	poolDictionaries: ''
	category: 'System-Sound'!

!MidiFile class methodsFor: 'instance creation'!
fromString: aString
	"The file whose bytes are aString, read; an error if it is not one."
	^self new read: aString!
notes: aCollection
	^self new setNotes: aCollection asSortedArray!
isMidi: aString
	"Whether aString begins as a MIDI file does."
	^aString size >= 14 and: [(aString copyFrom: 1 to: 4) = 'MThd']! !

!MidiFile methodsFor: 'accessing'!
notes
	"The notes, Notes with their times in milliseconds, in order."
	^notes!
name
	"The name of the first track, if it has one; else nil."
	^name!
name: aString
	name := aString!
tempo
	"Beats a minute, as the file begins (120 if it does not say)."
	^tempo == nil ifTrue: [120] ifFalse: [tempo]!
meter
	"The meter, as the file begins, as an Array of two (#(3 4)); nil if
	it does not say."
	^meter!
duration
	"When the last note ends, in milliseconds."
	^notes inject: 0 into: [:m :n | m max: n stop]! !

!MidiFile methodsFor: 'writing'!
contents
	"The file, as a String of bytes: format 0, a track of the name, the
	tempo, and the notes."
	| events track out |
	events := OrderedCollection new.
	notes do: [:n |
		events add: (Array with: n start with: 1 with: n pitch with: n velocity).
		events add: (Array with: n stop with: 0 with: n pitch with: 0)].
	events := self sort: events by: [:a :b |
		(a at: 1) = (b at: 1) ifTrue: [(a at: 2) <= (b at: 2)] ifFalse: [(a at: 1) < (b at: 1)]].
	track := WriteStream on: (String new: 64).
	name == nil ifFalse: [
		self put: 0 on: track.
		self bytes: #(16rFF 3) on: track.
		self put: name size on: track.
		track nextPutAll: name].
	self put: 0 on: track.
	self bytes: #(16rFF 16r51 3 16r07 16rA1 16r20) on: track.
	self events: events on: track.
	self put: 0 on: track.
	self bytes: #(16rFF 16r2F 0) on: track.
	out := WriteStream on: (String new: 64).
	out nextPutAll: 'MThd'.
	self bytes: #(0 0 0 6  0 0  0 1  16r01 16rF4) on: out.
	out nextPutAll: 'MTrk'.
	self word: track contents size size: 4 on: out.
	out nextPutAll: track contents.
	^out contents!
events: events on: track
	"Note ons and offs (a note on of velocity 0), a tick a millisecond,
	with running status."
	| now |
	now := 0.
	events doWithIndex: [:e :i |
		self put: (e at: 1) - now on: track.
		now := e at: 1.
		i = 1 ifTrue: [self bytes: #(16r90) on: track].
		self bytes: (Array with: (e at: 3) with: (e at: 4)) on: track]! !

!MidiFile methodsFor: 'reading'!
read: aString
	| length format count |
	in := ReadStream on: aString.
	(self class isMidi: aString) ifFalse: [^self error: 'not a MIDI file'].
	in skip: 4.
	length := self word: 4.
	format := self word: 2.
	count := self word: 2.
	division := self word: 2.
	(format > 2 or: [division >= 16r8000 or: [division = 0]]) ifTrue: [
		^self error: 'a MIDI file of a kind not read here'].
	in skip: length - 6.
	tempos := OrderedCollection new.
	notes := OrderedCollection new.
	count timesRepeat: [in atEnd ifFalse: [self readTrack]].
	self timeNotes.
	^self!
readTrack
	"A track: its events, until its end; the notes, in ticks, into notes;
	the tempos into tempos. Chunks not tracks are passed over."
	| id length end tick status pending |
	id := in next: 4.
	length := self word: 4.
	end := in position + length.
	id = 'MTrk' ifFalse: [^in position: end].
	tick := 0.
	status := 0.
	pending := Dictionary new.
	[in position < end] whileTrue: [
		tick := tick + self varlen.
		status := self event: tick status: status pending: pending].
	pending keysDo: [:k |
		(pending at: k) do: [:p | self end: p at: tick]].
	in position: end!
event: tick status: running pending: pending
	"One event at tick: answers the status for the next, which may leave
	its own out (running status)."
	| status b type length data key |
	b := in next value.
	b >= 16r80
		ifTrue: [status := b. b := nil]
		ifFalse: [status := running].
	status = 16rFF ifTrue: [
		type := in next value.
		length := self varlen.
		data := in next: length.
		self meta: type data: data at: tick.
		^running].
	(status = 16rF0 or: [status = 16rF7]) ifTrue: [
		in skip: self varlen.
		^running].
	status < 16r80 ifTrue: [^self error: 'a MIDI event with no status'].
	b == nil ifTrue: [b := in next value].
	type := status // 16 - 8.
	(type = 4 or: [type = 5]) ifTrue: [^status].
	data := in next value.
	key := status \\ 16 * 128 + b.
	(type = 1 and: [data > 0]) ifTrue: [
		(pending at: key ifAbsent: [pending at: key put: OrderedCollection new])
			addLast: (Array with: b with: data with: tick).
		^status].
	(type = 0 or: [type = 1]) ifTrue: [
		(pending at: key ifAbsent: [OrderedCollection new]) isEmpty ifFalse: [
			self end: (pending at: key) removeFirst at: tick]].
	^status!
end: pending at: tick
	"A note on, (key velocity tick), ended at tick."
	notes addLast: (Array with: (pending at: 1) with: (pending at: 2) with: (pending at: 3) with: tick)!
meta: type data: data at: tick
	| t |
	(type = 3 and: [name == nil]) ifTrue: [name := data].
	(type = 16r51 and: [data size = 3]) ifTrue: [
		t := ((data at: 1) value * 65536) + ((data at: 2) value * 256) + (data at: 3) value.
		tick = 0 ifTrue: [tempo := 60000000 // t].
		tempos add: (Array with: tick with: t)].
	(type = 16r58 and: [tick = 0 and: [data size >= 2]]) ifTrue: [
		meter := Array with: (data at: 1) value with: (1 bitShift: (data at: 2) value)]!
timeNotes
	"The notes, (key velocity on off) in ticks, as Notes in milliseconds,
	through the tempos."
	tempos := (self sort: tempos by: [:a :b | (a at: 1) <= (b at: 1)]) asOrderedCollection.
	(tempos isEmpty or: [(tempos first at: 1) > 0]) ifTrue: [
		tempos addFirst: (Array with: 0 with: 500000)].
	notes := (notes collect: [:n | self noteOf: n]) asSortedArray!
noteOf: n
	| on off |
	on := (self milliseconds: (n at: 3)) rounded.
	off := (self milliseconds: (n at: 4)) rounded.
	^Note pitch: (n at: 1) velocity: (n at: 2) start: on length: (off - on max: 1)!
milliseconds: tick
	"The time of tick, through the changes of tempo before it: a Fraction."
	| ms from per |
	ms := 0.
	from := 0.
	per := 500000.
	tempos do: [:t |
		(t at: 1) <= tick ifTrue: [
			ms := ms + ((t at: 1) - from * per / (division * 1000)).
			from := t at: 1.
			per := t at: 2]].
	^ms + (tick - from * per / (division * 1000))! !

!MidiFile methodsFor: 'private'!
setNotes: anArray
	notes := anArray!
word: n
	"The next n bytes, as a number, the high byte first."
	| v |
	v := 0.
	n timesRepeat: [v := v * 256 + in next value].
	^v!
varlen
	"A number of seven bits a byte, the high byte first, all but the
	last with the top bit set."
	| v b |
	v := 0.
	[b := in next value. v := v * 128 + (b bitAnd: 16r7F). b >= 16r80] whileTrue.
	^v!
put: n on: aStream
	"n as a varlen."
	| bytes v |
	bytes := OrderedCollection new.
	v := n.
	bytes addFirst: (v bitAnd: 16r7F).
	v := v bitShift: -7.
	[v > 0] whileTrue: [
		bytes addFirst: ((v bitAnd: 16r7F) bitOr: 16r80).
		v := v bitShift: -7].
	self bytes: bytes on: aStream!
word: n size: k on: aStream
	| bytes v |
	bytes := Array new: k.
	v := n.
	k to: 1 by: -1 do: [:i | bytes at: i put: (v bitAnd: 255). v := v bitShift: -8].
	self bytes: bytes on: aStream!
sort: aCollection by: aBlock
	"The elements of aCollection, an Array, in the order aBlock (a <= b)
	says, the equal in the order they were."
	| a j x |
	a := aCollection asArray.
	2 to: a size do: [:i |
		x := a at: i.
		j := i - 1.
		[j >= 1 and: [(aBlock value: (a at: j) value: x) not]] whileTrue: [
			a at: j + 1 put: (a at: j).
			j := j - 1].
		a at: j + 1 put: x].
	^a!
bytes: aCollection on: aStream
	aCollection do: [:b | aStream nextPut: (Character value: b)]! !
