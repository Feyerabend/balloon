"The compiler, in Smalltalk: Scanner, Parser, parse nodes and Compiler,
which turns a method's source into a CompiledMethod of the Blue Book's
bytecodes. It follows tools/stc.py, the bootstrap compiler, step for step,
so that the two make the same methods: at boot (System startUp) this one
compiles every method in the image again from its source, checks that the
result is the method stc.py made, and installs it."!

Object subclass: #Token
	instanceVariableNames: 'kind value start stop'
	classVariableNames: ''
	poolDictionaries: ''
	category: 'System-Compiler'!

Object subclass: #Scanner
	instanceVariableNames: 'source position'
	classVariableNames: ''
	poolDictionaries: ''
	category: 'System-Compiler'!

Object subclass: #Parser
	instanceVariableNames: 'tokens index'
	classVariableNames: ''
	poolDictionaries: ''
	category: 'System-Compiler'!

Object subclass: #ParseNode
	instanceVariableNames: 'start stop'
	classVariableNames: ''
	poolDictionaries: ''
	category: 'System-Compiler'!

ParseNode subclass: #VariableNode
	instanceVariableNames: 'name'
	classVariableNames: ''
	poolDictionaries: ''
	category: 'System-Compiler'!

ParseNode subclass: #LiteralNode
	instanceVariableNames: 'kind value'
	classVariableNames: ''
	poolDictionaries: ''
	category: 'System-Compiler'!

ParseNode subclass: #AssignmentNode
	instanceVariableNames: 'name value'
	classVariableNames: ''
	poolDictionaries: ''
	category: 'System-Compiler'!

ParseNode subclass: #MessageNode
	instanceVariableNames: 'receiver selector arguments'
	classVariableNames: ''
	poolDictionaries: ''
	category: 'System-Compiler'!

ParseNode subclass: #CascadeNode
	instanceVariableNames: 'receiver parts'
	classVariableNames: ''
	poolDictionaries: ''
	category: 'System-Compiler'!

ParseNode subclass: #BlockNode
	instanceVariableNames: 'parameters temporaries statements'
	classVariableNames: ''
	poolDictionaries: ''
	category: 'System-Compiler'!

ParseNode subclass: #ReturnNode
	instanceVariableNames: 'value'
	classVariableNames: ''
	poolDictionaries: ''
	category: 'System-Compiler'!

ParseNode subclass: #MethodNode
	instanceVariableNames: 'selector arguments temporaries primitive statements'
	classVariableNames: ''
	poolDictionaries: ''
	category: 'System-Compiler'!

Object subclass: #Compiler
	instanceVariableNames: 'class code literals temps scopes depth maxDepth blockMax usesSuper selector sourceMap'
	classVariableNames: 'SpecialSelectors Inlined FailBlock LastDoIt LastDoItSource'
	poolDictionaries: ''
	category: 'System-Compiler'!

!Token class methodsFor: 'instance creation'!
kind: aSymbol value: anObject start: startIndex stop: stopIndex
	^self new setKind: aSymbol value: anObject start: startIndex stop: stopIndex! !

!Token methodsFor: 'accessing'!
kind
	^kind!
value
	^value!
value: anObject
	value := anObject!
start
	^start!
stop
	"The index after the token's last character."
	^stop! !

!Token methodsFor: 'private'!
setKind: aSymbol value: anObject start: startIndex stop: stopIndex
	kind := aSymbol.
	value := anObject.
	start := startIndex.
	stop := stopIndex! !

!Token methodsFor: 'printing'!
printString
	^kind printString , ':' , value printString! !

