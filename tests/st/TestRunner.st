"The runner for tests/st/eval.txt, and a few classes for it to call."!

Object subclass: #TestRunner
	instanceVariableNames: ''
	classVariableNames: ''
	poolDictionaries: ''
	category: 'Tests'!

Object subclass: #Probe
	instanceVariableNames: 'contents'
	classVariableNames: 'Counter'
	poolDictionaries: ''
	category: 'Tests'!

Probe subclass: #SubProbe
	instanceVariableNames: ''
	classVariableNames: ''
	poolDictionaries: ''
	category: 'Tests'!

!TestRunner class methodsFor: 'running'!
run: aClass
	"Evaluate every case of aClass, compare the printString of its value
	with the one expected, and report."
	| cases failures result |
	cases := aClass cases.
	failures := 0.
	cases do: [:c |
		result := (aClass perform: (c at: 1)) printString.
		result = (c at: 2) ifFalse: [
			failures := failures + 1.
			Transcript show: 'FAIL: '; show: (c at: 3); show: ' ==> '; show: result;
				show: ', expected '; show: (c at: 2); cr]].
	failures = 0 ifFalse: [
		Transcript show: 'FAIL: '; print: failures; show: ' of '; print: cases size; show: ' expressions'; cr.
		^self halt].
	Transcript show: 'ok: '; print: cases size; show: ' expressions evaluated and checked'; cr! !

!Probe class methodsFor: 'examples'!
find: anObject in: aCollection
	"A non-local return: ^ in the block returns from this method."
	aCollection do: [:each | each = anObject ifTrue: [^'found']].
	^'missing'!
fib: n
	n < 2 ifTrue: [^n].
	^(self fib: n - 1) + (self fib: n - 2)!
bump
	Counter isNil ifTrue: [Counter := 0].
	Counter := Counter + 1.
	^Counter!
escape
	"Answer a block whose home method has returned."
	^[:x | ^x]!
deep: n
	n = 0 ifTrue: [^0].
	^1 + (self deep: n - 1)! !

!Probe methodsFor: 'examples'!
name
	^'one'!
contents
	^contents!
contents: anObject
	contents := anObject! !

!SubProbe methodsFor: 'examples'!
name
	^'two/' , super name! !
