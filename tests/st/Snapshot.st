"A start for the snapshot test (see the Makefile): afresh, it makes a
class, a method and a global, and saves a snapshot; resumed, it shows
they are all still there."!

Object subclass: #SnapshotTest
	instanceVariableNames: ''
	classVariableNames: ''
	poolDictionaries: ''
	category: 'Tests'!

!SnapshotTest class methodsFor: 'running'!
run
	| resumed |
	(Smalltalk includesKey: #Remembered) ifFalse: [
		Object subclass: #Remembered instanceVariableNames: '' classVariableNames: '' category: 'Tests'.
		(Smalltalk at: #Remembered) class compile: 'answer ^42'.
		Smalltalk at: #RememberedList put: (OrderedCollection new add: 'kept'; add: 30 factorial; yourself)].
	resumed := Smalltalk snapshot.
	resumed == true ifTrue: [
		Transcript show: 'resumed: '; print: (Smalltalk at: #Remembered) answer;
			show: ' '; print: (Smalltalk at: #RememberedList) asArray; cr.
		^System quit].
	resumed == false ifTrue: [
		Transcript show: 'snapshot saved'; cr.
		^System quit].
	Transcript show: 'no snapshot'; cr! !