!Scanner methodsFor: 'scanning'!
scan: aString
	"Answer the tokens of aString, ending with an #eof token."
	| tokens |
	source := aString.
	position := 1.
	tokens := OrderedCollection new.
	[self skipSeparators. position > source size] whileFalse: [tokens add: self nextToken].
	tokens add: (Token kind: #eof value: nil start: position stop: position).
	^tokens! !

!Scanner methodsFor: 'private'!
charAt: index
	index > source size ifTrue: [^nil].
	^source at: index!
isBinary: aCharacter
	aCharacter == nil ifTrue: [^false].
	^'+-*/\<>=~@%&?,|' includes: aCharacter!
isIdentifierCharacter: aCharacter
	aCharacter == nil ifTrue: [^false].
	^aCharacter isLetter or: [aCharacter isDigit or: [aCharacter == $_]]!
skipSeparators
	| c close |
	[position <= source size and: [(c := source at: position) isSeparator or: [c == $"]]] whileTrue: [
		c == $"
			ifTrue: [
				close := position + 1.
				[close <= source size and: [(source at: close) ~~ $"]] whileTrue: [close := close + 1].
				close > source size ifTrue: [^self error: 'unterminated comment'].
				position := close + 1]
			ifFalse: [position := position + 1]]!
nextToken
	| c start |
	c := source at: position.
	start := position.
	(c isLetter or: [c == $_]) ifTrue: [^self scanIdentifier].
	c isDigit ifTrue: [^self scanNumber].
	c == $' ifTrue: [^self scanString].
	c == $$ ifTrue: [
		position + 1 > source size ifTrue: [^self error: '$ at the end'].
		position := position + 2.
		^Token kind: #char value: (source at: start + 1) start: start stop: position].
	c == $# ifTrue: [^self scanHash].
	(c == $: and: [(self charAt: position + 1) == $=]) ifTrue: [
		position := position + 2.
		^Token kind: #assign value: ':=' start: start stop: position].
	('^.;()[]:' includes: c) ifTrue: [
		position := position + 1.
		^Token kind: (String with: c) asSymbol value: (String with: c) start: start stop: position].
	(self isBinary: c) ifTrue: [
		position := position + 1.
		[(self isBinary: (self charAt: position)) and: [(source at: position) ~~ $-]]
			whileTrue: [position := position + 1].
		^Token kind: #binary value: (source copyFrom: start to: position - 1) start: start stop: position].
	^self error: 'unexpected character ' , c printString!
scanIdentifier
	| start j |
	start := position.
	j := position.
	[self isIdentifierCharacter: (self charAt: j)] whileTrue: [j := j + 1].
	((self charAt: j) == $: and: [(self charAt: j + 1) ~~ $=]) ifTrue: [
		position := j + 1.
		^Token kind: #keyword value: (source copyFrom: start to: j) start: start stop: position].
	position := j.
	^Token kind: #ident value: (source copyFrom: start to: j - 1) start: start stop: position!
scanNumber
	| start value radix negative c exponent k e |
	start := position.
	value := 0.
	[(c := self charAt: position) ~~ nil and: [c isDigit]] whileTrue: [
		value := value * 10 + c digitValue.
		position := position + 1].
	(self charAt: position) == $r
		ifTrue: [
			radix := value.
			value := 0.
			position := position + 1.
			negative := (self charAt: position) == $-.
			negative ifTrue: [position := position + 1].
			[(c := self charAt: position) ~~ nil and: [c isDigit or: [c isUppercase]]] whileTrue: [
				value := value * radix + c digitValue.
				position := position + 1].
			negative ifTrue: [value := value negated]]
		ifFalse: [
			((self charAt: position) == $. and: [(c := self charAt: position + 1) ~~ nil and: [c isDigit]])
				ifTrue: [
					"a Float: digits, a point, digits, and perhaps e and an exponent"
					exponent := 0.
					position := position + 1.
					[(c := self charAt: position) ~~ nil and: [c isDigit]] whileTrue: [
						value := value * 10 + c digitValue.
						exponent := exponent - 1.
						position := position + 1].
					(self charAt: position) == $e ifTrue: [
						k := position + 1.
						negative := (self charAt: k) == $-.
						negative ifTrue: [k := k + 1].
						((c := self charAt: k) ~~ nil and: [c isDigit]) ifTrue: [
							e := 0.
							position := k.
							[(c := self charAt: position) ~~ nil and: [c isDigit]] whileTrue: [
								e := e * 10 + c digitValue.
								position := position + 1].
							exponent := exponent + (negative ifTrue: [e negated] ifFalse: [e])]].
					value := Float mantissa: value tenToThe: exponent]].
	^Token kind: #number value: value start: start stop: position!
scanString
	| start string j close |
	start := position.
	string := ''.
	j := position + 1.
	[close := j.
	 [close <= source size and: [(source at: close) ~~ $']] whileTrue: [close := close + 1].
	 close > source size ifTrue: [^self error: 'unterminated string'].
	 string := string , (source copyFrom: j to: close - 1).
	 (self charAt: close + 1) == $']
		whileTrue: [
			string := string , ''''.
			j := close + 2].
	position := close + 1.
	^Token kind: #string value: string start: start stop: position!
scanHash
	| start next t j |
	start := position.
	next := self charAt: position + 1.
	next == $( ifTrue: [
		position := position + 2.
		^Token kind: #'#(' value: nil start: start stop: position].
	next == $' ifTrue: [
		position := position + 1.
		t := self scanString.
		^Token kind: #symbol value: t value start: start stop: position].
	(next ~~ nil and: [next isLetter or: [next == $_]]) ifTrue: [
		j := position + 1.
		[(self isIdentifierCharacter: (self charAt: j)) or: [(self charAt: j) == $:]] whileTrue: [j := j + 1].
		position := j.
		^Token kind: #symbol value: (source copyFrom: start + 1 to: j - 1) start: start stop: position].
	(self isBinary: next) ifTrue: [
		j := position + 1.
		[self isBinary: (self charAt: j)] whileTrue: [j := j + 1].
		position := j.
		^Token kind: #symbol value: (source copyFrom: start + 1 to: j - 1) start: start stop: position].
	^self error: 'bad #'! !

!Scanner methodsFor: 'errors'!
error: aString
	^Compiler syntaxError: aString! !

!Parser methodsFor: 'errors'!
error: aString
	^Compiler syntaxError: aString! !

!Parser methodsFor: 'parsing'!
parseMethod: aString
	| t selector args temps primitive body |
	self setTokens: aString.
	t := self take.
	args := OrderedCollection new.
	t kind == #ident ifTrue: [selector := t value].
	t kind == #binary ifTrue: [selector := t value. args add: (self expect: #ident) value].
	t kind == #keyword ifTrue: [
		selector := t value.
		args add: (self expect: #ident) value.
		[self peek kind == #keyword] whileTrue: [
			selector := selector , self take value.
			args add: (self expect: #ident) value]].
	selector == nil ifTrue: [^self error: 'expected a message pattern'].
	temps := OrderedCollection new.
	primitive := 0.
	2 timesRepeat: [
		self atBar
			ifTrue: [temps addAll: self temporaries]
			ifFalse: [
				((self peek kind == #binary and: [self peek value = '<'])
					and: [(self peek: 1) value = 'primitive:']) ifTrue: [
						self take.
						self take.
						primitive := (self expect: #number) value.
						self expect: #binary value: '>']]].
	body := self statements.
	self peek kind == #eof ifFalse: [^self error: 'unexpected ' , self peek value printString].
	^MethodNode new
		selector: selector asSymbol arguments: args temporaries: temps primitive: primitive statements: body!
parseDoIt: aString
	| temps body |
	self setTokens: aString.
	temps := self atBar ifTrue: [self temporaries] ifFalse: [OrderedCollection new].
	body := self statements.
	self peek kind == #eof ifFalse: [^self error: 'unexpected ' , self peek value printString].
	^MethodNode new
		selector: #DoIt arguments: OrderedCollection new temporaries: temps primitive: 0 statements: body! !

!Parser methodsFor: 'private'!
previousStop
	"Where the last token taken ends."
	^(tokens at: index - 1) stop!
setTokens: aString
	tokens := Scanner new scan: aString.
	index := 1!
peek
	^self peek: 0!
peek: k
	^tokens at: (index + k min: tokens size)!
take
	| t |
	t := tokens at: index.
	index := index + 1.
	^t!
expect: kind
	| t |
	t := self take.
	t kind == kind ifFalse: [^self error: 'expected ' , kind , ', found ' , t value printString].
	^t!
expect: kind value: aString
	| t |
	t := self take.
	(t kind == kind and: [t value = aString]) ifFalse: [
		^self error: 'expected ' , aString , ', found ' , t value printString].
	^t!
atBar
	| t |
	t := self peek.
	^t kind == #binary and: [t value = '|' or: [t value = '||']]!
takeBar
	"Two bars together are one token: take one of them."
	self peek value = '||' ifTrue: [^self peek value: '|'].
	self take!
temporaries
	| names |
	self takeBar.
	names := OrderedCollection new.
	[self peek kind == #ident] whileTrue: [names add: self take value].
	self atBar ifFalse: [^self error: 'expected | after temporaries'].
	self takeBar.
	^names!
statements
	| stmts t e |
	stmts := OrderedCollection new.
	[self peek kind == #eof or: [self peek kind == #']']] whileFalse: [
		self peek kind == #'^'
			ifTrue: [
				t := self take.
				e := self expression.
				stmts add: ((ReturnNode new value: e) start: t start stop: e stop)]
			ifFalse: [stmts add: self expression].
		self peek kind == #'.'
			ifTrue: [[self peek kind == #'.'] whileTrue: [self take]]
			ifFalse: [^stmts]].
	^stmts!
expression
	| name e parts t |
	(self peek kind == #ident and: [(self peek: 1) kind == #assign]) ifTrue: [
		t := self take.
		name := t value.
		self take.
		e := self expression.
		^(AssignmentNode new name: name value: e) start: t start stop: e stop].
	e := self keywordExpression.
	self peek kind == #';' ifFalse: [^e].
	e isMessage ifFalse: [^self error: 'a cascade needs a message'].
	parts := OrderedCollection new.
	parts add: (Array with: e selector with: e arguments).
	[self peek kind == #';'] whileTrue: [
		self take.
		parts add: self cascadePart].
	^(CascadeNode new receiver: e receiver parts: parts) start: e start stop: self previousStop!
cascadePart
	| t selector args |
	t := self peek.
	t kind == #ident ifTrue: [^Array with: self take value with: OrderedCollection new].
	t kind == #binary ifTrue: [
		self take.
		^Array with: t value with: (OrderedCollection with: self unaryExpression)].
	t kind == #keyword ifTrue: [
		selector := ''.
		args := OrderedCollection new.
		[self peek kind == #keyword] whileTrue: [
			selector := selector , self take value.
			args add: self binaryExpression].
		^Array with: selector with: args].
	^self error: 'expected a message after ;'!
keywordExpression
	| r selector args |
	r := self binaryExpression.
	self peek kind == #keyword ifFalse: [^r].
	selector := ''.
	args := OrderedCollection new.
	[self peek kind == #keyword] whileTrue: [
		selector := selector , self take value.
		args add: self binaryExpression].
	^(MessageNode new receiver: r selector: selector arguments: args) start: r start stop: self previousStop!
binaryExpression
	| r op |
	r := self unaryExpression.
	[self peek kind == #binary] whileTrue: [
		op := self take value.
		r := (MessageNode new receiver: r selector: op arguments: (OrderedCollection with: self unaryExpression))
			start: r start stop: self previousStop].
	^r!
unaryExpression
	| r |
	r := self primary.
	[self peek kind == #ident and: [(self peek: 1) kind ~~ #assign]] whileTrue: [
		r := (MessageNode new receiver: r selector: self take value arguments: OrderedCollection new)
			start: r start stop: self previousStop].
	^r!
primary
	| t e |
	t := self peek.
	t kind == #ident ifTrue: [
		self take.
		^(VariableNode new name: t value) start: t start stop: t stop].
	(#(#number #string #char #symbol) includes: t kind) ifTrue: [
		self take.
		^(LiteralNode new kind: t kind value: t value) start: t start stop: t stop].
	((t kind == #binary and: [t value = '-'])
		and: [(self peek: 1) kind == #number and: [(self peek: 1) start = t stop]]) ifTrue: [
			self take.
			^(LiteralNode new kind: #number value: self take value negated) start: t start stop: self previousStop].
	t kind == #'#(' ifTrue: [
		self take.
		^(LiteralNode new kind: #array value: self literalArray) start: t start stop: self previousStop].
	t kind == #'(' ifTrue: [
		self take.
		e := self expression.
		self expect: #')'.
		^e].
	t kind == #'[' ifTrue: [^self block].
	^self error: 'unexpected ' , t value printString!
literalArray
	| items t s |
	items := OrderedCollection new.
	[t := self take.
	 t kind == #')'] whileFalse: [
		(#(#number #string #char #symbol) includes: t kind)
			ifTrue: [items add: (Array with: t kind with: t value)]
			ifFalse: [
				((t kind == #binary and: [t value = '-'])
					and: [self peek kind == #number and: [self peek start = t stop]])
					ifTrue: [items add: (Array with: #number with: self take value negated)]
					ifFalse: [
						(t kind == #'#(' or: [t kind == #'('])
							ifTrue: [items add: (Array with: #array with: self literalArray)]
							ifFalse: [
								(t kind == #ident and: [#('true' 'false' 'nil') includes: t value])
									ifTrue: [items add: (Array with: t value asSymbol with: nil)]
									ifFalse: [
										(t kind == #ident or: [t kind == #binary])
											ifTrue: [items add: (Array with: #symbol with: t value)]
											ifFalse: [
												t kind == #keyword ifFalse: [
													^self error: 'unexpected ' , t value printString , ' in a literal array'].
												s := t value.
												[self peek kind == #keyword and: [self peek start = t stop]] whileTrue: [
													t := self take.
													s := s , t value].
												items add: (Array with: #symbol with: s)]]]]]].
	^items asArray!
block
	| params temps body t |
	t := self expect: #'['.
	params := OrderedCollection new.
	[self peek kind == #':'] whileTrue: [
		self take.
		params add: (self expect: #ident) value].
	params isEmpty ifFalse: [
		self atBar
			ifTrue: [self takeBar]
			ifFalse: [self peek kind == #']' ifFalse: [^self error: 'expected | after block arguments']]].
	temps := self atBar ifTrue: [self temporaries] ifFalse: [OrderedCollection new].
	body := self statements.
	self expect: #']'.
	^(BlockNode new parameters: params temporaries: temps statements: body) start: t start stop: self previousStop! !

!ParseNode methodsFor: 'source'!
start: startIndex stop: stopIndex
	start := startIndex.
	stop := stopIndex!
start
	^start!
stop
	"The index after the node's last character."
	^stop! !

!ParseNode methodsFor: 'testing'!
isMessage
	^false!
isReturn
	^false!
isAssignment
	^false!
isBlockWith: n
	^false!
isVariableNamed: aString
	^false! !

!VariableNode methodsFor: 'accessing'!
name
	^name!
name: aString
	name := aString! !

!VariableNode methodsFor: 'testing'!
isVariableNamed: aString
	^name = aString! !

!VariableNode methodsFor: 'compiling'!
emitValue: aCompiler
	aCompiler pushVariable: name! !

!LiteralNode methodsFor: 'accessing'!
kind: aSymbol value: anObject
	kind := aSymbol.
	value := anObject! !

!LiteralNode methodsFor: 'compiling'!
emitValue: aCompiler
	aCompiler pushLiteral: kind value: value! !

!AssignmentNode methodsFor: 'accessing'!
name: aString value: aNode
	name := aString.
	value := aNode!
name
	^name!
value
	^value! !

!AssignmentNode methodsFor: 'testing'!
isAssignment
	^true! !

!AssignmentNode methodsFor: 'compiling'!
emitValue: aCompiler
	value emitValue: aCompiler.
	aCompiler storeVariable: name pop: false! !

!MessageNode methodsFor: 'accessing'!
receiver: aNode selector: aString arguments: aCollection
	receiver := aNode.
	selector := aString.
	arguments := aCollection!
receiver
	^receiver!
selector
	^selector!
arguments
	^arguments! !

!MessageNode methodsFor: 'testing'!
isMessage
	^true! !

!MessageNode methodsFor: 'compiling'!
emitValue: aCompiler
	aCompiler emitMessage: self! !

!CascadeNode methodsFor: 'accessing'!
receiver: aNode parts: aCollection
	receiver := aNode.
	parts := aCollection! !

!CascadeNode methodsFor: 'compiling'!
emitValue: aCompiler
	receiver emitValue: aCompiler.
	parts doWithIndex: [:part :i |
		i < parts size ifTrue: [aCompiler emit: 136 delta: 1].
		(part at: 2) do: [:arg | arg emitValue: aCompiler].
		aCompiler send: (part at: 1) arguments: (part at: 2) size super: false.
		aCompiler noteSource: self.
		i < parts size ifTrue: [aCompiler emit: 135 delta: -1]]! !

!BlockNode methodsFor: 'accessing'!
parameters: params temporaries: temps statements: stmts
	parameters := params.
	temporaries := temps.
	statements := stmts!
parameters
	^parameters!
temporaries
	^temporaries!
statements
	^statements! !

!BlockNode methodsFor: 'testing'!
isBlockWith: n
	^parameters size = n! !

!BlockNode methodsFor: 'compiling'!
emitValue: aCompiler
	aCompiler emitBlock: self! !

!ReturnNode methodsFor: 'accessing'!
value: aNode
	value := aNode!
value
	^value! !

!ReturnNode methodsFor: 'testing'!
isReturn
	^true! !

!ReturnNode methodsFor: 'compiling'!
emitValue: aCompiler
	aCompiler emitReturn: value! !

!MethodNode methodsFor: 'accessing'!
selector: aSymbol arguments: args temporaries: temps primitive: anInteger statements: stmts
	selector := aSymbol.
	arguments := args.
	temporaries := temps.
	primitive := anInteger.
	statements := stmts!
selector
	^selector!
arguments
	^arguments!
temporaries
	^temporaries!
primitive
	^primitive!
statements
	^statements! !

!Compiler class methodsFor: 'compiling'!
evaluate: aString
	^self evaluate: aString for: nil!
evaluate: aString for: anObject
	"Compile aString, statements, as a method DoIt of anObject's class
	(so that its instance variables can be named), run it with anObject
	as self, without installing it, and answer the value of its last
	statement."
	| method |
	method := self new compile: (Parser new parseDoIt: aString) in: anObject class doIt: true.
	LastDoIt := method.
	LastDoItSource := aString.
	^anObject executeMethod: method!
lastDoIt
	^LastDoIt!
lastDoItSource
	^LastDoItSource!
failWith: handler during: aBlock
	"Run aBlock; a syntax error in it is handed to handler, a one-argument
	block, rather than reported as an error."
	| old result |
	old := FailBlock.
	FailBlock := [:message | FailBlock := old. handler value: message].
	result := aBlock value.
	FailBlock := old.
	^result!
syntaxError: aString
	FailBlock == nil ifTrue: [^super error: aString].
	^FailBlock value: aString!
tempNamesOf: source in: aClass doIt: doIt
	"The names of a method's temporaries, its arguments first, in the
	order its contexts hold them."
	^(self analyze: source in: aClass doIt: doIt) tempNames!
analyze: source in: aClass doIt: doIt
	"Compile source again, as the method was compiled, and answer the
	compiler, which knows the names of its temporaries and where in the
	source each send is."
	| compiler |
	compiler := self new.
	compiler
		compile: (doIt ifTrue: [Parser new parseDoIt: source] ifFalse: [Parser new parseMethod: source])
		in: aClass doIt: doIt.
	^compiler!
recompileAll
	"Compile every method in the image again from its source, check that
	each is the method already there, byte for byte and literal for
	literal, and install it. Answer an Array: how many were compiled, and
	how many differed. The host is told how far it has come, and the
	cursor is the hourglass meanwhile, once there is a Display."
	| count differ compiler method total |
	total := 0.
	Smalltalk do: [:each |
		(each isKindOf: Class) ifTrue: [total := total + each sources size + each class sources size]].
	count := 0.
	differ := 0.
	(Smalltalk at: #Cursor ifAbsent: [nil]) == nil ifFalse: [Cursor wait show].
	Smalltalk do: [:each |
		(each isKindOf: Class) ifTrue: [
			(Array with: each with: each class) do: [:cls |
				cls sources associationsDo: [:a |
					compiler := self new.
					method := compiler compile: (Parser new parseMethod: a value) in: cls doIt: false.
					(method sameAs: (cls compiledMethodAt: a key)) ifFalse: [
						differ := differ + 1.
						Transcript show: 'differs from the bootstrap compiler''s: '; show: cls name;
							show: '>>'; show: a key; cr].
					cls addSelector: a key withMethod: method.
					count := count + 1.
					System progress: count of: total]]]].
	(Smalltalk at: #Cursor ifAbsent: [nil]) == nil ifFalse: [Cursor normal show].
	^Array with: count with: differ! !

!Compiler class methodsFor: 'private'!
specialSelectors
	SpecialSelectors == nil ifTrue: [
		SpecialSelectors := #(+ - < > <= >= = ~= * / \\ @ bitShift: // bitAnd: bitOr:
			at: at:put: size next nextPut: atEnd == class blockCopy: value value:
			do: new new: x y)].
	^SpecialSelectors!
inlined
	Inlined == nil ifTrue: [
		Inlined := #(ifTrue: ifFalse: ifTrue:ifFalse: ifFalse:ifTrue: and: or:
			whileTrue: whileFalse: whileTrue whileFalse)].
	^Inlined! !

!Compiler methodsFor: 'errors'!
error: aString
	^Compiler syntaxError: aString! !

!Compiler methodsFor: 'accessing'!
tempNames
	^temps asArray!
sourceRangeAt: pc
	"Where in the source the send is that a context stopped at pc is in:
	the first that ends at or after pc. Answer an Array, first and last
	index, or nil."
	| best |
	sourceMap do: [:entry |
		((entry at: 1) >= pc and: [best == nil or: [(entry at: 1) < (best at: 1)]]) ifTrue: [best := entry]].
	best == nil ifTrue: [^nil].
	^Array with: (best at: 2) with: (best at: 3) - 1! !

!Compiler methodsFor: 'compiling'!
compile: source in: aClass
	^self compile: (Parser new parseMethod: source) in: aClass doIt: false!
compile: aMethodNode in: aClass doIt: doIt
	| stmts |
	class := aClass.
	selector := aMethodNode selector.
	code := OrderedCollection new.
	literals := OrderedCollection new.
	temps := OrderedCollection new.
	scopes := OrderedCollection new.
	depth := 0.
	maxDepth := 0.
	blockMax := 0.
	usesSuper := false.
	sourceMap := OrderedCollection new.
	scopes add: Dictionary new.
	aMethodNode arguments do: [:a | self declare: a].
	aMethodNode temporaries do: [:t | self declare: t].
	stmts := aMethodNode statements.
	doIt
		ifTrue: [
			1 to: stmts size - 1 do: [:i | self effect: (stmts at: i)].
			(stmts isEmpty not and: [stmts last isReturn not])
				ifTrue: [
					stmts last emitValue: self.
					self emit: 124 delta: -1]
				ifFalse: [
					stmts isEmpty
						ifTrue: [self emit: 123 delta: 0]
						ifFalse: [self effect: stmts last]]]
		ifFalse: [
			stmts do: [:s | self effect: s].
			(stmts isEmpty or: [stmts last isReturn not]) ifTrue: [self emit: 120 delta: 0]].
	^self finish: aMethodNode!
selector
	^selector! !

!Compiler methodsFor: 'emitting'!
emit: aByte delta: n
	code add: aByte.
	depth := depth + n.
	maxDepth := maxDepth max: depth!
emit: aByte with: secondByte delta: n
	code add: aByte; add: secondByte.
	depth := depth + n.
	maxDepth := maxDepth max: depth!
emit: aByte with: secondByte with: thirdByte delta: n
	code add: aByte; add: secondByte; add: thirdByte.
	depth := depth + n.
	maxDepth := maxDepth max: depth!
jump: kind
	"A forward jump, landed later: kind is #always, #true or #false."
	| pos |
	pos := code size + 1.
	self emit: 0 with: 0 delta: (kind == #always ifTrue: [0] ifFalse: [-1]).
	^Array with: pos with: kind!
land: aJump
	| pos kind offset |
	pos := aJump at: 1.
	kind := aJump at: 2.
	offset := code size - (pos + 1).
	offset > 1023 ifTrue: [^self error: 'jump too long'].
	kind == #always
		ifTrue: [code at: pos put: 160 + (offset bitShift: -8) + 4]
		ifFalse: [code at: pos put: (kind == #true ifTrue: [168] ifFalse: [172]) + (offset bitShift: -8)].
	code at: pos + 1 put: (offset bitAnd: 255)!
jumpBackTo: target
	| offset |
	offset := target - (code size + 2).
	offset < -1024 ifTrue: [^self error: 'loop too long'].
	self emit: 160 + (offset bitShift: -8) + 4 with: (offset bitAnd: 255) delta: 0! !

!Compiler methodsFor: 'variables'!
declare: aString
	(scopes last includesKey: aString) ifTrue: [^self error: aString , ' declared twice'].
	temps size >= 63 ifTrue: [^self error: 'too many temporaries'].
	temps add: aString.
	scopes last at: aString put: temps size - 1.
	^temps size - 1!
resolve: aString
	"Answer an Array: #temp or #ivar and an index, or #assoc, the index of
	the literal and the Association."
	| i assoc |
	scopes size to: 1 by: -1 do: [:k |
		i := (scopes at: k) at: aString ifAbsent: [nil].
		i == nil ifFalse: [^Array with: #temp with: i]].
	i := class allInstVarNames indexOf: aString.
	i > 0 ifTrue: [^Array with: #ivar with: i - 1].
	assoc := class classVariableAssociationAt: aString.
	assoc == nil ifTrue: [assoc := Smalltalk associationAt: aString asSymbol].
	assoc == nil ifTrue: [^self error: 'undeclared variable ' , aString].
	^Array with: #assoc with: (self literal: #assoc value: assoc shared: true) with: assoc!
pushVariable: aString
	| r i |
	(aString = 'self' or: [aString = 'super']) ifTrue: [^self emit: 112 delta: 1].
	aString = 'true' ifTrue: [^self emit: 113 delta: 1].
	aString = 'false' ifTrue: [^self emit: 114 delta: 1].
	aString = 'nil' ifTrue: [^self emit: 115 delta: 1].
	aString = 'thisContext' ifTrue: [^self emit: 137 delta: 1].
	r := self resolve: aString.
	i := r at: 2.
	(r at: 1) == #temp ifTrue: [
		^i < 16 ifTrue: [self emit: 16 + i delta: 1] ifFalse: [self emit: 128 with: 64 + i delta: 1]].
	(r at: 1) == #ivar ifTrue: [
		^i < 16 ifTrue: [self emit: i delta: 1] ifFalse: [self emit: 128 with: i delta: 1]].
	^i < 32 ifTrue: [self emit: 64 + i delta: 1] ifFalse: [self emit: 128 with: 192 + i delta: 1]!
storeVariable: aString pop: pop
	| r kind i bits |
	(#('self' 'super' 'true' 'false' 'nil' 'thisContext') includes: aString) ifTrue: [
		^self error: 'cannot store into ' , aString].
	r := self resolve: aString.
	kind := r at: 1.
	i := r at: 2.
	i > 63 ifTrue: [^self error: 'variable index too large'].
	bits := kind == #ivar ifTrue: [0] ifFalse: [kind == #temp ifTrue: [64] ifFalse: [192]].
	pop ifFalse: [^self emit: 129 with: bits + i delta: 0].
	(kind == #temp and: [i < 8]) ifTrue: [^self emit: 104 + i delta: -1].
	(kind == #ivar and: [i < 8]) ifTrue: [^self emit: 96 + i delta: -1].
	^self emit: 130 with: bits + i delta: -1! !

!Compiler methodsFor: 'literals'!
literal: kind value: anObject shared: shared
	"The index of a literal, from 0, sharing an earlier one if allowed."
	shared ifTrue: [
		literals doWithIndex: [:entry :i |
			((entry at: 3) and: [(entry at: 1) == kind and: [
				kind == #assoc
					ifTrue: [(entry at: 2) == anObject]
					ifFalse: [(entry at: 2) class == anObject class and: [(entry at: 2) = anObject]]]])
				ifTrue: [^i - 1]]].
	literals add: (Array with: kind with: anObject with: shared).
	literals size > 63 ifTrue: [^self error: 'too many literals'].
	^literals size - 1!
pushLiteral: kind value: anObject
	| k |
	(kind == #number and: [anObject isInteger and: [anObject >= -1 and: [anObject <= 2]]]) ifTrue: [
		^self emit: (anObject >= 0 ifTrue: [117 + anObject] ifFalse: [116]) delta: 1].
	(#(#true #false #nil) includes: kind) ifTrue: [^self pushVariable: kind asString].
	k := self literal: kind
		value: (kind == #symbol ifTrue: [anObject asSymbol] ifFalse: [anObject])
		shared: (kind == #string or: [kind == #array]) not.
	^k < 32 ifTrue: [self emit: 32 + k delta: 1] ifFalse: [self emit: 128 with: 128 + k delta: 1]!
literalObject: kind value: anObject
	kind == #string ifTrue: [^anObject copy].
	kind == #symbol ifTrue: [^anObject asSymbol].
	kind == #array ifTrue: [^anObject collect: [:pair | self literalObject: (pair at: 1) value: (pair at: 2)]].
	kind == #true ifTrue: [^true].
	kind == #false ifTrue: [^false].
	kind == #nil ifTrue: [^nil].
	kind == #super ifTrue: [
		class isMeta ifTrue: [^Association key: nil value: class].
		^Smalltalk associationAt: class name asSymbol].
	^anObject! !

!Compiler methodsFor: 'messages'!
send: aString arguments: n super: toSuper
	| sel i k |
	sel := aString asSymbol.
	sel numArgs = n ifFalse: [^self error: sel , ' takes ' , sel numArgs printString , ' arguments'].
	(toSuper not and: [(i := self class specialSelectors indexOf: sel) > 0]) ifTrue: [
		^self emit: 175 + i delta: 0 - n].
	k := self literal: #symbol value: sel shared: true.
	toSuper ifTrue: [
		usesSuper := true.
		(n < 8 and: [k < 32]) ifTrue: [^self emit: 133 with: (n bitShift: 5) + k delta: 0 - n].
		^self emit: 134 with: n with: k delta: 0 - n].
	(k < 16 and: [n <= 2]) ifTrue: [^self emit: 208 + (16 * n) + k delta: 0 - n].
	(n < 8 and: [k < 32]) ifTrue: [^self emit: 131 with: (n bitShift: 5) + k delta: 0 - n].
	^self emit: 132 with: n with: k delta: 0 - n!
emitMessage: aNode
	| toSuper |
	((self class inlined includes: aNode selector asSymbol) and: [self inline: aNode]) ifTrue: [^self].
	toSuper := aNode receiver isVariableNamed: 'super'.
	aNode receiver emitValue: self.
	aNode arguments do: [:arg | arg emitValue: self].
	self send: aNode selector arguments: aNode arguments size super: toSuper.
	self noteSource: aNode!
noteSource: aNode
	"The send just emitted came from aNode: remember the bytecode after it
	and where aNode is in the source, for the debugger."
	sourceMap add: (Array with: code size with: aNode start with: aNode stop)!
inline: aNode
	| sel args base j done top |
	sel := aNode selector asSymbol.
	args := aNode arguments.
	((#(#ifTrue: #ifFalse: #and: #or:) includes: sel) and: [(args at: 1) isBlockWith: 0]) ifTrue: [
		aNode receiver emitValue: self.
		base := depth - 1.
		j := self jump: ((sel == #ifTrue: or: [sel == #and:]) ifTrue: [#false] ifFalse: [#true]).
		self inlineBody: (args at: 1).
		done := self jump: #always.
		self land: j.
		depth := base.
		self emit: (sel == #and: ifTrue: [114] ifFalse: [sel == #or: ifTrue: [113] ifFalse: [115]]) delta: 1.
		self land: done.
		^true].
	((#(#ifTrue:ifFalse: #ifFalse:ifTrue:) includes: sel)
		and: [((args at: 1) isBlockWith: 0) and: [(args at: 2) isBlockWith: 0]]) ifTrue: [
			aNode receiver emitValue: self.
			base := depth - 1.
			j := self jump: (sel == #ifTrue:ifFalse: ifTrue: [#false] ifFalse: [#true]).
			self inlineBody: (args at: 1).
			done := self jump: #always.
			self land: j.
			depth := base.
			self inlineBody: (args at: 2).
			self land: done.
			^true].
	((#(#whileTrue: #whileFalse: #whileTrue #whileFalse) includes: sel)
		and: [(aNode receiver isBlockWith: 0) and: [args isEmpty or: [(args at: 1) isBlockWith: 0]]]) ifTrue: [
			base := depth.
			top := code size.
			self inlineBody: aNode receiver.
			j := self jump: ((sel == #whileTrue: or: [sel == #whileTrue]) ifTrue: [#false] ifFalse: [#true]).
			args isEmpty ifFalse: [
				self inlineBody: (args at: 1).
				self emit: 135 delta: -1].
			self jumpBackTo: top.
			self land: j.
			depth := base.
			self emit: 115 delta: 1.
			^true].
	^false! !

!Compiler methodsFor: 'statements'!
effect: aNode
	aNode isAssignment ifTrue: [
		aNode value emitValue: self.
		^self storeVariable: aNode name pop: true].
	aNode isReturn ifTrue: [^self emitReturn: aNode value].
	aNode emitValue: self.
	self emit: 135 delta: -1!
emitReturn: aNode
	"120-123 return from the home context's sender, from a block too."
	| i |
	i := 0.
	(aNode isKindOf: VariableNode) ifTrue: [i := #('self' 'true' 'false' 'nil') indexOf: aNode name].
	i > 0
		ifTrue: [self emit: 119 + i delta: 0]
		ifFalse: [
			aNode emitValue: self.
			self emit: 124 delta: -1].
	"as if a value were left, for the code that follows"
	depth := depth + 1!
bodyValue: stmts
	stmts isEmpty ifTrue: [^self emit: 115 delta: 1].
	1 to: stmts size - 1 do: [:i | self effect: (stmts at: i)].
	stmts last emitValue: self!
inlineBody: aBlockNode
	scopes add: Dictionary new.
	aBlockNode temporaries do: [:t | self declare: t].
	self bodyValue: aBlockNode statements.
	scopes removeLast!
emitBlock: aBlockNode
	| j savedDepth savedMax indices stmts |
	self emit: 137 delta: 1.
	self pushLiteral: #number value: aBlockNode parameters size.
	self send: 'blockCopy:' arguments: 1 super: false.
	j := self jump: #always.
	savedDepth := depth.
	savedMax := maxDepth.
	depth := maxDepth := aBlockNode parameters size.
	scopes add: Dictionary new.
	indices := aBlockNode parameters collect: [:p | self declare: p].
	aBlockNode temporaries do: [:t | self declare: t].
	indices reverseDo: [:i |
		i < 8
			ifTrue: [self emit: 104 + i delta: -1]
			ifFalse: [self emit: 130 with: 64 + i delta: -1]].
	stmts := aBlockNode statements.
	stmts isEmpty
		ifTrue: [
			self emit: 115 delta: 1.
			self emit: 125 delta: -1]
		ifFalse: [
			1 to: stmts size - 1 do: [:i | self effect: (stmts at: i)].
			stmts last isReturn
				ifTrue: [self emitReturn: stmts last value]
				ifFalse: [
					stmts last emitValue: self.
					self emit: 125 delta: -1]].
	scopes removeLast.
	blockMax := blockMax max: maxDepth.
	depth := savedDepth.
	maxDepth := savedMax.
	self land: j! !

!Compiler methodsFor: 'methods'!
finish: aMethodNode
	| frame header method nargs |
	usesSuper ifTrue: [literals add: (Array with: #super with: nil with: false)].
	frame := temps size + maxDepth max: blockMax.
	frame > 56 ifTrue: [^self error: 'method too deep'].
	aMethodNode primitive > 1023 ifTrue: [^self error: 'primitive index too large'].
	nargs := aMethodNode arguments size.
	header := aMethodNode primitive
		+ (nargs bitShift: 10)
		+ (temps size bitShift: 15)
		+ ((frame > 16 ifTrue: [1] ifFalse: [0]) bitShift: 21)
		+ (literals size bitShift: 22).
	method := CompiledMethod newMethod: code size header: header.
	literals doWithIndex: [:entry :i |
		method objectAt: i + 1 put: (self literalObject: (entry at: 1) value: (entry at: 2))].
	code doWithIndex: [:byte :i | method at: i put: byte].
	^method! !

!CompiledMethod methodsFor: 'comparing'!
sameAs: aCompiledMethod
	"The same header, literals and bytecodes."
	aCompiledMethod == nil ifTrue: [^false].
	self header = aCompiledMethod header ifFalse: [^false].
	self size = aCompiledMethod size ifFalse: [^false].
	1 to: self numLiterals do: [:i |
		(self literal: (self literalAt: i) sameAs: (aCompiledMethod literalAt: i)) ifFalse: [^false]].
	1 to: self size do: [:i | (self at: i) = (aCompiledMethod at: i) ifFalse: [^false]].
	^true!
literal: a sameAs: b
	a class == b class ifFalse: [^false].
	a isArray ifTrue: [
		a size = b size ifFalse: [^false].
		1 to: a size do: [:i | (self literal: (a at: i) sameAs: (b at: i)) ifFalse: [^false]].
		^true].
	(a isKindOf: Association) ifTrue: [^a key == b key and: [a value == b value]].
	^a = b! !
