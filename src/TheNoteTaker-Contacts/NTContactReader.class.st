"
I read the file of a contact: a JSON block of fields between a line `{` and a line `}`, then the free notes of the contact.

## Examples

```
NTContactReader exampleReadBack
```

## Usage

`NTContactRepository` uses `NTContactReader class>>#read:` for each contact file. I raise `NTContactParseError` when the file does not start with its fields, when the fields are not closed or not valid JSON, or when the birthday is not written yyyy-mm-dd.

## Implementation Notes

- A field I do not know is kept in `NTContact>>#otherFields` with its JSON value, so that it is written back.
- The notes are the lines after the fields, without the blank lines that separate them from the fields, joined with LF.
"
Class {
	#name : 'NTContactReader',
	#superclass : 'Object',
	#instVars : [
		'lines',
		'index',
		'contact'
	],
	#category : 'TheNoteTaker-Contacts-In-Out',
	#package : 'TheNoteTaker-Contacts',
	#tag : 'In-Out'
}

{ #category : 'examples' }
NTContactReader class >> exampleReadBack [
	"The contact read back from the file written for a contact with all kinds of fields"

	<example>
	^ (self read: (NTContactWriter write: NTContact instanceMarcus)) inspect
]

{ #category : 'reading' }
NTContactReader class >> read: aString [

	^ self new read: aString
]

{ #category : 'private' }
NTContactReader >> addressFrom: aDictionary [

	^ NTPostalAddress new
		  label: (aDictionary at: 'label' ifAbsent: [ 'other' ]);
		  street: (aDictionary at: 'street' ifAbsent: [ '' ]);
		  postalCode: (aDictionary at: 'postalCode' ifAbsent: [ '' ]);
		  city: (aDictionary at: 'city' ifAbsent: [ '' ]);
		  country: (aDictionary at: 'country' ifAbsent: [ '' ]);
		  yourself
]

{ #category : 'private' }
NTContactReader >> dateFrom: aString [
	"Answer the Date written as yyyy-mm-dd in aString"

	| parts |
	(aString isString and: [ aString matchesRegex: '\d\d\d\d-\d\d-\d\d' ]) ifFalse: [
			self errorAt: 1 reason: 'the birthday is not written yyyy-mm-dd: ' , aString printString ].
	parts := (aString substrings: '-') collect: [ :each | each asNumber ].
	^ Date year: parts first month: parts second day: parts third
]

{ #category : 'private' }
NTContactReader >> errorAt: aLineNumber reason: aString [

	NTContactParseError new
		lineNumber: aLineNumber;
		signal: ('line {1}: {2}' format: {
					 aLineNumber.
					 aString })
]

{ #category : 'private' }
NTContactReader >> field: aName value: aValue [
	"Put the field aName into the contact; a field the note taker does not know is kept as it is"

	(#( 'id' 'givenName' 'familyName' 'displayName' 'organisation' 'jobTitle' ) includes: aName) ifTrue: [
			^ contact perform: aName asSymbol asMutator with: aValue ].
	self fieldReaders
		at: aName
		ifPresent: [ :selector | self perform: selector with: aValue ]
		ifAbsent: [ contact otherFields at: aName put: aValue ]
]

{ #category : 'private' }
NTContactReader >> fieldReaders [
	"Answer the method reading each field that is not a plain String"

	^ Dictionary newFromPairs:
		  #( 'emails' #readEmails: 'phones' #readPhones: 'addresses' #readAddresses: 'websites' #readWebsites: 'birthday' #readBirthday:
		     'creationDate' #readCreationDate: 'lastModificationDate' #readLastModificationDate: 'formerIds' #readFormerIds: )
]

{ #category : 'reading' }
NTContactReader >> read: aString [
	"Answer the contact written in aString: a JSON block of fields, then its notes. Raise NTContactParseError when it cannot be read"

	lines := aString lines.
	index := 1.
	contact := NTContact new.
	self skipBlankLines.
	(index <= lines size and: [ (lines at: index) trimLeft beginsWith: '{' ]) ifFalse: [
			self errorAt: index reason: 'a contact file starts with its fields between "{" and "}"' ].
	self readFields.
	self readNotes.
	^ contact
]

{ #category : 'private' }
NTContactReader >> readAddresses: anArray [

	anArray do: [ :each | contact addAddress: (self addressFrom: each) ]
]

{ #category : 'private' }
NTContactReader >> readBirthday: aString [

	contact birthday: (self dateFrom: aString)
]

{ #category : 'private' }
NTContactReader >> readCreationDate: aString [

	contact creationDate: (DateAndTime fromString: aString)
]

{ #category : 'private' }
NTContactReader >> readEmails: anArray [

	anArray do: [ :each | contact addEmail: (each at: 'value') label: (each at: 'label' ifAbsent: [ 'other' ]) ]
]

{ #category : 'private' }
NTContactReader >> readFields [
	"Read the block of fields, from the line '{' to the line '}', as JSON"

	| start text |
	start := index.
	[ index <= lines size and: [ (lines at: index) trimBoth ~= '}' ] ] whileTrue: [ index := index + 1 ].
	index > lines size ifTrue: [ self errorAt: start reason: 'fields not closed by "}"' ].
	text := String lf join: (lines copyFrom: start to: index).
	index := index + 1.
	[ (STONReader on: text readStream) parseMapDo: [ :name :value | self field: name value: value ] ]
		on: STONReaderError
		do: [ :error | self errorAt: start reason: 'invalid fields: ' , error messageText ]
]

{ #category : 'private' }
NTContactReader >> readFormerIds: anArray [

	contact formerIds addAll: anArray
]

{ #category : 'private' }
NTContactReader >> readLastModificationDate: aString [

	contact lastModificationDate: (DateAndTime fromString: aString)
]

{ #category : 'private' }
NTContactReader >> readNotes [
	"The lines after the fields, but the blank lines between them, are the notes"

	self skipBlankLines.
	contact notes: (String lf join: (lines copyFrom: index to: lines size)) trimRight
]

{ #category : 'private' }
NTContactReader >> readPhones: anArray [

	anArray do: [ :each | contact addPhone: (each at: 'value') label: (each at: 'label' ifAbsent: [ 'other' ]) ]
]

{ #category : 'private' }
NTContactReader >> readWebsites: anArray [

	anArray do: [ :each | contact addWebsite: each ]
]

{ #category : 'private' }
NTContactReader >> skipBlankLines [

	[ index <= lines size and: [ (lines at: index) trimBoth isEmpty ] ] whileTrue: [ index := index + 1 ]
]
