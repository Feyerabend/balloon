"Record files (S3b), as the Star had them: records of named fields, a
small database of one table. The window shows them as a table; a record
is edited on its property sheet, a row a field. The file's own sheet
says how the table is sorted, and which records it shows: a condition in
Smalltalk, in which the field names are the record's values (amount >
1000), as in a document's formulas. SELECT makes the records shown a
file of their own.

A document copied or moved to a record file is filled in from each
record shown: its fields named as the file's fields take the record's
values, and its formulas work out the rest. The documents come in a
folder on the desktop, which can go to the printer. This is how the
Star made a letter to each name on a list; VERK, on the ABC 802, kept
text and calculation in one, and here the two meet.

A value is kept as it was typed, a String; where a number is wanted (in
a formula, a condition, a sort), one that reads as a number is that
number, exactly."!

StarObject subclass: #StarRecordFile
	instanceVariableNames: 'fields records index sort condition conditionField'
	classVariableNames: ''
	poolDictionaries: ''
	category: 'Star-Records'!

Object subclass: #StarRecordLooks
	instanceVariableNames: 'file record'
	classVariableNames: ''
	poolDictionaries: ''
	category: 'Star-Records'!

View subclass: #StarTableView
	instanceVariableNames: 'top'
	classVariableNames: ''
	poolDictionaries: ''
	category: 'Star-Records'!

Controller subclass: #StarTableController
	instanceVariableNames: ''
	classVariableNames: ''
	poolDictionaries: ''
	category: 'Star-Records'!

!StarRecordFile class methodsFor: 'instance creation'!
named: aString fields: anArray
	^(self named: aString) setFields: anArray! !

!StarRecordFile class methodsFor: 'values'!
valueOf: aString
	"aString as a number, exactly, if it reads as one (digits, perhaps a
	minus and a point); else aString."
	| s neg n k |
	s := aString.
	s isEmpty ifTrue: [^s].
	neg := (s at: 1) = $-.
	neg ifTrue: [s := s copyFrom: 2 to: s size].
	s isEmpty ifTrue: [^aString].
	n := 0.
	k := nil.
	s do: [:c |
		c = $.
			ifTrue: [k == nil ifFalse: [^aString]. k := 0]
			ifFalse: [
				c isDigit ifFalse: [^aString].
				n := n * 10 + (c value - 48).
				k == nil ifFalse: [k := k + 1]]].
	(k notNil and: [k = 0]) ifTrue: [^aString].
	k == nil ifFalse: [n := n / (10 raisedTo: k)].
	neg ifTrue: [^n negated].
	^n!
literal: aString
	"A Smalltalk literal for a value: a number as it prints, else a
	string."
	| v |
	v := self valueOf: aString.
	v isString ifTrue: [^v printString].
	v isInteger ifTrue: [^v printString].
	^'(' , v numerator printString , ' / ' , v denominator printString , ')'! !

