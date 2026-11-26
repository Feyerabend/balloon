"Fractions and Floats, after the Blue Book (chapter 8).

A Fraction is two Integers, always reduced, the denominator positive and
not 1: Integer>>/ answers one when the division is not exact.

A Float is an IEEE double, in four 16-bit words: the Blue Book's had 32
bits, Balloon's has 64, so that 0.1 + 0.2 prints as it does in every
language of today. The primitives are the Blue Book's (40 to 54); reading
and printing are in Smalltalk, exactly, with LargeIntegers: a literal is
the Float nearest the decimal written, and a Float prints as the shortest
decimal that reads back as the same Float (Steele and White's free-format
algorithm, as Burger and Dybvig put it)."!

Number subclass: #Fraction
	instanceVariableNames: 'numerator denominator'
	classVariableNames: ''
	poolDictionaries: ''
	category: 'Numeric-Numbers'!

Number variableWordSubclass: #Float
	instanceVariableNames: ''
	classVariableNames: ''
	poolDictionaries: ''
	category: 'Numeric-Numbers'!

!Fraction class methodsFor: 'instance creation'!
numerator: n denominator: d
	"Not reduced: send it reduced."
	^self new setNumerator: n denominator: d! !

!Fraction methodsFor: 'accessing'!
numerator
	^numerator!
denominator
	^denominator! !

!Fraction methodsFor: 'testing'!
isRational
	^true!
isFraction
	^true!
isZero
	^numerator = 0!
negative
	^numerator negative! !

