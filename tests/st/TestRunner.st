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
	"Compile every method of the image again with the compiler written in
	Smalltalk, and check it against the bootstrap compiler's. Then
	evaluate every case of aClass twice, as compiled by the bootstrap
	compiler and from its source by Compiler evaluate:, and compare the
	printString of each value with the one expected."
	| recompiled cases failures |
	recompiled := Compiler recompileAll.
	(recompiled at: 2) = 0 ifFalse: [
		Transcript show: 'FAIL: '; print: (recompiled at: 2); show: ' methods differ'; cr.
		^self halt].
	Transcript show: 'ok: '; print: (recompiled at: 1);
		show: ' methods compiled in Smalltalk, each the same as the bootstrap compiler''s'; cr.
	cases := aClass cases.
	failures := 0.
	cases do: [:c |
		failures := failures
			+ (self check: (aClass perform: (c at: 1)) source: (c at: 3) expected: (c at: 2) how: 'bootstrap')
			+ (self check: (Compiler evaluate: (c at: 3)) source: (c at: 3) expected: (c at: 2) how: 'evaluate:')].
	failures = 0 ifFalse: [
		Transcript show: 'FAIL: '; print: failures; show: ' of '; print: cases size * 2; show: ' evaluations'; cr.
		^self halt].
	Transcript show: 'ok: '; print: cases size;
		show: ' expressions evaluated and checked, compiled by each compiler'; cr!
check: value source: source expected: expected how: how
	| result |
	result := value printString.
	result = expected ifTrue: [^0].
	Transcript show: 'FAIL ('; show: how; show: '): '; show: source; show: ' ==> '; show: result;
		show: ', expected '; show: expected; cr.
	^1! !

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
here
	^thisContext printString!
tempsHere: x
	| a b |
	a := 1.
	^thisContext tempNames!
name
	^'one'!
contents
	^contents!
contents: anObject
	contents := anObject! !

!SubProbe methodsFor: 'examples'!
name
	^'two/' , super name! !
