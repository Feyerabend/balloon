"A start for the MIDI test (see the Makefile), run with --files on a
directory holding the files tools/mkmidi.py makes: ode.mid read and
checked, ode-played.mid read and its notes written out a line each for
the Makefile to compare with ode-played.txt, and a file written and
read back the same."!

Object subclass: #MidiTest
	instanceVariableNames: ''
	classVariableNames: 'Failures'
	poolDictionaries: ''
	category: 'Tests'!

!MidiTest class methodsFor: 'running'!
run
	Failures := 0.
	self exact; played; written; refused; notated; twoHands.
	Failures = 0
		ifTrue: [Transcript show: 'midi: all ok'; cr]
		ifFalse: [Transcript show: 'midi: '; print: Failures; show: ' failed'; cr]!
exact
	| m n |
	m := MidiFile fromString: (Disk contentsOf: 'ode.mid').
	self check: 'a file of format 0 is read: its name, tempo and meter' that:
		m name = 'Ode to Joy' & (m tempo = 120) & (m meter = #(4 4)).
	self check: 'thirty notes, in order' that: m notes size = 30.
	n := m notes first.
	self check: 'the first an E at once, nine tenths of a quarter at 120' that:
		n pitch = 64 & (n start = 0) & (n length = 450) & (n velocity = 80).
	n := m notes last.
	self check: 'the last a C after fifteen seconds, nine tenths of a half' that:
		n pitch = 60 & (n start = 15000) & (n length = 900).
	self check: 'the dotted quarter and the eighth' that:
		((m notes copyFrom: 13 to: 14) collect: [:x | x length]) = #(675 225)!
played
	| m |
	m := MidiFile fromString: (Disk contentsOf: 'ode-played.mid').
	self check: 'a file of format 1, two tracks, running status, offs as ons: thirty notes' that:
		m notes size = 30.
	self check: 'the same tune' that:
		(m notes collect: [:x | x pitch]) =
			((MidiFile fromString: (Disk contentsOf: 'ode.mid')) notes collect: [:x | x pitch]).
	m notes do: [:x |
		Transcript show: 'midi: '; print: x pitch; show: ' '; print: x velocity;
			show: ' '; print: x start; show: ' '; print: x length; cr]!
written
	| notes m back ok |
	notes := Array
		with: (Note pitch: 60 velocity: 90 start: 0 length: 500)
		with: (Note pitch: 64 velocity: 70 start: 0 length: 1000)
		with: (Note pitch: 67 velocity: 50 start: 500 length: 300)
		with: (Note pitch: 60 velocity: 100 start: 500 length: 20000).
	m := MidiFile notes: notes.
	m name: 'A chord'.
	Disk at: 'chord.mid' put: m contents.
	back := MidiFile fromString: (Disk contentsOf: 'chord.mid').
	ok := back name = 'A chord' & (back notes size = 4).
	ok ifTrue: [
		m notes doWithIndex: [:a :i | | b |
			b := back notes at: i.
			ok := ok & (a pitch = b pitch) & (a velocity = b velocity) & (a start = b start) & (a length = b length)]].
	self check: 'a file written is read back the same' that: ok.
	self check: 'and a key held over another of the same' that: (back notes collect: [:x | x stop]) = #(500 1000 20500 800)!
refused
	self check: 'what is not a MIDI file is not one' that: (MidiFile isMidi: 'P4 336 432') not!
notated
	"Both files notated on a grid of eighths: the tune as written, from
	the one played unevenly and slowing at the end, too."
	| exact played eighths |
	exact := StarScore fromMidi: (MidiFile fromString: (Disk contentsOf: 'ode.mid')) named: 'exact'.
	played := StarScore fromMidi: (MidiFile fromString: (Disk contentsOf: 'ode-played.mid')) named: 'played'.
	self check: 'notated, nothing left out of chords' that: exact notate = 0 & (played notate = 0).
	eighths := #(2 2 2 2 2 2 2 2 2 2 2 2 3 1 4 2 2 2 2 2 2 2 2 2 2 2 2 3 1 4).
	self check: 'the file written exactly, notated: the tune as written' that:
		(exact items collect: [:i | i duration * 8]) = eighths &
		((exact items collect: [:i | i pitch]) = ((MidiFile fromString: (Disk contentsOf: 'ode.mid')) notes collect: [:n | n pitch])).
	self check: 'the file played, notated: the same, its beat followed as it slows' that:
		(played items collect: [:i | i duration * 8]) = eighths &
		((played items collect: [:i | i pitch]) = (exact items collect: [:i | i pitch])).
	self check: 'eight bars of four quarters' that: played totalDuration = 8!
twoHands
	"The file for two hands: on the piano's staves, the tune in the right
	hand, the chords in the left."
	| s right left |
	s := StarScore fromMidi: (MidiFile fromString: (Disk contentsOf: 'ode-hands.mid')) named: 'hands'.
	self check: 'a file for two hands is given the piano''s staves' that: s isPiano.
	self check: 'notated: nine chords, all the left hand''s' that: s notate = 9.
	right := s voices at: 1.
	left := s voices at: 2.
	self check: 'the right hand the tune' that:
		(right collect: [:i | i duration * 8]) = #(2 2 2 2 2 2 2 2 2 2 2 2 3 1 4 2 2 2 2 2 2 2 2 2 2 2 2 3 1 4).
	self check: 'the left hand a chord a bar, two in the last' that:
		(left collect: [:i | i duration]) = (#(1 1 1 1 1 1 1) , (Array with: 1 / 2 with: 1 / 2)) &
		((left collect: [:i | i pitches]) first = #(48 55)) & ((left collect: [:i | i pitches]) last = #(48 55)).
	self check: 'the two hands played together' that:
		(s notes select: [:n | n start = 0]) size = 3! !

!MidiTest class methodsFor: 'private'!
check: aString that: aBoolean
	aBoolean == true
		ifTrue: [Transcript show: 'ok: '; show: aString; cr]
		ifFalse: [Transcript show: 'FAIL: '; show: aString; cr. Failures := Failures + 1]! !