!Fraction methodsFor: 'arithmetic'!
+ aNumber
	aNumber isRational ifFalse: [^self retry: #+ coercing: aNumber].
	^(Fraction
		numerator: numerator * aNumber denominator + (aNumber numerator * denominator)
		denominator: denominator * aNumber denominator) reduced!
- aNumber
	aNumber isRational ifFalse: [^self retry: #- coercing: aNumber].
	^(Fraction
		numerator: numerator * aNumber denominator - (aNumber numerator * denominator)
		denominator: denominator * aNumber denominator) reduced!
* aNumber
	aNumber isRational ifFalse: [^self retry: #* coercing: aNumber].
	^(Fraction
		numerator: numerator * aNumber numerator
		denominator: denominator * aNumber denominator) reduced!
/ aNumber
	aNumber isRational ifFalse: [^self retry: #/ coercing: aNumber].
	aNumber = 0 ifTrue: [^self error: 'division by zero'].
	^(Fraction
		numerator: numerator * aNumber denominator
		denominator: denominator * aNumber numerator) reduced!
negated
	^Fraction numerator: numerator negated denominator: denominator!
reciprocal
	denominator = 1 ifTrue: [^numerator].
	^(Fraction numerator: denominator denominator: numerator) reduced! !

!Fraction methodsFor: 'comparing'!
< aNumber
	aNumber isRational ifFalse: [^self retry: #< coercing: aNumber].
	^numerator * aNumber denominator < (aNumber numerator * denominator)!
> aNumber
	^aNumber < self!
<= aNumber
	^(aNumber < self) not!
>= aNumber
	^(self < aNumber) not!
= aNumber
	aNumber isNumber ifFalse: [^false].
	aNumber isRational ifFalse: [^self retry: #= coercing: aNumber].
	^numerator = aNumber numerator and: [denominator = aNumber denominator]!
hash
	^numerator hash bitXor: denominator hash! !

!Fraction methodsFor: 'truncation and round off'!
truncated
	^numerator quo: denominator! !

!Fraction methodsFor: 'coercing'!
generality
	^60!
coerce: anInteger
	^Fraction numerator: anInteger denominator: 1!
asFloat
	"The Float nearest the receiver: the quotient taken to 54 bits or
	more, and rounded once."
	| n d shift qr |
	numerator = 0 ifTrue: [^0.0].
	numerator negative ifTrue: [^self negated asFloat negated].
	n := numerator.
	d := denominator.
	shift := 54 - n highBit + d highBit.
	qr := shift >= 0
		ifTrue: [(n bitShift: shift) quoRem: d]
		ifFalse: [n quoRem: (d bitShift: shift negated)].
	^(qr at: 1) asFloatTimesTwoPower: shift negated sticky: (qr at: 2) ~= 0! !

!Fraction methodsFor: 'printing'!
printString
	^'(' , numerator printString , '/' , denominator printString , ')'! !

!Fraction methodsFor: 'private'!
setNumerator: n denominator: d
	numerator := n.
	denominator := d!
reduced
	| gcd n d |
	denominator = 0 ifTrue: [^self error: 'division by zero'].
	gcd := numerator gcd: denominator.
	n := numerator // gcd.
	d := denominator // gcd.
	d < 0 ifTrue: [n := n negated. d := d negated].
	d = 1 ifTrue: [^n].
	^Fraction numerator: n denominator: d! !

!Float class methodsFor: 'instance creation'!
new
	^self basicNew: 4!
pi
	^3.141592653589793!
e
	^2.718281828459045!
mantissa: anInteger tenToThe: exponent
	"The Float nearest anInteger times 10 to the exponent: how the
	compiler reads a literal."
	exponent >= 0 ifTrue: [^(anInteger * (10 raisedTo: exponent)) asFloat].
	^(Fraction numerator: anInteger denominator: (10 raisedTo: exponent negated)) asFloat! !

!Float methodsFor: 'arithmetic'!
+ aNumber
	<primitive: 41>
	^self retry: #+ coercing: aNumber!
- aNumber
	<primitive: 42>
	^self retry: #- coercing: aNumber!
* aNumber
	<primitive: 49>
	^self retry: #* coercing: aNumber!
/ aNumber
	<primitive: 50>
	aNumber = 0 ifTrue: [^self error: 'division by zero'].
	^self retry: #/ coercing: aNumber!
negated
	^0.0 - self!
sqrt
	"The Float nearest the square root: the integer root of the mantissa
	taken to 110 bits or more, and rounded once."
	| me m e shift n root |
	self < 0.0 ifTrue: [^self error: 'the square root of a negative number'].
	(self = 0.0 or: [self isFinite not]) ifTrue: [^self].
	me := self mantissaAndExponent.
	m := me at: 1.
	e := me at: 2.
	shift := 110 - m highBit.
	(e - shift) odd ifTrue: [shift := shift + 1].
	n := m bitShift: shift.
	root := n integerSqrt.
	^root asFloatTimesTwoPower: e - shift // 2 sticky: root * root ~= n! !

!Float methodsFor: 'comparing'!
< aNumber
	<primitive: 43>
	^self retry: #< coercing: aNumber!
> aNumber
	<primitive: 44>
	^self retry: #> coercing: aNumber!
<= aNumber
	<primitive: 45>
	^self retry: #<= coercing: aNumber!
>= aNumber
	<primitive: 46>
	^self retry: #>= coercing: aNumber!
= aNumber
	<primitive: 47>
	^self retry: #= coercing: aNumber!
~= aNumber
	<primitive: 48>
	^(self = aNumber) not!
hash
	"Equal to the hash of an Integer it is equal to."
	(self isFinite and: [self fractionPart = 0.0 and: [self abs < 1.0e9]]) ifTrue: [^self truncated].
	^((self basicAt: 4) bitShift: 6) bitXor: ((self basicAt: 3) bitXor: (self basicAt: 2))! !

!Float methodsFor: 'testing'!
isFloat
	^true!
isNaN
	^self ~= self!
isFinite
	^self - self = 0.0!
isInfinite
	^self isFinite not and: [self isNaN not]! !

!Float methodsFor: 'truncation and round off'!
truncated
	"The Integer nearest the receiver towards zero: a SmallInteger from
	the primitive, else put together 29 bits at a time."
	| e high rest |
	<primitive: 51>
	self isFinite ifFalse: [^self error: 'cannot truncate ' , self printString].
	self < 0.0 ifTrue: [^self negated truncated negated].
	e := self exponent.
	high := (self timesTwoPower: 29 - e) truncated.
	rest := self - (high asFloat timesTwoPower: e - 29).
	^(high bitShift: e - 29) + rest truncated!
fractionPart
	<primitive: 52>
	^self error: 'no fraction part of ' , self printString!
integerPart
	^self - self fractionPart! !

!Float methodsFor: 'coercing'!
generality
	^80!
coerce: aNumber
	^aNumber asFloat!
asFloat
	^self! !

!Float methodsFor: 'private'!
exponent
	"The power of two of the receiver: self = f * (2 raisedTo: self exponent),
	1 <= f abs < 2."
	<primitive: 53>
	^self primitiveFailed!
timesTwoPower: anInteger
	<primitive: 54>
	^self primitiveFailed!
mantissaAndExponent
	"The Integers m and e, m of 53 bits (fewer if subnormal), for which
	the receiver, positive and finite, is m times 2 to the e."
	| e2 |
	e2 := self exponent.
	e2 < -1022 ifTrue: [^Array with: (self timesTwoPower: 1074) truncated with: -1074].
	^Array with: (self timesTwoPower: 52 - e2) truncated with: e2 - 52! !

!Float methodsFor: 'printing'!
printString
	self isNaN ifTrue: [^'NaN'].
	self isInfinite ifTrue: [^self > 0.0 ifTrue: ['Infinity'] ifFalse: ['-Infinity']].
	self = 0.0 ifTrue: [^'0.0'].
	self < 0.0 ifTrue: [^'-' , self negated printString].
	^self printPositive!
printPositive
	"The shortest digits that read back as the receiver, and where the
	point goes; then written out plainly, or with an exponent if far from
	1. All in Integers: r / s is the value still to write, and mPlus / s
	and mMinus / s how far it may go up or down and still read back."
	| me e2 m e even be r s mPlus mMinus k t digits d low high |
	me := self mantissaAndExponent.
	m := me at: 1.
	e := me at: 2.
	e2 := self exponent.
	even := m even.
	e >= 0
		ifTrue: [
			be := 1 bitShift: e.
			m = (1 bitShift: 52)
				ifTrue: [r := m * be * 4. s := 4. mPlus := be * 2. mMinus := be]
				ifFalse: [r := m * be * 2. s := 2. mPlus := be. mMinus := be]]
		ifFalse: [
			(e = -1074 or: [m ~= (1 bitShift: 52)])
				ifTrue: [r := m * 2. s := 1 bitShift: 1 - e. mPlus := 1. mMinus := 1]
				ifFalse: [r := m * 4. s := 1 bitShift: 2 - e. mPlus := 2. mMinus := 1]].
	k := (e2 * 0.30102999566398) ceiling.
	k >= 0
		ifTrue: [s := s * (10 raisedTo: k)]
		ifFalse: [
			t := 10 raisedTo: k negated.
			r := r * t. mPlus := mPlus * t. mMinus := mMinus * t].
	[even ifTrue: [r + mPlus >= s] ifFalse: [r + mPlus > s]] whileTrue: [
		s := s * 10. k := k + 1].
	[even ifTrue: [r + mPlus * 10 < s] ifFalse: [r + mPlus * 10 <= s]] whileTrue: [
		r := r * 10. mPlus := mPlus * 10. mMinus := mMinus * 10. k := k - 1].
	digits := ''.
	[r := r * 10. mPlus := mPlus * 10. mMinus := mMinus * 10.
	 d := 0.
	 [r >= s] whileTrue: [r := r - s. d := d + 1].
	 low := even ifTrue: [r <= mMinus] ifFalse: [r < mMinus].
	 high := even ifTrue: [r + mPlus >= s] ifFalse: [r + mPlus > s].
	 low or: [high]] whileFalse: [digits := digits , (String with: (Character digitValue: d))].
	(high and: [low not or: [r * 2 >= s]]) ifTrue: [d := d + 1].
	digits := digits , (String with: (Character digitValue: d)).
	^self digits: digits point: k!
digits: digits point: k
	"0.digits times 10 to the k, written out."
	| n |
	n := digits size.
	(k > 0 and: [k <= 16]) ifTrue: [
		n <= k ifTrue: [
			^digits , (self zeros: k - n) , '.0'].
		^(digits copyFrom: 1 to: k) , '.' , (digits copyFrom: k + 1 to: n)].
	(k <= 0 and: [k > -4]) ifTrue: [
		^'0.' , (self zeros: k negated) , digits].
	^(digits copyFrom: 1 to: 1) , '.' ,
		(n = 1 ifTrue: ['0'] ifFalse: [digits copyFrom: 2 to: n]) ,
		'e' , (k - 1) printString!
zeros: n
	| z |
	z := ''.
	n timesRepeat: [z := z , '0'].
	^z! !
