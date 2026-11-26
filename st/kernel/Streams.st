"Streams, after the Blue Book (chapter 12): ReadStream, WriteStream and
ReadWriteStream on a SequenceableCollection, usually a String, and the
chunks of the file-in format (the Blue Book's, and Balloon's sources):
pieces of text, each ended by an exclamation mark, with any inside it
doubled.

A line ends with a line feed, as in Balloon's texts; Stream>>cr writes
one."!

Object subclass: #Stream
	instanceVariableNames: ''
	classVariableNames: ''
	poolDictionaries: ''
	category: 'Collections-Streams'!

Stream subclass: #PositionableStream
	instanceVariableNames: 'collection position readLimit'
	classVariableNames: ''
	poolDictionaries: ''
	category: 'Collections-Streams'!

PositionableStream subclass: #ReadStream
	instanceVariableNames: ''
	classVariableNames: ''
	poolDictionaries: ''
	category: 'Collections-Streams'!

PositionableStream subclass: #WriteStream
	instanceVariableNames: ''
	classVariableNames: ''
	poolDictionaries: ''
	category: 'Collections-Streams'!

WriteStream subclass: #ReadWriteStream
	instanceVariableNames: ''
	classVariableNames: ''
	poolDictionaries: ''
	category: 'Collections-Streams'!

!Stream methodsFor: 'accessing'!
next
	^self subclassResponsibility!
nextPut: anObject
	^self subclassResponsibility!
nextPutAll: aCollection
	aCollection do: [:each | self nextPut: each].
	^aCollection!
next: anInteger
	"The next anInteger things, or as many as there are."
	| result |
	result := WriteStream on: (self collectionSpecies new: anInteger).
	[result size < anInteger and: [self atEnd not]] whileTrue: [result nextPut: self next].
	^result contents!
do: aBlock
	[self atEnd] whileFalse: [aBlock value: self next]!
atEnd
	^self subclassResponsibility!
collectionSpecies
	^Array! !

!Stream methodsFor: 'character writing'!
cr
	self nextPut: Character lf!
tab
	self nextPut: Character tab!
space
	self nextPut: Character space!
print: anObject
	self nextPutAll: anObject printString!
show: aString
	self nextPutAll: aString! !

!PositionableStream class methodsFor: 'instance creation'!
on: aCollection
	^self new setCollection: aCollection! !

!PositionableStream methodsFor: 'accessing'!
next
	position >= readLimit ifTrue: [^nil].
	position := position + 1.
	^collection at: position!
peek
	position >= readLimit ifTrue: [^nil].
	^collection at: position + 1!
peekFor: anObject
	"Take the next thing if it is anObject, and say whether it was."
	self peek = anObject ifFalse: [^false].
	self next.
	^true!
upTo: anObject
	"The things up to anObject, or to the end; anObject is taken too."
	| start |
	start := position + 1.
	[position < readLimit] whileTrue: [
		position := position + 1.
		(collection at: position) = anObject ifTrue: [^collection copyFrom: start to: position - 1]].
	^collection copyFrom: start to: position!
upToEnd
	| start |
	start := position + 1.
	position := readLimit.
	^collection copyFrom: start to: readLimit!
nextLine
	^self upTo: Character lf!
contents
	^collection copyFrom: 1 to: readLimit!
size
	^readLimit!
collectionSpecies
	^collection species! !

!PositionableStream methodsFor: 'testing'!
atEnd
	^position >= readLimit!
isEmpty
	^readLimit = 0! !

!PositionableStream methodsFor: 'positioning'!
position
	^position!
position: anInteger
	(anInteger between: 0 and: readLimit) ifFalse: [^self error: 'position out of bounds'].
	position := anInteger!
reset
	position := 0!
skip: anInteger
	position := (position + anInteger max: 0) min: readLimit!
skipSeparators
	[self atEnd not and: [self peek isSeparator]] whileTrue: [self next]!
setToEnd
	position := readLimit! !

!PositionableStream methodsFor: 'chunks'!
nextChunk
	"The text up to the next exclamation mark that is not doubled, with
	the doubled ones single; blanks before it are skipped."
	| out c |
	self skipSeparators.
	out := WriteStream on: (String new: 200).
	[self atEnd] whileFalse: [
		c := self next.
		c == $!!
			ifTrue: [(self peekFor: $!!) ifFalse: [^out contents]. out nextPut: $!!]
			ifFalse: [out nextPut: c]].
	^out contents! !

!PositionableStream methodsFor: 'private'!
setCollection: aCollection
	collection := aCollection.
	position := 0.
	readLimit := aCollection size! !

!ReadStream methodsFor: 'accessing'!
nextPut: anObject
	^self error: 'a ReadStream is not written to'! !

!WriteStream class methodsFor: 'instance creation'!
with: aCollection
	"Writing after what aCollection holds."
	^(self on: aCollection) setToEnd! !

!WriteStream methodsFor: 'accessing'!
next
	^self error: 'a WriteStream is not read from'!
nextPut: anObject
	position >= collection size ifTrue: [self grow].
	position := position + 1.
	collection at: position put: anObject.
	position > readLimit ifTrue: [readLimit := position].
	^anObject!
contents
	^collection copyFrom: 1 to: position!
size
	^position! !

!WriteStream methodsFor: 'chunks'!
nextChunkPut: aString
	"aString, with each exclamation mark doubled, and one after it."
	aString do: [:c |
		self nextPut: c.
		c == $!! ifTrue: [self nextPut: $!!]].
	self nextPut: $!!! !

!WriteStream methodsFor: 'private'!
setCollection: aCollection
	collection := aCollection.
	position := 0.
	readLimit := 0!
grow
	| bigger |
	bigger := collection species new: (collection size * 2 max: 16).
	1 to: collection size do: [:i | bigger at: i put: (collection at: i)].
	collection := bigger! !

!ReadWriteStream methodsFor: 'accessing'!
next
	position >= readLimit ifTrue: [^nil].
	position := position + 1.
	^collection at: position!
contents
	^collection copyFrom: 1 to: readLimit! !

!ReadWriteStream methodsFor: 'private'!
setCollection: aCollection
	collection := aCollection.
	position := 0.
	readLimit := aCollection size! !

!SequenceableCollection methodsFor: 'converting'!
readStream
	^ReadStream on: self!
writeStream
	^WriteStream on: self! !
