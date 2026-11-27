"Processes, after the Blue Book (chapters 15 and 29): Process, Semaphore,
ProcessorScheduler and the linked lists they are kept in, with the
primitives signal (85), wait (86), resume (87) and suspend (88). The
layouts of their fields are as vm/interp.h expects.

There is one global ProcessorScheduler, Processor, made with the first
image, whose active process runs the start. A process runs until it
waits, is suspended, or a process of higher priority is ready; processes
of the same priority take turns only when one yields."!

Object subclass: #Link
	instanceVariableNames: 'nextLink'
	classVariableNames: ''
	poolDictionaries: ''
	category: 'Kernel-Processes'!

Link subclass: #Process
	instanceVariableNames: 'suspendedContext priority myList'
	classVariableNames: ''
	poolDictionaries: ''
	category: 'Kernel-Processes'!

Collection subclass: #LinkedList
	instanceVariableNames: 'firstLink lastLink'
	classVariableNames: ''
	poolDictionaries: ''
	category: 'Kernel-Processes'!

LinkedList subclass: #Semaphore
	instanceVariableNames: 'excessSignals'
	classVariableNames: ''
	poolDictionaries: ''
	category: 'Kernel-Processes'!

Object subclass: #ProcessorScheduler
	instanceVariableNames: 'quiescentProcessLists activeProcess'
	classVariableNames: ''
	poolDictionaries: ''
	category: 'Kernel-Processes'!

Object subclass: #Delay
	instanceVariableNames: 'duration'
	classVariableNames: ''
	poolDictionaries: ''
	category: 'Kernel-Processes'!

Object subclass: #SharedQueue
	instanceVariableNames: 'items readSynch accessProtect'
	classVariableNames: ''
	poolDictionaries: ''
	category: 'Kernel-Processes'!

Smalltalk at: #FrameSemaphore put: nil!

!Link methodsFor: 'accessing'!
nextLink
	^nextLink!
nextLink: aLink
	nextLink := aLink! !

!LinkedList methodsFor: 'accessing'!
first
	^firstLink!
isEmpty
	^firstLink == nil!
size
	| n link |
	n := 0.
	link := firstLink.
	[link == nil] whileFalse: [n := n + 1. link := link nextLink].
	^n! !

!LinkedList methodsFor: 'enumerating'!
do: aBlock
	| link |
	link := firstLink.
	[link == nil] whileFalse: [aBlock value: link. link := link nextLink]! !

!LinkedList methodsFor: 'adding'!
addLast: aLink
	lastLink == nil
		ifTrue: [firstLink := aLink]
		ifFalse: [lastLink nextLink: aLink].
	lastLink := aLink.
	^aLink!
add: aLink
	^self addLast: aLink! !

!LinkedList methodsFor: 'removing'!
removeFirst
	| link |
	link := firstLink.
	link == nil ifTrue: [^self error: 'the list is empty'].
	firstLink := link nextLink.
	firstLink == nil ifTrue: [lastLink := nil].
	link nextLink: nil.
	^link!
remove: aLink
	| prev |
	firstLink == aLink ifTrue: [^self removeFirst].
	prev := firstLink.
	[prev == nil] whileFalse: [
		prev nextLink == aLink ifTrue: [
			prev nextLink: aLink nextLink.
			lastLink == aLink ifTrue: [lastLink := prev].
			aLink nextLink: nil.
			^aLink].
		prev := prev nextLink].
	^nil! !

!Semaphore class methodsFor: 'instance creation'!
new
	^self basicNew initSignals!
forMutualExclusion
	^self new signal; yourself! !

!Semaphore methodsFor: 'communication'!
signal
	"Let the first process waiting go on, or if none waits, the next to wait."
	<primitive: 85>
	^self primitiveFailed!
wait
	"Go on if a signal is waiting; else wait for one."
	<primitive: 86>
	^self primitiveFailed!
critical: aBlock
	"Run aBlock with no other process running it, or anything else
	critical on the receiver, at the same time."
	| result |
	self wait.
	result := aBlock value.
	self signal.
	^result! !

!Semaphore methodsFor: 'accessing'!
excessSignals
	^excessSignals! !

!Semaphore methodsFor: 'printing'!
printString
	^'a Semaphore (' , excessSignals printString , ' signals, ' , self size printString , ' waiting)'! !

!Semaphore methodsFor: 'private'!
initSignals
	excessSignals := 0! !

!Process class methodsFor: 'instance creation'!
forContext: aContext priority: anInteger
	^self new setContext: aContext priority: anInteger! !

