"
I am a link from a note to a task list, written `@task(id)` in the note text: id is the id of the task list (`NTTask>>#id`), matched ignoring case.

- `NTTaskLink allIn: aString` answers the links of a text, `NTTaskLink in: aString at: anIndex` the link around a position (the cursor).
- `interval` covers the whole link, from @ to ).
- `NTTaskLink writeId: anId` answers the text of a link.
- `NTTaskLink partialIdBefore: anIndex in: aString` answers the id being typed after an unclosed `@task(`, for the completion of the note editor.
"
Class {
	#name : 'NTTaskLink',
	#superclass : 'Object',
	#instVars : [
		'id',
		'interval'
	],
	#category : 'TheNoteTaker',
	#package : 'TheNoteTaker'
}

{ #category : 'parsing' }
NTTaskLink class >> allIn: aString [
	"Answer the links @task(id) of aString, in order; an empty id is not a link"

	| links start |
	links := OrderedCollection new.
	start := 1.
	[ (start := aString findString: self prefix startingAt: start) > 0 ] whileTrue: [
			| close contents |
			close := aString indexOf: $) startingAt: start + self prefix size.
			close = 0 ifTrue: [ ^ links asArray ].
			contents := aString copyFrom: start + self prefix size to: close - 1.
			((contents includesAny: String crlf) or: [ contents trimBoth isEmpty ]) ifFalse: [
				links add: (self id: contents trimBoth interval: (start to: close)) ].
			start := start + self prefix size ].
	^ links asArray
]

{ #category : 'instance creation' }
NTTaskLink class >> id: aString interval: anInterval [

	^ self new setId: aString interval: anInterval
]

{ #category : 'parsing' }
NTTaskLink class >> in: aString at: anIndex [
	"Answer the link of aString that holds the position anIndex (a cursor just after its ) counts), or nil"

	^ (self allIn: aString) detect: [ :each | anIndex between: each interval first and: each interval last + 1 ] ifNone: [ nil ]
]

{ #category : 'parsing' }
NTTaskLink class >> partialIdBefore: anIndex in: aString [
	"When the text before the position anIndex ends with @task( and an id being typed (no ) nor line end yet), answer that id, maybe empty; otherwise nil"

	| before start typed |
	before := aString copyFrom: 1 to: (anIndex - 1 min: aString size).
	start := before reversed findString: self prefix reversed startingAt: 1.
	start = 0 ifTrue: [ ^ nil ].
	typed := before copyFrom: before size - start + 2 to: before size.
	(typed includesAny: ')' , String crlf) ifTrue: [ ^ nil ].
	^ typed
]

{ #category : 'accessing' }
NTTaskLink class >> prefix [

	^ '@task('
]

{ #category : 'writing' }
NTTaskLink class >> writeId: aString [

	^ self prefix , aString , ')'
]

{ #category : 'accessing' }
NTTaskLink >> id [

	^ id
]

{ #category : 'accessing' }
NTTaskLink >> interval [

	^ interval
]

{ #category : 'printing' }
NTTaskLink >> printOn: aStream [

	aStream nextPutAll: (self class writeId: id)
]

{ #category : 'initialization' }
NTTaskLink >> setId: aString interval: anInterval [

	id := aString.
	interval := anInterval
]
