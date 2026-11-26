"A start for the files test (see the Makefile), run with --files on an
empty directory: Disk's files, FileStreams, chunks, and a class filed in
from text and out again, then in again from what was filed out."!

Object subclass: #FilesTest
	instanceVariableNames: ''
	classVariableNames: 'Failures'
	poolDictionaries: ''
	category: 'Tests'!

!FilesTest class methodsFor: 'running'!
run
	Failures := 0.
	self disk; chunks; fileInAndOut.
	Failures = 0
		ifTrue: [Transcript show: 'files: all ok'; cr]
		ifFalse: [Transcript show: 'files: '; print: Failures; show: ' failed'; cr]!
disk
	| s |
	self check: 'no files at first' that: Disk fileNames isEmpty.
	Disk at: 'a.txt' put: 'hello'.
	self check: 'a file written is read' that: (Disk contentsOf: 'a.txt') = 'hello'.
	self check: 'and listed' that: Disk fileNames = #('a.txt').
	Disk rename: 'a.txt' to: 'b.txt'.
	self check: 'renamed' that: ((Disk includesKey: 'b.txt') and: [(Disk includesKey: 'a.txt') not]).
	s := FileStream fileNamed: 'c.txt'.
	s nextPutAll: 'one'; cr; nextPutAll: 'two'; close.
	s := FileStream oldFileNamed: 'c.txt'.
	self check: 'a FileStream writes on close, and reads lines' that: s nextLine = 'one' & (s nextLine = 'two') & s atEnd.
	Disk removeKey: 'b.txt'; removeKey: 'c.txt'.
	self check: 'removed' that: Disk fileNames isEmpty!
chunks
	| bang out in |
	bang := String with: (Character value: 33).
	out := WriteStream on: (String new: 4).
	out nextChunkPut: 'a' , bang , 'b'.
	self check: 'a chunk doubles its marks' that: out contents = ('a' , bang , bang , 'b' , bang).
	in := ReadStream on: out contents , '  next' , bang.
	self check: 'and reads back single' that: in nextChunk = ('a' , bang , 'b') & (in nextChunk = 'next')!
fileInAndOut
	| bang source cls |
	bang := String with: (Character value: 33).
	source := 'Object subclass: #FiledIn
	instanceVariableNames: ''x''
	classVariableNames: ''''
	category: ''Tests-Files''' , bang , '

' , bang , 'FiledIn methodsFor: ''testing''' , bang , '
shout
	^''hi' , bang , bang , '''' , bang , '
twice: n
	^n * 2' , bang , ' ' , bang , '

' , bang , 'FiledIn class methodsFor: ''instance creation''' , bang , '
make
	^self new' , bang , ' ' , bang , '
'.
	Disk at: 'FiledIn.st' put: source.
	Disk fileIn: 'FiledIn.st'.
	cls := Smalltalk at: #FiledIn ifAbsent: [nil].
	self check: 'a class filed in' that: cls notNil.
	self check: 'with its methods' that: cls make shout = ('hi' , bang) & ((cls make twice: 21) = 42).
	self check: 'in their protocols' that: (cls organization protocolOf: #shout) == #testing.
	Disk removeKey: 'FiledIn.st'.
	cls fileOut.
	self check: 'filed out' that: (Disk includesKey: 'FiledIn.st').
	cls compile: 'shout ^''changed'''.
	Disk fileIn: 'FiledIn.st'.
	self check: 'and in again, as it was' that: cls make shout = ('hi' , bang).
	Smalltalk fileOutCategory: 'Tests-Files'.
	self check: 'a category filed out' that: ((Disk contentsOf: 'Tests-Files.st') = ((Disk contentsOf: 'FiledIn.st') , (String with: Character lf)))!
check: aString that: aBoolean
	aBoolean == true
		ifTrue: [Transcript show: 'ok: '; show: aString; cr]
		ifFalse: [Transcript show: 'FAIL: '; show: aString; cr. Failures := Failures + 1]! !
