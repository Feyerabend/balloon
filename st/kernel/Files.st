"Files: a flat directory of named Strings, kept by the host. In the
browser they are in IndexedDB, beside the saved image but apart from it,
so that forgetting the image keeps them; natively, they are the files of
the directory given by --files. A file is read and written whole.

Disk is the one FileDirectory, as in Smalltalk-80. FileStream is a
ReadWriteStream on a file's contents, written back when closed. fileIn
and fileOut use the Blue Book's chunk format, which Balloon's sources are
in: so a class filed out of one Balloon is filed into another, and the
sources in st/ can be dropped on the page and filed in."!

Object subclass: #FileDirectory
	instanceVariableNames: ''
	classVariableNames: ''
	poolDictionaries: ''
	category: 'Files-Abstract'!

ReadWriteStream subclass: #FileStream
	instanceVariableNames: 'name directory'
	classVariableNames: ''
	poolDictionaries: ''
	category: 'Files-Abstract'!

Object subclass: #ClassCategoryReader
	instanceVariableNames: 'class category'
	classVariableNames: ''
	poolDictionaries: ''
	category: 'Files-Abstract'!

Smalltalk at: #Disk put: FileDirectory new!

!FileDirectory methodsFor: 'accessing'!
fileNames
	"The names of the files, sorted."
	^(self linesOf: self primNames) asSortedArray!
includesKey: aString
	^self fileNames includes: aString!
contentsOf: aString
	"The contents of the file named aString, as a String."
	^self primRead: aString!
at: aString put: contents
	"Make the file named aString, or replace it, with contents, a String."
	(self primWrite: aString contents: contents) ifFalse: [^self error: 'cannot write the file ' , aString].
	^contents!
removeKey: aString
	(self primDelete: aString) ifFalse: [^self error: 'there is no file ' , aString].
	^aString!
rename: aString to: newName
	(self primRename: aString to: newName) ifFalse: [
		^self error: 'cannot rename ' , aString , ' to ' , newName].
	^newName!
export: aString
	"Give the file to the person at the computer: in the browser, as a
	download."
	(self primExport: aString) ifFalse: [^self error: 'cannot export ' , aString].
	^aString!
print: aString
	"Print the file, a page image (.pbm), on the printer of the person at
	the computer: in the browser, by its print dialog."
	(self primPrint: aString) ifFalse: [^self error: 'cannot print ' , aString].
	^aString! !

!FileDirectory methodsFor: 'file in'!
fileIn: aString
	"Evaluate the file named aString, as the chunks of the Blue Book's
	file-in format."
	^(ReadStream on: (self contentsOf: aString)) fileIn! !

!FileDirectory methodsFor: 'printing'!
printString
	^'Disk'! !

!FileDirectory methodsFor: 'private'!
linesOf: aString
	| lines in line |
	lines := OrderedCollection new.
	in := ReadStream on: aString.
	[in atEnd] whileFalse: [
		line := in nextLine.
		line isEmpty ifFalse: [lines add: line]].
	^lines asArray!
primNames
	<primitive: 150>
	^''!
primRead: aString
	<primitive: 151>
	^self error: 'there is no file ' , aString printString!
primWrite: aString contents: contents
	<primitive: 152>
	^false!
primDelete: aString
	<primitive: 153>
	^false!
primRename: aString to: newName
	<primitive: 154>
	^false!
primExport: aString
	<primitive: 155>
	^false!
primPrint: aString
	<primitive: 158>
	^false! !

!FileStream class methodsFor: 'instance creation'!
fileNamed: aString
	"A stream on the file named aString, empty if there is none yet."
	^self on: ((Disk includesKey: aString) ifTrue: [Disk contentsOf: aString] ifFalse: [String new: 0])
		named: aString!
oldFileNamed: aString
	^self on: (Disk contentsOf: aString) named: aString!
newFileNamed: aString
	^self on: (String new: 0) named: aString!
on: aString named: name
	^(self on: aString) setName: name directory: Disk!
fileIn: aString
	^Disk fileIn: aString! !

!FileStream methodsFor: 'accessing'!
name
	^name!
close
	"Write the contents back to the file."
	directory at: name put: self contents! !

!FileStream methodsFor: 'printing'!
printString
	^'a FileStream on ' , name printString! !

!FileStream methodsFor: 'private'!
setName: aString directory: aFileDirectory
	name := aString.
	directory := aFileDirectory! !

!PositionableStream methodsFor: 'file in'!
fileIn
	"Evaluate each chunk; a chunk that answers a ClassCategoryReader
	(Foo methodsFor: 'protocol') compiles the chunks after it into its
	class, up to an empty one. Answer the value of the last."
	| chunk value |
	[self skipSeparators. self atEnd] whileFalse: [
		chunk := self nextChunk.
		chunk isEmpty ifFalse: [
			value := Compiler evaluate: chunk.
			(value isKindOf: ClassCategoryReader) ifTrue: [value scanFrom: self]]].
	^value! !

!ClassDescription methodsFor: 'file in and out'!
methodsFor: aString
	"For fileIn: a reader of the methods that follow, into aString."
	^ClassCategoryReader new setClass: self category: aString!
fileOutMethodsOn: aStream
	"Each protocol's methods, as chunks after a methodsFor: chunk."
	self organization protocolNames do: [:protocol |
		aStream cr; nextPut: $!!; nextPutAll: self name , ' methodsFor: ' , protocol asString printString; nextPut: $!!.
		(self organization selectorsIn: protocol) do: [:sel |
			aStream cr; nextChunkPut: (self sourceCodeAt: sel)].
		aStream nextPutAll: ' !!'; cr]! !

!Class methodsFor: 'file in and out'!
fileOutOn: aStream
	"The definition, then the methods of the class and of its metaclass."
	aStream nextChunkPut: self definition; cr.
	self fileOutMethodsOn: aStream.
	self class fileOutMethodsOn: aStream!
fileOut
	"The receiver, in a file of its name and .st."
	| out |
	out := WriteStream on: (String new: 1000).
	self fileOutOn: out.
	Disk at: self name , '.st' put: out contents.
	Transcript show: self name , ' filed out to ' , self name , '.st'; cr! !

!SystemDictionary methodsFor: 'file out'!
fileOutCategory: aString
	"The classes of a category, in the order they were defined, in a file
	of its name and .st."
	| out name |
	out := WriteStream on: (String new: 4000).
	(SystemOrganization at: aString asSymbol ifAbsent: [#()]) do: [:className |
		(self at: className) fileOutOn: out.
		out cr].
	name := aString , '.st'.
	Disk at: name put: out contents.
	Transcript show: aString , ' filed out to ' , name; cr.
	^name! !

!ClassCategoryReader methodsFor: 'reading'!
scanFrom: aStream
	"Compile the chunks up to an empty one into the class."
	| chunk |
	[chunk := aStream nextChunk. chunk isEmpty] whileFalse: [
		class compile: chunk classified: category]! !

!ClassCategoryReader methodsFor: 'private'!
setClass: aClass category: aString
	class := aClass.
	category := aString! !
