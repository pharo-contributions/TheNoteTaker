"
I am the result of adding the contacts of another address book to an `NTContactRepository`: I sort them into those that were added, those already there that got something new, and those that brought nothing new.

## Examples

```
NTContactImport instanceMixed
```

## Design Rationale

- I hold the contacts, not only their numbers: the contacts pane shows the first one, and fills its form again when the contact shown was completed.
- `completed` and `unchanged` hold the contacts of the repository, not those read from the file, which are dropped.

## Usage

`NTContactRepository>>import:` creates me, fills me and answers me. `NTContactsPresenter>>importFile:` tells the user what I hold. I describe one import and am not kept.
"
Class {
	#name : 'NTContactImport',
	#superclass : 'Object',
	#instVars : [
		'added',
		'completed',
		'unchanged'
	],
	#category : 'TheNoteTaker-Contacts-Model',
	#package : 'TheNoteTaker-Contacts',
	#tag : 'Model'
}

{ #category : 'instances' }
NTContactImport class >> instanceMixed [
	"Marcus got an email, Anne is new"

	<sampleInstance>
	| repository marcus anne |
	repository := NTContactRepository on: FileSystem memory root / 'contacts'.
	repository newContactNamed: 'Marcus Denker'.
	marcus := NTContact instanceMarcus.
	anne := NTContact new
		        id: 'anne';
		        givenName: 'Anne';
		        yourself.
	^ repository import: {
			  marcus.
			  anne }
]

{ #category : 'adding' }
NTContactImport >> add: aContact completed: aBoolean [
	"Record that aContact, already there, was completed or not. Several cards may be about the same contact: it is recorded once, as added when this import added it, otherwise as completed when one of the cards completed it"

	(added includes: aContact) ifTrue: [ ^ self ].
	(completed includes: aContact) ifTrue: [ ^ self ].
	aBoolean ifFalse: [
			(unchanged includes: aContact) ifFalse: [ unchanged add: aContact ].
			^ self ].
	unchanged remove: aContact ifAbsent: [ ].
	completed add: aContact
]

{ #category : 'adding' }
NTContactImport >> addAdded: aContact [

	added add: aContact
]

{ #category : 'accessing' }
NTContactImport >> added [

	^ added
]

{ #category : 'accessing' }
NTContactImport >> completed [

	^ completed
]

{ #category : 'initialization' }
NTContactImport >> initialize [

	super initialize.
	added := OrderedCollection new.
	completed := OrderedCollection new.
	unchanged := OrderedCollection new
]

{ #category : 'accessing' }
NTContactImport >> unchanged [

	^ unchanged
]
