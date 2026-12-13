"
I represent a link written in a text of the note taker, a note or a task list: a prefix, an id and a closing parenthesis, such as `@task(release)` or `@contact(marcus-denker)`. My subclasses are the kinds of links: `NTTaskLink`, `NTContactLink` and `NTWaitingLink`.

## Examples

```
NTLink exampleLinksOfAText
```

## Design Rationale

- A kind of link is only its prefix (`prefix`, class side): finding links (`allIn:`), the link at a position (`in:at:`), writing one (`writeId:`) and the id being typed (`partialIdBefore:in:`) are shared. `allKindsIn:`, `anyIn:at:` and `kindTypedBefore:in:` work on all kinds at once.
- I am in the core package, without user interface: what is opened, found or proposed is asked to an editor by double dispatch (`openIn:`, `targetIn:`, class-side `repositoryIn:` and `chooserIn:`). The editor is `NTTextLinks`.
- `helpFor:` answers the help of my underline, saying when what I link to is missing; nil means I am plain text.
- Ids are matched ignoring case by the repositories.

## Usage

`NTTextLinks` finds my instances in the text it decorates, and opens them on Cmd+click. They are created for each search and not kept: they are immutable. `interval` covers the whole link, from @ to ).
"
Class {
	#name : 'NTLink',
	#superclass : 'Object',
	#instVars : [
		'id',
		'interval'
	],
	#category : 'TheNoteTaker',
	#package : 'TheNoteTaker'
}

{ #category : 'finding' }
NTLink class >> allIn: aString [
	"Answer my links of aString, in order; an empty id is not a link"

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

{ #category : 'finding' }
NTLink class >> allKindsIn: aString [
	"Answer the links of all kinds of aString, in their order in the text"

	^ (self kinds flatCollect: [ :each | each allIn: aString ] as: Array) sort: [ :a :b | a interval first <= b interval first ]
]

{ #category : 'finding' }
NTLink class >> anyIn: aString at: anIndex [
	"Answer the link of any kind of aString that holds the position anIndex, or nil"

	^ (self allKindsIn: aString) detect: [ :each | anIndex between: each interval first and: each interval last + 1 ] ifNone: [ nil ]
]

{ #category : 'completion' }
NTLink class >> chooserIn: anEditor [
	"Answer the chooser anEditor opens to complete or insert one of my links"

	^ self subclassResponsibility
]

{ #category : 'examples' }
NTLink class >> exampleLinksOfAText [
	"The links of all kinds of a text, in their order"

	<example>
	^ (self allKindsIn: 'Ask @contact(marcus-denker) about @task(release); @waitingOthers(anne-dupont)') inspect
]

{ #category : 'instance creation' }
NTLink class >> id: aString interval: anInterval [

	^ self new setId: aString interval: anInterval
]

{ #category : 'finding' }
NTLink class >> in: aString at: anIndex [
	"Answer my link of aString that holds the position anIndex (a cursor just after its ) counts), or nil"

	^ (self allIn: aString) detect: [ :each | anIndex between: each interval first and: each interval last + 1 ] ifNone: [ nil ]
]

{ #category : 'completion' }
NTLink class >> kindTypedBefore: anIndex in: aString [
	"Answer the class of the link whose prefix ends just before the position anIndex, or nil: its ( was just typed"

	^ self kinds detect: [ :each | (each partialIdBefore: anIndex in: aString) = '' ] ifNone: [ nil ]
]

{ #category : 'accessing' }
NTLink class >> kinds [
	"Answer the classes of the links of the note taker"

	^ self allSubclasses
]

{ #category : 'completion' }
NTLink class >> partialIdBefore: anIndex in: aString [
	"When the text before the position anIndex ends with my prefix and an id being typed (no ) nor line end yet), answer that id, maybe empty; otherwise nil"

	| before start typed |
	before := aString copyFrom: 1 to: (anIndex - 1 min: aString size).
	start := before reversed findString: self prefix reversed startingAt: 1.
	start = 0 ifTrue: [ ^ nil ].
	typed := before copyFrom: before size - start + 2 to: before size.
	(typed includesAny: ')' , String crlf) ifTrue: [ ^ nil ].
	^ typed
]

{ #category : 'accessing' }
NTLink class >> prefix [
	"Answer the text starting my links, up to their (, as '@task('"

	^ self subclassResponsibility
]

{ #category : 'opening' }
NTLink class >> repositoryIn: anEditor [
	"Answer the repository of what my links link to, from anEditor, or nil when it has none: my links are then plain text"

	^ self subclassResponsibility
]

{ #category : 'writing' }
NTLink class >> writeId: aString [

	^ '{1}{2})' format: {
			  self prefix.
			  aString }
]

{ #category : 'printing' }
NTLink >> helpFor: aTargetOrNil [
	"Answer the help of my underline: what I link to (aTargetOrNil, nil when it is missing)"

	^ self subclassResponsibility
]

{ #category : 'accessing' }
NTLink >> id [

	^ id
]

{ #category : 'accessing' }
NTLink >> interval [
	"Answer the positions of the whole link in its text, from @ to )"

	^ interval
]

{ #category : 'opening' }
NTLink >> openIn: anEditor [
	"Ask anEditor to open what I link to"

	^ self subclassResponsibility
]

{ #category : 'printing' }
NTLink >> printOn: aStream [

	aStream nextPutAll: (self class writeId: id)
]

{ #category : 'initialization' }
NTLink >> setId: aString interval: anInterval [

	id := aString.
	interval := anInterval
]

{ #category : 'opening' }
NTLink >> targetIn: anEditor [
	"Answer what I link to, found by anEditor, or nil when it is missing"

	^ self subclassResponsibility
]
