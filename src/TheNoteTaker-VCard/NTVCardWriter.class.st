"
I write `NTContact`s as vCard 3.0 text, the version all address books read, so that a user can export contacts from the note taker.

## Examples

```
NTVCardWriter exampleMarcus
```

## Design Rationale

- I write 3.0, not 4.0: Apple Contacts and older tools read 3.0 everywhere.
- I write back the `otherFields` read by `NTVCardReader`, uppercased, one line per value: a round trip keeps the properties the note taker doesn't know.
- Lines end with CRLF and are folded at 75 characters, as the vCard format asks.

## Usage

`NTContactsPresenter>>exportTo:` sends `NTVCardWriter write: aCollection` with the contacts shown in the pane. An instance writes one text and is not reused.
"
Class {
	#name : 'NTVCardWriter',
	#superclass : 'Object',
	#instVars : [
		'stream'
	],
	#category : 'TheNoteTaker-VCard',
	#package : 'TheNoteTaker-VCard'
}

{ #category : 'examples' }
NTVCardWriter class >> exampleMarcus [
	"The vCard 3.0 of a contact with all kinds of fields"

	<example>
	^ (self write: { NTContact instanceMarcus }) inspect
]

{ #category : 'writing' }
NTVCardWriter class >> write: aCollection [

	^ self new write: aCollection
]

{ #category : 'private' }
NTVCardWriter >> escape: aString [
	"Escape the backslashes, commas, semicolons and line ends of a value"

	^ String streamContents: [ :out |
		  aString withUnixLineEndings do: [ :each |
			  each = Character lf
				  ifTrue: [ out nextPutAll: '\n' ]
				  ifFalse: [
					  ('\,;' includes: each) ifTrue: [ out nextPut: $\ ].
					  out nextPut: each ] ] ]
]

{ #category : 'private' }
NTVCardWriter >> line: aString [
	"Write a line, folded so that no line is longer than 75 characters: the next ones start with a space"

	| rest |
	stream nextPutAll: (aString first: (aString size min: 75)).
	rest := aString allButFirst: (aString size min: 75).
	[ rest isEmpty ] whileFalse: [
			stream
				nextPutAll: String crlf;
				space;
				nextPutAll: (rest first: (rest size min: 74)).
			rest := rest allButFirst: (rest size min: 74) ].
	stream nextPutAll: String crlf
]

{ #category : 'private' }
NTVCardWriter >> property: aName type: aType value: aString [

	(aString isNil or: [ aString isEmpty ]) ifTrue: [ ^ self ].
	self line: ('{1}{2}:{3}' format: {
				 aName.
				 self typeParameter: aType.
				 self escape: aString })
]

{ #category : 'private' }
NTVCardWriter >> property: aName value: aString [
	"Write the property aName, unless aString is empty"

	self property: aName type: '' value: aString
]

{ #category : 'private' }
NTVCardWriter >> structured: aCollection [

	^ ';' join: (aCollection collect: [ :each | self escape: (each ifNil: [ '' ]) ])
]

{ #category : 'private' }
NTVCardWriter >> typeOfLabel: aString [
	"Answer the TYPE of an email or an address of label aString, empty for other"

	^ (#( 'work' 'home' ) includes: aString)
		  ifTrue: [ aString asUppercase ]
		  ifFalse: [ '' ]
]

{ #category : 'private' }
NTVCardWriter >> typeOfPhoneLabel: aString [

	^ aString = 'mobile'
		  ifTrue: [ 'CELL' ]
		  ifFalse: [ self typeOfLabel: aString ]
]

{ #category : 'private' }
NTVCardWriter >> typeParameter: aType [

	^ aType ifEmpty: [ '' ] ifNotEmpty: [ ';TYPE=' , aType ]
]

{ #category : 'writing' }
NTVCardWriter >> write: aCollection [
	"Answer the vCards 3.0 of the contacts of aCollection, one after the other, with CRLF line endings"

	stream := WriteStream on: String new.
	aCollection do: [ :each | self writeCard: each ].
	^ stream contents
]

{ #category : 'private' }
NTVCardWriter >> writeAddress: aPostalAddress [
	"ADR is post office box;extended address;street;city;region;postal code;country"

	self line: ('ADR{1}:{2}' format: {
				 (self typeParameter: (self typeOfLabel: aPostalAddress label)).
				 (self structured: {
						  ''.
						  ''.
						  aPostalAddress street.
						  aPostalAddress city.
						  ''.
						  aPostalAddress postalCode.
						  aPostalAddress country }) })
]

{ #category : 'private' }
NTVCardWriter >> writeCard: aContact [

	self line: 'BEGIN:VCARD'.
	self line: 'VERSION:3.0'.
	self line: 'N:' , (self structured: { aContact familyName. aContact givenName. ''. ''. '' }).
	self line: 'FN:' , (self escape: aContact name).
	self property: 'ORG' value: aContact organisation.
	self property: 'TITLE' value: aContact jobTitle.
	aContact emails do: [ :each | self property: 'EMAIL' type: (self typeOfLabel: each label) value: each value ].
	aContact phones do: [ :each | self property: 'TEL' type: (self typeOfPhoneLabel: each label) value: each value ].
	aContact addresses do: [ :each | self writeAddress: each ].
	aContact websites do: [ :each | self property: 'URL' value: each ].
	aContact birthday ifNotNil: [ :date | self line: 'BDAY:' , date yyyymmdd ].
	self property: 'NOTE' value: aContact notes.
	self writeOtherFieldsOf: aContact.
	self line: 'END:VCARD'
]

{ #category : 'private' }
NTVCardWriter >> writeOtherFieldsOf: aContact [
	"The fields kept from a vCard are written back; a field of several values gives one line per value. Values that are not text are left out"

	aContact otherFields keysAndValuesDo: [ :name :value |
			(value isString ifTrue: [ { value } ] ifFalse: [ value isArray ifTrue: [ value ] ifFalse: [ #(  ) ] ]) do: [ :each |
				each isString ifTrue: [ self property: name asUppercase value: each ] ] ]
]
