"
I write the file of a contact: its fields as a JSON block, one field per line, then its free notes after a blank line.

## Examples

```
NTContactWriter exampleFileOfMarcus
```

## Design Rationale

- The fields are JSON (written with `STONJSON`), as the metadata of the task lists, so that quotes, backslashes, lists and objects are written safely.
- The known fields come in a fixed order, then the other fields in their order; empty fields are left out, so that files stay short.
- The file uses LF line endings, whatever the line endings of the notes.

## Usage

`NTContactRepository>>#save:at:` uses `NTContactWriter class>>#write:`; `NTContactReader` reads what I write.
"
Class {
	#name : 'NTContactWriter',
	#superclass : 'Object',
	#instVars : [
		'stream'
	],
	#category : 'TheNoteTaker-Contacts-In-Out',
	#package : 'TheNoteTaker-Contacts',
	#tag : 'In-Out'
}

{ #category : 'examples' }
NTContactWriter class >> exampleFileOfMarcus [
	"The file written for a contact with all kinds of fields"

	<example>
	^ (self write: NTContact instanceMarcus) inspect
]

{ #category : 'writing' }
NTContactWriter class >> write: aContact [

	^ self new write: aContact
]

{ #category : 'private' }
NTContactWriter >> addressFields: aPostalAddress [

	^ OrderedDictionary newFrom: ({
			   'label' -> aPostalAddress label.
			   'street' -> aPostalAddress street.
			   'postalCode' -> aPostalAddress postalCode.
			   'city' -> aPostalAddress city.
			   'country' -> aPostalAddress country } select: [ :each | each value isNotNil and: [ each value isNotEmpty ] ])
]

{ #category : 'private' }
NTContactWriter >> dateFieldsOf: aContact [

	^ {
		  'birthday' -> (aContact birthday ifNotNil: [ :date | date yyyymmdd ]).
		  'creationDate' -> (aContact creationDate ifNotNil: [ :date | date printString ]).
		  'lastModificationDate' -> (aContact lastModificationDate ifNotNil: [ :date | date printString ]) } select: [ :each | each value isNotNil ]
]

{ #category : 'private' }
NTContactWriter >> fieldsOf: aContact [
	"Answer the fields of aContact as name -> JSON value: the known fields in a fixed order, then the other fields in their order. Empty fields are left out"

	^ OrderedCollection new
		  add: 'id' -> aContact id;
		  addAll: (self nameFieldsOf: aContact);
		  addAll: (self listFieldsOf: aContact);
		  addAll: (self dateFieldsOf: aContact);
		  addAll: aContact otherFields associations;
		  yourself
]

{ #category : 'private' }
NTContactWriter >> labeledValueFields: aLabeledValue [

	^ OrderedDictionary new
		  at: 'label' put: aLabeledValue label;
		  at: 'value' put: aLabeledValue value;
		  yourself
]

{ #category : 'private' }
NTContactWriter >> listFieldsOf: aContact [

	^ {
		  ('formerIds' -> aContact formerIds asArray).
		  ('emails' -> (aContact emails collect: [ :each | self labeledValueFields: each ] as: Array)).
		  ('phones' -> (aContact phones collect: [ :each | self labeledValueFields: each ] as: Array)).
		  ('addresses' -> (aContact addresses collect: [ :each | self addressFields: each ] as: Array)).
		  ('websites' -> aContact websites asArray) } reject: [ :each | each value isEmpty ]
]

{ #category : 'private' }
NTContactWriter >> nameFieldsOf: aContact [

	^ {
		  'givenName' -> aContact givenName.
		  'familyName' -> aContact familyName.
		  'displayName' -> aContact displayName.
		  'organisation' -> aContact organisation.
		  'jobTitle' -> aContact jobTitle } reject: [ :each | each value isEmpty ]
]

{ #category : 'private' }
NTContactWriter >> newLine [

	stream nextPut: Character lf
]

{ #category : 'writing' }
NTContactWriter >> write: aContact [
	"Answer the contents of the file of aContact: its fields as a JSON block, then its notes after a blank line"

	stream := WriteStream on: String new.
	self writeFieldsOf: aContact.
	self writeNotesOf: aContact.
	^ stream contents
]

{ #category : 'private' }
NTContactWriter >> writeFieldsOf: aContact [

	stream nextPut: ${.
	self newLine.
	(self fieldsOf: aContact)
		do: [ :each |
				stream
					nextPutAll: '  ';
					nextPutAll: (STONJSON toString: each key);
					nextPutAll: ' : ';
					nextPutAll: (STONJSON toString: each value) ]
		separatedBy: [
				stream nextPut: $,.
				self newLine ].
	self newLine.
	stream nextPut: $}.
	self newLine
]

{ #category : 'private' }
NTContactWriter >> writeNotesOf: aContact [
	"The notes follow the fields after a blank line, with LF line endings, and end with a line ending"

	| notes |
	notes := aContact notes withUnixLineEndings trimRight.
	notes ifEmpty: [ ^ self ].
	self newLine.
	stream nextPutAll: notes.
	self newLine
]
