"
I represent a person of the address book of the note taker: their name, organisation, emails, phones, postal addresses, websites, birthday and free notes. Notes and task lists refer to me by my id, as in `@contact(marcus-denker)`.

## Examples

```
NTContact instanceMarcus
```

## Design Rationale

- My id is made from my name when I am created (`NTContact class>>#idFromName:`), but it is not recomputed when my name changes, so that the links to me stay valid. It can be changed on purpose. `formerIds` are the ids of the contacts merged into me (`mergeFrom:`): the links to them are links to me.
- `name` is my display name when it is set (for example ""Prof. Marcus Denker""), otherwise my given name then my family name.
- Emails and phones are `NTLabeledValue`s (labels such as work, home, mobile, other); addresses are `NTPostalAddress`es; websites are Strings. There can be several of each.
- `otherFields` keeps the fields of my file that the note taker does not know, for example from a vCard import, as name -> JSON value: they are written back when I am saved, so nothing is lost.
- My notes are the free Markdown text written below my fields in my file.

## Usage

1. `NTContactRepository>>#newContactNamed:` creates me and saves me; `NTContactReader` creates me when my file is read.
2. My repository keeps me and saves me (`NTContactRepository>>#save:`) after I am changed.

I am mutable. My file (`fileReference`) is given once by my repository and does not change afterwards, even when my id does.
"
Class {
	#name : 'NTContact',
	#superclass : 'Object',
	#instVars : [
		'id',
		'givenName',
		'familyName',
		'displayName',
		'organisation',
		'jobTitle',
		'emails',
		'phones',
		'addresses',
		'websites',
		'birthday',
		'notes',
		'otherFields',
		'fileReference',
		'creationDate',
		'lastModificationDate',
		'formerIds'
	],
	#category : 'TheNoteTaker-Contacts-Model',
	#package : 'TheNoteTaker-Contacts',
	#tag : 'Model'
}

