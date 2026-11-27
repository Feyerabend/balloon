"A start for the tutorial's test (see the Makefile): the examples of
docs/TUTORIAL.md and docs/tutorial/*.st, compiled in with the kernel,
are run here, so that the tutorial says what Balloon does."!

Object subclass: #TutorialTest
	instanceVariableNames: ''
	classVariableNames: 'Failures'
	poolDictionaries: ''
	category: 'Tests'!

!TutorialTest class methodsFor: 'running'!
run
	Failures := 0.
	self smalltalk; counter; note.
	Failures = 0
		ifTrue: [Transcript show: 'tutorial: all ok'; cr]
		ifFalse: [Transcript show: 'tutorial: '; print: Failures; show: ' failed'; cr]!
smalltalk
	"Part 2's lines."
	| total n |
	self check: '2 + 3 * 4' that: 2 + 3 * 4 = 20.
	total := 0.
	1 to: 10 do: [:i | total := total + (i * i)].
	self check: 'the sum of the squares' that: total = 385.
	n := 27.
	[n > 1] whileTrue: [n := n even ifTrue: [n // 2] ifFalse: [3 * n + 1]].
	self check: 'the Collatz loop ends' that: n = 1.
	self check: 'collect:' that: (#(1 2 3 4 5) collect: [:x | x * x]) = #(1 4 9 16 25).
	self check: 'select:' that: (#(1 2 3 4 5) select: [:x | x odd]) = #(1 3 5).
	self check: 'detect:' that: (#(1 2 3 4 5) detect: [:x | x > 3]) = 4.
	self check: 'a Fraction' that: (1 / 3) + (1 / 6) = (1 / 2)!
counter
	"Parts 3 and 5: the Counter of docs/tutorial/Counter.st."
	| c |
	c := Counter new.
	c increment; increment.
	self check: 'a counter counts' that: c count = 2.
	self check: 'and shows its lines' that: c lines = #('count: 2').
	c reset.
	self check: 'and is reset' that: c count = 0.
	self check: 'its menu' that: c menu size = 2!
note
	"Part 9: the StarNote of docs/tutorial/StarNote.st."
	| n |
	n := (StarNote named: 'Hello') text: 'A note of my own.'; yourself.
	self check: 'a note keeps its text' that: n text = 'A note of my own.'.
	self check: 'its kind' that: n kindName = 'note'.
	self check: 'its sheet' that: (n properties collect: [:r | r at: 1]) = #('Name' 'Kind' 'Text').
	self check: 'its icon is drawn' that: (StarObject icon: #Note) width = 48.
	self check: 'it is copied as every thing is' that: (n duplicate text = n text and: [n duplicate ~~ n])!
check: aString that: aBoolean
	aBoolean == true
		ifTrue: [Transcript show: 'ok: '; show: aString; cr]
		ifFalse: [Failures := Failures + 1. Transcript show: 'FAIL: '; show: aString; cr]! !