!StarRecordFile methodsFor: 'accessing'!
fields
	"The names of the fields, in order: each a word, as a Smalltalk
	variable's."
	fields == nil ifTrue: [fields := #()].
	^fields!
records
	"Each an Array of Strings, a field each."
	records == nil ifTrue: [records := OrderedCollection new].
	^records!
add: anArray
	self records addLast: anArray.
	self changed: #table.
	^anArray!
iconKind
	^#RecordFile!
kindName
	^'record file'!
sort
	"The field the table is sorted by, or '(as entered)'."
	sort == nil ifTrue: [^'(as entered)'].
	^sort!
sort: aString
	sort := aString.
	index := nil.
	self changed: #table!
condition
	"A Smalltalk condition on the fields, or empty: which records show."
	condition == nil ifTrue: [^''].
	^condition!
condition: aString
	condition := aString.
	conditionField := nil.
	index := nil.
	self changed: #table!
fieldsString
	| s |
	s := ''.
	self fields do: [:f | s := s isEmpty ifTrue: [f] ifFalse: [s , ', ' , f]].
	^s!
fieldsString: aString
	"New names for the fields, in order, separated by commas or spaces:
	the records keep their values by place, and are made as long."
	| names |
	names := (aString collect: [:c | c = $, ifTrue: [Character space] ifFalse: [c]]) substrings.
	self setFields: names asArray.
	records := (self records collect: [:r | self fit: r]) asOrderedCollection.
	self changed: #table!
countString
	^self shown size printString , ' of ' , self records size printString , ' records'! !

!StarRecordFile methodsFor: 'properties'!
properties
	^Array
		with: #('Name' #name #text)
		with: #('Fields' #fieldsString #text)
		with: (Array with: 'Sort' with: #sort with: #choice with: (#('(as entered)') , self fields))
		with: #('Select' #condition #text)
		with: #('Shows' #countString #info)!
changeAll: pairs
	"From the sheet: all at once, and one thing for UNDO, records and all."
	| old |
	old := Array with: name with: fields with: (self records collect: [:r | r copy]) with: sort with: condition.
	pairs do: [:p | self propertyAt: (p at: 1) put: (p at: 2)].
	self desktop setUndo: [
		name := old at: 1.
		fields := old at: 2.
		records := old at: 3.
		sort := old at: 4.
		condition := old at: 5.
		conditionField := nil.
		self changed: #table].
	self conditionError == nil ifFalse: [
		self desktop say: 'The condition of ' , name , ': ' , self conditionError , '.']! !

!StarRecordFile methodsFor: 'testing'!
canHold: aStarObject
	^aStarObject isKindOf: StarDocument!
keepsWhatItReceives
	"A document copied or moved here is filled in from the records, and
	goes back where it was."
	^false! !

!StarRecordFile methodsFor: 'showing'!
shown
	"The records the table shows: those the condition is true of, in the
	sort's order."
	| out k |
	out := self records select: [:r | self passes: r].
	k := self fields indexOf: self sort.
	k = 0 ifTrue: [^out asArray].
	^self sorted: out asArray by: k!
passes: aRecord
	| f v |
	self condition isEmpty ifTrue: [^true].
	f := self conditionField.
	v := f evaluateWith: ((f namesIn: self namesDictionary) collect: [:n | self value: n of: aRecord])
		names: (f namesIn: self namesDictionary).
	^v == true!
conditionField
	"The condition, as a field's formula: compiled once, and run with its
	errors answered."
	conditionField == nil ifTrue: [
		conditionField := StarField named: 'select' formula: self condition format: ''].
	^conditionField!
conditionError
	"What is wrong with the condition, or nil."
	| f v |
	self condition isEmpty ifTrue: [^nil].
	self records isEmpty ifTrue: [^nil].
	f := self conditionField.
	v := f evaluateWith: ((f namesIn: self namesDictionary) collect: [:n | self value: n of: self records first])
		names: (f namesIn: self namesDictionary).
	v isFieldError ifTrue: [^v message].
	(v == true or: [v == false]) ifFalse: [^'the condition is not true or false'].
	^nil!
namesDictionary
	| d |
	d := Dictionary new.
	self fields do: [:f | d at: f put: f].
	^d!
value: aName of: aRecord
	^StarRecordFile valueOf: (aRecord at: (self fields indexOf: aName))!
sorted: anArray by: k
	"Sorted by field k: numbers as numbers, before words."
	| a j x |
	a := anArray copy.
	2 to: a size do: [:i |
		x := a at: i.
		j := i - 1.
		[j >= 1 and: [self is: (x at: k) before: ((a at: j) at: k)]] whileTrue: [
			a at: j + 1 put: (a at: j).
			j := j - 1].
		a at: j + 1 put: x].
	^a!
is: aString before: another
	| a b |
	a := StarRecordFile valueOf: aString.
	b := StarRecordFile valueOf: another.
	(a isNumber and: [b isNumber]) ifTrue: [^a < b].
	a isNumber ifTrue: [^true].
	b isNumber ifTrue: [^false].
	^a < b!
chosen
	"The record chosen in the table, or nil."
	| s |
	s := self shown.
	(index == nil or: [index > s size or: [index < 1]]) ifTrue: [^nil].
	^s at: index!
index
	^index!
index: i
	index := i.
	self changed: #index! !

!StarRecordFile methodsFor: 'merging'!
receive: aDocument on: aDesktop
	"A document from each record shown, in a folder on the desktop."
	| folder s |
	s := self shown.
	s isEmpty ifTrue: [^name , ' shows no records: nothing to fill in.'].
	folder := StarFolder named: aDocument name , ' for ' , name.
	s doWithIndex: [:r :i | folder add: (self merge: aDocument with: r)].
	aDesktop add: folder at: (aDesktop placeNear: self).
	^'Filled in ' , aDocument name , ' from ' , s size printString , ' records of ' , name ,
		': the folder ' , folder name , ' is on the desktop.'!
merge: aDocument with: aRecord
	"A copy of aDocument, its fields named as the file's fields given the
	record's values; its name has the first field's value after it."
	| d k |
	d := aDocument duplicate.
	d name: aDocument name , ', ' , (aRecord isEmpty ifTrue: [''] ifFalse: [aRecord at: 1]).
	d richText fields do: [:f |
		k := self fields indexOf: f name.
		k > 0 ifTrue: [f formula: (StarRecordFile literal: (aRecord at: k))]].
	^d! !

!StarRecordFile methodsFor: 'windows'!
window
	"The table: choose a record, then OPEN or PROPS for its sheet,
	DELETE to delete it; New makes one; Select makes the records shown a
	file of their own; Props, with none chosen, is the file's sheet."
	| v |
	v := StarWindow on: self commands: #(('New' #newRecord:) ('Select' #select:) ('Props' #props) ('Close' #close)).
	v addSubView: (StarTableView new model: self; yourself).
	^v!
newRecord: aController
	| r |
	r := self add: (self fit: #()).
	self condition: ''.
	self sort: '(as entered)'.
	self index: self records size.
	self desktop setUndo: [records := (self records reject: [:x | x == r]) asOrderedCollection. self changed: #table].
	StarPropertySheet openOn: (StarRecordLooks on: self record: r)!
select: aController
	"The records shown, sorted, as a new record file, beside this one."
	| f d |
	f := StarRecordFile named: name , ' selected' fields: self fields copy.
	self shown do: [:r | f add: r copy].
	d := self desktop.
	d add: f at: (d placeNear: self).
	d setUndo: nil.
	d say: 'The ' , f records size printString , ' records shown are in ' , f name , ', on the desktop.'! !

!StarRecordFile methodsFor: 'commands in windows'!
starOpenIn: aController
	self starPropsIn: aController!
starPropsIn: aController
	| r |
	r := self chosen.
	r == nil ifTrue: [^StarPropertySheet openOn: self].
	StarPropertySheet openOn: (StarRecordLooks on: self record: r)!
starDeleteIn: aController
	| r d |
	r := self chosen.
	d := self desktop.
	r == nil ifTrue: [^d say: 'Choose a record in ' , name , ' to DELETE it.'].
	records := (self records reject: [:x | x == r]) asOrderedCollection.
	index := nil.
	self changed: #table.
	d remember: #delete.
	d setUndo: [self add: r].
	d say: 'Deleted a record from ' , name , '. UNDO brings it back.'!
starAgainIn: aController
	(self desktop lastCommandIs: #delete) ifTrue: [^self starDeleteIn: aController].
	self desktop say: 'AGAIN, in a record file, is DELETE again.'! !

!StarRecordFile methodsFor: 'copying'!
duplicate
	| f |
	f := StarRecordFile named: name fields: self fields copy.
	self records do: [:r | f add: r copy].
	f sort: self sort; condition: self condition.
	^f! !

!StarRecordFile methodsFor: 'private'!
setFields: anArray
	fields := anArray!
fit: aRecord
	"aRecord as long as the fields: cut, or with empty values."
	| r |
	r := Array new: self fields size.
	1 to: r size do: [:i | r at: i put: (i <= aRecord size ifTrue: [aRecord at: i] ifFalse: [''])].
	^r! !

!StarRecordLooks class methodsFor: 'instance creation'!
on: aRecordFile record: anArray
	^self new setFile: aRecordFile record: anArray! !

!StarRecordLooks methodsFor: 'property sheets'!
name
	^'a record of ' , file name!
sheetKey
	^record!
sheetLabel
	^'Record in ' , file name!
properties
	^file fields collect: [:f | Array with: f with: f asSymbol with: #text]!
propertyAt: aSymbol
	| k |
	k := file fields indexOf: aSymbol asString.
	k = 0 ifTrue: [^''].
	^record at: k!
propertyAt: aSymbol put: aString
	| k |
	k := file fields indexOf: aSymbol asString.
	k = 0 ifFalse: [record at: k put: aString].
	file changed: #table! !

!StarRecordLooks methodsFor: 'private'!
setFile: aRecordFile record: anArray
	file := aRecordFile.
	record := anArray! !

!StarTableView methodsFor: 'accessing'!
defaultControllerClass
	^StarTableController!
top
	top == nil ifTrue: [top := 0].
	^top!
scroll: rows
	top := ((self top + rows) min: model shown size - 1) max: 0.
	self display! !

!StarTableView methodsFor: 'layout'!
rowHeight
	^StrikeFont default height + 3!
columnWidths
	"Each column as wide as its widest value, or its name; at most 130."
	| s widths w |
	s := model shown.
	widths := Array new: model fields size.
	1 to: widths size do: [:k |
		w := StrikeFont bold widthOf: (model fields at: k).
		s do: [:r | w := w max: (StrikeFont default widthOf: (r at: k))].
		widths at: k put: ((w + 12) min: 130)].
	^widths!
rowAt: aPoint
	"The place in the shown records of the row at aPoint, or 0."
	| i |
	i := aPoint y - (frame top + 4 + self rowHeight + 3) // self rowHeight + 1 + self top.
	(i between: 1 and: model shown size) ifFalse: [^0].
	^i! !

!StarTableView methodsFor: 'displaying'!
displayView
	"A row of the field names, a line, then a row for each record shown,
	numbers to the right; the chosen one reversed."
	| box widths x y s v left |
	box := self insideFrame.
	Display fillWhite: box.
	widths := self columnWidths.
	left := frame left + 6.
	x := left.
	model fields doWithIndex: [:f :k |
		StrikeFont bold displayString: f on: Display at: x @ (frame top + 4) clippingBox: box rule: Form paint.
		x := x + (widths at: k)].
	y := frame top + 4 + self rowHeight.
	Display fillBlack: ((left @ (y + 1) corner: (x min: box right) @ (y + 2)) intersect: box).
	y := y + 3.
	s := model shown.
	self top + 1 to: s size do: [:i |
		y + self rowHeight <= box bottom ifTrue: [
			x := left.
			(s at: i) doWithIndex: [:value :k |
				v := StarRecordFile valueOf: value.
				StrikeFont default displayString: value on: Display
					at: (v isNumber
						ifTrue: [x + (widths at: k) - 12 - (StrikeFont default widthOf: value)]
						ifFalse: [x]) @ (y + 1)
					clippingBox: box rule: Form paint.
				x := x + (widths at: k)].
			i = model index ifTrue: [
				Display reverse: ((left - 2) @ y corner: ((x min: box right) @ (y + self rowHeight)))]].
		y := y + self rowHeight].
	s isEmpty ifTrue: [
		StrikeFont default displayString: (model records isEmpty
			ifTrue: ['No records yet: New makes one.']
			ifFalse: ['No record is true of the condition on the file''s sheet.'])
			on: Display at: left @ y clippingBox: box rule: Form paint]! !

!StarTableView methodsFor: 'updating'!
update: aParameter
	((aParameter == #table or: [aParameter == #index]) and: [frame notNil]) ifTrue: [self display]! !

!StarTableController methodsFor: 'control'!
controlActivity
	| key |
	(Sensor anyButtonPressed and: [view topView controller starButton]) ifTrue: [^self].
	Sensor blueButtonPressed ifTrue: [^view topView controller blueButtonActivity].
	Sensor redButtonPressed ifTrue: [^self redButtonActivity].
	Sensor anyButtonPressed ifTrue: [^Sensor waitNoButton].
	key := Sensor keyboard.
	key == nil ifFalse: [self typed: key]!
redButtonActivity
	"Choose the record let go on; the chosen one again, its sheet."
	| i |
	Sensor waitNoButton.
	i := view rowAt: Sensor mousePoint.
	i = 0 ifTrue: [^model index: nil].
	i = model index ifTrue: [^model starPropsIn: view topView controller].
	model index: i!
typed: aCharacter
	| code |
	code := aCharacter value.
	code = 17 ifTrue: [^view scroll: -3].
	code = 18 ifTrue: [^view scroll: 3].
	code = 13 ifTrue: [^view topView controller starKey: 128].
	(code = 8 or: [code = 127]) ifTrue: [^view topView controller starKey: 132].
	(code between: 128 and: 135) ifTrue: [^view topView controller starKey: code]! !