{ #category : 'ids' }
NTContact class >> idFromName: aString [
	"Answer the id given to a contact named aString: its words in lowercase, joined by hyphens (Marcus Denker gives marcus-denker). Only letters, accented ones included, and digits are kept"

	| words |
	words := (aString asLowercase collect: [ :each |
		          (each isLetter or: [ each isDigit ])
			          ifTrue: [ each ]
			          ifFalse: [ Character space ] ]) substrings.
	^ words
		  ifEmpty: [ 'contact' ]
		  ifNotEmpty: [ $- join: words ]
]

{ #category : 'instances' }
NTContact class >> instanceMarcus [

	<sampleInstance>
	^ self new
		  id: 'marcus-denker';
		  givenName: 'Marcus';
		  familyName: 'Denker';
		  organisation: 'Inria';
		  addEmail: 'marcus@inria.fr' label: 'work';
		  addPhone: '+33 6 00 00 00 00' label: 'mobile';
		  addAddress: NTPostalAddress instanceWorkAddress;
		  addWebsite: 'https://marcusdenker.de';
		  notes: 'Met at ESUG.';
		  yourself
]

{ #category : 'adding' }
NTContact >> addAddress: aPostalAddress [

	addresses add: aPostalAddress
]

{ #category : 'adding' }
NTContact >> addEmail: aString label: aLabel [

	emails add: (NTLabeledValue label: aLabel value: aString)
]

{ #category : 'adding' }
NTContact >> addPhone: aString label: aLabel [

	phones add: (NTLabeledValue label: aLabel value: aString)
]

{ #category : 'adding' }
NTContact >> addWebsite: aString [

	websites add: aString
]

{ #category : 'accessing' }
NTContact >> addresses [

	^ addresses
]

{ #category : 'accessing' }
NTContact >> birthday [

	^ birthday
]

{ #category : 'accessing' }
NTContact >> birthday: aDateOrNil [

	birthday := aDateOrNil
]

{ #category : 'completing' }
NTContact >> completeFrom: aContact [
	"Add the phones and emails of aContact that I do not have; answer whether there was one. My other fields stay as they are"

	| hasNew |
	hasNew := false.
	aContact phones do: [ :each |
			(self hasPhone: each value) ifFalse: [
					self addPhone: each value label: each label.
					hasNew := true ] ].
	aContact emails do: [ :each |
			(self hasEmail: each value) ifFalse: [
					self addEmail: each value label: each label.
					hasNew := true ] ].
	^ hasNew
]

{ #category : 'accessing' }
NTContact >> creationDate [

	^ creationDate
]

{ #category : 'accessing' }
NTContact >> creationDate: aDateAndTime [

	creationDate := aDateAndTime
]

{ #category : 'accessing' }
NTContact >> displayName [

	^ displayName
]

{ #category : 'accessing' }
NTContact >> displayName: aString [

	displayName := aString
]

{ #category : 'accessing' }
NTContact >> emails [

	^ emails
]

{ #category : 'accessing' }
NTContact >> familyName [

	^ familyName
]

{ #category : 'accessing' }
NTContact >> familyName: aString [

	familyName := aString
]

{ #category : 'accessing' }
NTContact >> fileReference [

	^ fileReference
]

{ #category : 'accessing' }
NTContact >> fileReference: aFileReference [

	fileReference := aFileReference
]

{ #category : 'ids' }
NTContact >> formerIds [
	"The ids of the contacts merged into me: the links to them are now links to me"

	^ formerIds ifNil: [ formerIds := OrderedCollection new ]
]

{ #category : 'accessing' }
NTContact >> givenName [

	^ givenName
]

{ #category : 'accessing' }
NTContact >> givenName: aString [

	givenName := aString
]

{ #category : 'testing' }
NTContact >> hasEmail: aString [
	"Answer whether aString is one of my emails, ignoring case"

	^ emails anySatisfy: [ :each | each value trimBoth sameAs: aString trimBoth ]
]

{ #category : 'ids' }
NTContact >> hasFormerId: aString [

	^ self formerIds anySatisfy: [ :each | each sameAs: aString ]
]

{ #category : 'ids' }
NTContact >> hasId: aString [
	"Answer whether aString is my id or the one of a contact merged into me, ignoring case"

	^ (id sameAs: aString) or: [ self hasFormerId: aString ]
]

{ #category : 'testing' }
NTContact >> hasNameOf: aContact [
	"Answer whether aContact has my name, ignoring case and the number of spaces"

	^ (' ' join: self name substrings) sameAs: (' ' join: aContact name substrings)
]

{ #category : 'testing' }
NTContact >> hasPhone: aString [
	"Answer whether aString is one of my phones, whatever the spaces and punctuation"

	| significant |
	significant := [ :phone | phone select: [ :each | each isAlphaNumeric or: [ each = $+ ] ] ].
	^ phones anySatisfy: [ :each | (significant value: each value) = (significant value: aString) ]
]

{ #category : 'accessing' }
NTContact >> id [

	^ id
]

{ #category : 'accessing' }
NTContact >> id: aString [

	id := aString
]

{ #category : 'accessing' }
NTContact >> informationCount [
	"Answer how many things are known about me: the contact with the most is the best one to keep in a merge"

	^ emails size + phones size + addresses size + websites size + ({
		   givenName.
		   familyName.
		   organisation.
		   jobTitle.
		   notes } count: [ :each | each isNotEmpty ]) + (birthday ifNil: [ 0 ] ifNotNil: [ 1 ])
]

{ #category : 'initialization' }
NTContact >> initialize [

	super initialize.
	id := ''.
	givenName := ''.
	familyName := ''.
	displayName := ''.
	organisation := ''.
	jobTitle := ''.
	emails := OrderedCollection new.
	phones := OrderedCollection new.
	addresses := OrderedCollection new.
	websites := OrderedCollection new.
	notes := ''.
	otherFields := OrderedDictionary new
]

{ #category : 'accessing' }
NTContact >> jobTitle [

	^ jobTitle
]

{ #category : 'accessing' }
NTContact >> jobTitle: aString [

	jobTitle := aString
]

{ #category : 'accessing' }
NTContact >> lastModificationDate [

	^ lastModificationDate
]

{ #category : 'accessing' }
NTContact >> lastModificationDate: aDateAndTime [

	lastModificationDate := aDateAndTime
]

{ #category : 'testing' }
NTContact >> matches: aString [
	"Answer whether my name, my organisation or one of my emails includes aString, ignoring case"

	^ {
		  self name.
		  organisation } , (emails collect: [ :each | each value ] as: Array) anySatisfy: [ :each |
		  each includesSubstring: aString caseSensitive: false ]
]

{ #category : 'comparing' }
NTContact >> matchingKeys [
	"Answer the texts I may share with a contact that is the same person: my name, emails and phones, written in one way. Only the last 9 digits of a phone count: 06 11 11 11 11 is +33 6 11 11 11 11"

	| keys |
	keys := Set new.
	self name substrings ifNotEmpty: [ :words | keys add: 'name ' , (' ' join: words) asLowercase ].
	emails do: [ :each | each value trimBoth ifNotEmpty: [ :email | keys add: 'email ' , email asLowercase ] ].
	phones do: [ :each |
		(each value select: [ :char | char isDigit ]) ifNotEmpty: [ :digits | keys add: 'phone ' , (digits last: (digits size min: 9)) ] ].
	^ keys
]

{ #category : 'merging' }
NTContact >> mergeFrom: aContact [
	"Take what aContact has and I do not, so that aContact can be removed. I have only one name, organisation, job title and birthday: mine stay, and those of aContact that differ go to my notes. The links to aContact are then links to me"

	self mergeNotesOf: aContact.
	self completeFrom: aContact.
	addresses addAll: (aContact addresses reject: [ :each | addresses includes: each ]).
	websites addAll: (aContact websites reject: [ :each | websites includes: each ]).
	organisation ifEmpty: [ organisation := aContact organisation ].
	jobTitle ifEmpty: [ jobTitle := aContact jobTitle ].
	birthday ifNil: [ birthday := aContact birthday ].
	aContact otherFields keysAndValuesDo: [ :name :value | self mergeOtherField: name value: value ].
	{ aContact id } , aContact formerIds do: [ :each | (each isEmpty or: [ self hasId: each ]) ifFalse: [ self formerIds add: each ] ]
]

{ #category : 'merging' }
NTContact >> mergeNotesOf: aContact [
	"Add to my notes the values of aContact that I cannot keep in my fields, then its notes"

	| lost paragraphs |
	lost := self valuesLostFrom: aContact.
	paragraphs := OrderedCollection with: notes trimBoth.
	lost ifNotEmpty: [ paragraphs add: 'Merged contact: ' , (', ' join: lost) ].
	(notes withUnixLineEndings includesSubstring: aContact notes withUnixLineEndings trimBoth) ifFalse: [
		paragraphs add: aContact notes trimBoth ].
	notes := String lf , String lf join: (paragraphs reject: [ :each | each isEmpty ])
]

{ #category : 'merging' }
NTContact >> mergeOtherField: aName value: aValue [
	"Keep the values of both contacts, but for the ids given by another address book: a contact has only one"

	| asArray mine |
	mine := otherFields at: aName ifAbsent: [ ^ otherFields at: aName put: aValue ].
	(mine = aValue or: [ #( 'uid' 'x-abuid' ) includes: aName ]) ifTrue: [ ^ self ].
	asArray := [ :value |
		           value isArray
			           ifTrue: [ value ]
			           ifFalse: [ { value } ] ].
	mine := asArray value: mine.
	otherFields at: aName put: mine , ((asArray value: aValue) reject: [ :each | mine includes: each ])
]

{ #category : 'accessing' }
NTContact >> name [
	"Answer the name shown for me: my display name when it is set, otherwise my given name then my family name"

	displayName isEmpty ifFalse: [ ^ displayName ].
	^ (String streamContents: [ :stream | stream << givenName << ' ' << familyName ]) trimBoth
]

{ #category : 'accessing' }
NTContact >> notes [

	^ notes
]

{ #category : 'accessing' }
NTContact >> notes: aString [

	notes := aString
]

{ #category : 'accessing' }
NTContact >> organisation [

	^ organisation
]

{ #category : 'accessing' }
NTContact >> organisation: aString [

	organisation := aString
]

{ #category : 'accessing' }
NTContact >> otherFields [

	^ otherFields
]

{ #category : 'accessing' }
NTContact >> phones [

	^ phones
]

{ #category : 'copying' }
NTContact >> postCopy [

	super postCopy.
	emails := emails copy.
	phones := phones copy.
	addresses := addresses copy.
	websites := websites copy.
	otherFields := otherFields copy.
	formerIds := self formerIds copy
]

{ #category : 'printing' }
NTContact >> printOn: aStream [

	super printOn: aStream.
	aStream
		nextPutAll: ' (';
		nextPutAll: self name;
		nextPut: $)
]

{ #category : 'testing' }
NTContact >> sharesPhoneOrEmailWith: aContact [

	^ (aContact emails anySatisfy: [ :each | self hasEmail: each value ]) or: [
		  aContact phones anySatisfy: [ :each | self hasPhone: each value ] ]
]

{ #category : 'merging' }
NTContact >> valuesLostFrom: aContact [
	"Answer the name, organisation, job title and birthday of aContact that a merge does not put in my fields"

	| lost |
	lost := OrderedCollection new.
	(self hasNameOf: aContact) ifFalse: [ lost add: aContact name ].
	{
		(organisation -> aContact organisation).
		(jobTitle -> aContact jobTitle) } do: [ :pair |
		(pair key isEmpty or: [ pair value isEmpty or: [ pair key sameAs: pair value ] ]) ifFalse: [ lost add: pair value ] ].
	(birthday isNil or: [ aContact birthday isNil or: [ birthday = aContact birthday ] ]) ifFalse: [
		lost add: 'born ' , aContact birthday yyyymmdd ].
	^ lost
]

{ #category : 'accessing' }
NTContact >> websites [

	^ websites
]