!Process methodsFor: 'changing process state'!
resume
	"Let the receiver, suspended, run again: at once if its priority is
	higher than the active process's."
	<primitive: 87>
	^self error: 'only a suspended process can be resumed'!
suspend
	"Stop the receiver until it is resumed; the active process, or one
	waiting to run."
	<primitive: 88>
	^self error: 'this process cannot be suspended'!
terminate
	"Stop the receiver for good."
	self == Processor activeProcess ifTrue: [^self primitiveTerminate].
	myList == nil ifFalse: [self suspend].
	suspendedContext := nil! !

!Process methodsFor: 'private'!
primitiveTerminate
	<primitive: 142>
	^self primitiveFailed! !

!Process methodsFor: 'accessing'!
priority
	^priority!
priority: anInteger
	priority := anInteger!
suspendedContext
	^suspendedContext!
suspendedContext: aContext
	suspendedContext := aContext!
isActive
	^self == Processor activeProcess!
isWaiting
	"Ready to run, or waiting on a Semaphore."
	^myList notNil!
isTerminated
	^suspendedContext == nil and: [self isActive not]! !

!Process methodsFor: 'printing'!
printString
	^'a Process at ' , priority printString ,
		(self isActive ifTrue: [', running'] ifFalse: [self isTerminated ifTrue: [', terminated'] ifFalse: ['']])! !

!Process methodsFor: 'private'!
setContext: aContext priority: anInteger
	suspendedContext := aContext.
	priority := anInteger! !

!ProcessorScheduler methodsFor: 'accessing'!
activeProcess
	^activeProcess!
activePriority
	^activeProcess priority!
highestPriority
	^quiescentProcessLists size! !

!ProcessorScheduler methodsFor: 'priority names'!
systemBackgroundPriority
	^1!
userBackgroundPriority
	^3!
userSchedulingPriority
	^4!
userInterruptPriority
	^5!
lowIOPriority
	^6!
highIOPriority
	^7!
timingPriority
	^8! !

!ProcessorScheduler methodsFor: 'process state change'!
yield
	"Let the processes of the same priority that are ready run first,
	as the Blue Book does it: a new one signals a Semaphore this one waits
	on, and goes to the back of the line."
	| semaphore |
	semaphore := Semaphore new.
	[semaphore signal] fork.
	semaphore wait!
terminateActive
	activeProcess terminate! !

!ProcessorScheduler methodsFor: 'printing'!
printString
	^'Processor'! !

!BlockContext methodsFor: 'scheduling'!
newProcess
	"A Process that will run the receiver, a block of no arguments, at the
	active process's priority, and end when it does; suspended."
	^self newProcessAt: Processor activePriority!
newProcessAt: anInteger
	| outer |
	outer := [self value. Processor terminateActive].
	outer prepareToRun.
	^Process forContext: outer priority: anInteger!
fork
	^self newProcess resume; yourself!
forkAt: anInteger
	^(self newProcessAt: anInteger) resume; yourself! !

!BlockContext methodsFor: 'private'!
prepareToRun
	"Set to run from the start, with nothing to return to."
	sender := nil.
	instructionPointer := startpc.
	stackPointer := 5 + nargs! !

!Delay class methodsFor: 'instance creation'!
forMilliseconds: anInteger
	^self new setDuration: anInteger!
forSeconds: anInteger
	^self forMilliseconds: anInteger * 1000! !

!Delay methodsFor: 'waiting'!
wait
	"Wait, a frame at a time, until the time is up; other processes run.
	The host's clock begins again at each visit, so after a snapshot is
	resumed it may be far behind the time waited for: then the wait
	begins again from now, instead of lasting till the clock catches up."
	| until now |
	until := System millisecondClock + duration.
	[now := System millisecondClock. now < until] whileTrue: [
		until - now > duration ifTrue: [until := now + duration].
		System yield]! !

!Delay methodsFor: 'private'!
setDuration: anInteger
	duration := anInteger! !

!SharedQueue class methodsFor: 'instance creation'!
new
	^self basicNew setQueue! !

!SharedQueue methodsFor: 'accessing'!
nextPut: anObject
	accessProtect critical: [items addLast: anObject].
	readSynch signal.
	^anObject!
next
	"The first thing put, waiting for one if there is none."
	| item |
	readSynch wait.
	accessProtect critical: [item := items removeFirst].
	^item!
size
	^items size!
isEmpty
	^items isEmpty! !

!SharedQueue methodsFor: 'private'!
setQueue
	items := OrderedCollection new.
	readSynch := Semaphore new.
	accessProtect := Semaphore forMutualExclusion! !
