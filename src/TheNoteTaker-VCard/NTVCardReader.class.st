"
I read the vCard files of other address books (Apple Contacts, Google Contacts, Thunderbird…) into `NTContact`s, so that a user can import them into the note taker.
I understand vCard 3.0 and 4.0 (and the bare types of 2.1): folded lines, escaped characters, property groups (`item1.EMAIL`), names in any case, quoted 4.0 types and `tel:` uris.

## Examples

```
NTVCardReader exampleTwoCards
```

## Design Rationale

- I map the properties the note taker knows (N, FN, ORG, TITLE, EMAIL, TEL, ADR, URL, BDAY, NOTE) to the fields of a contact, and keep the others in its `otherFields`, by lowercase name, so that `NTVCardWriter` writes them back: an export after an import loses nothing. VERSION and PRODID are dropped: they describe the file, not the contact.
- A label is work, home or other, as in the contacts pane; a cell phone is mobile.
- FN is the display name only when it differs from the name built from N; without N, FN gives the names (the last word is the family name). The id comes from that name, as for a contact created in the pane.
- A card without any name is named after its organisation, its first email or its first phone, so that nothing is dropped. With none of them it gives no contact: the pane could not show it.

## Usage

`NTContactsPresenter>>importFile:` sends `NTVCardReader read: aString` and gives the contacts to `NTContactRepository>>import:`, which adds the new ones and completes the others. An instance reads one text and is not reused; `read:` on my class side creates it.

## Implementation Notes

- A birthday without year (`--0301`, 4.0) is kept in otherFields under bday: `NTContact` keeps a full date.
- A property met several times that I don't know keeps all its values, as an Array.
"
Class {
	#name : 'NTVCardReader',
	#superclass : 'Object',
	#instVars : [
		'contacts',
		'contact',
		'formattedName',
		'hasName'
	],
	#category : 'TheNoteTaker-VCard',
	#package : 'TheNoteTaker-VCard'
}

{ #category : 'examples' }
NTVCardReader class >> exampleTwoCards [
	"The contacts of a vCard 3.0 text and of a vCard 4.0 one"

	<example>
	^ (self read: (String crlf join: #( 'BEGIN:VCARD' 'VERSION:3.0' 'N:Denker;Marcus;;;' 'FN:Marcus Denker' 'ORG:Inria' 'EMAIL;TYPE=INTERNET,WORK:marcus@inria.fr' 'TEL;TYPE=CELL:+33 6 00 00 00 00' 'END:VCARD' 'BEGIN:VCARD' 'VERSION:4.0' 'FN:Anne Dupont' 'TEL;VALUE=uri;TYPE="home,voice":tel:+33-3-00-00-00-00' 'NICKNAME:Annie' 'END:VCARD' '' ))) inspect
]

{ #category : 'private' }
NTVCardReader class >> propertyReaders [
	"Answer the reading method of each property the note taker knows, by lowercase name"

	^ Dictionary newFrom: {
			  ('n' -> #readName:types:).
			  ('fn' -> #readFormattedName:types:).
			  ('org' -> #readOrganisation:types:).
			  ('title' -> #readTitle:types:).
			  ('email' -> #readEmail:types:).
			  ('tel' -> #readPhone:types:).
			  ('adr' -> #readAddress:types:).
			  ('url' -> #readWebsite:types:).
			  ('bday' -> #readBirthday:types:).
			  ('note' -> #readNote:types:) }
]

{ #category : 'reading' }
NTVCardReader class >> read: aString [

	^ self new read: aString
]

{ #category : 'private - reading' }
NTVCardReader >> beginCard [

	contact := NTContact new.
	formattedName := nil.
	hasName := false
]

{ #category : 'private - syntax' }
NTVCardReader >> componentsOf: aString [
	"Answer the parts of a structured value (N, ADR, ORG), separated by the semicolons that are not escaped, unescaped"

	| parts current escaped |
	parts := OrderedCollection new.
	current := WriteStream on: String new.
	escaped := false.
	aString do: [ :each |
			escaped
				ifTrue: [
					current nextPut: $\; nextPut: each.
					escaped := false ]
				ifFalse: [
					each = $\
						ifTrue: [ escaped := true ]
						ifFalse: [
							each = $;
								ifTrue: [
									parts add: (self unescape: current contents).
									current := WriteStream on: String new ]
								ifFalse: [ current nextPut: each ] ] ] ].
	parts add: (self unescape: current contents).
	^ parts
]

{ #category : 'private - reading' }
NTVCardReader >> endCard [
	"Give the contact its names and its id, and keep it when it has a name"

	| computed |
	contact ifNil: [ ^ self ].
	(hasName not and: [ formattedName isNotNil ]) ifTrue: [ self takeNamesFrom: formattedName ].
	computed := contact name.
	(formattedName isNotNil and: [ formattedName isNotEmpty and: [ formattedName ~= computed ] ]) ifTrue: [
		contact displayName: formattedName ].
	contact name isEmpty ifTrue: [
			computed := self nameForNamelessCard.
			contact givenName: computed ].
	contact name isEmpty ifFalse: [
			contact id: (NTContact idFromName: (computed ifEmpty: [ contact name ])).
			contacts add: contact ].
	contact := nil
]

{ #category : 'private - reading' }
NTVCardReader >> labelIn: aCollection among: labels [
	"Answer the first type of aCollection that is one of labels, or other"

	^ aCollection detect: [ :each | labels includes: each ] ifNone: [ 'other' ]
]

{ #category : 'private - reading' }
NTVCardReader >> nameForNamelessCard [
	"A card without name, such as the one of a company or of a list of emails, is named after its organisation, its first email or its first phone; answer an empty string without any"

	contact organisation ifNotEmpty: [ :organisation | ^ organisation ].
	contact emails ifNotEmpty: [ :emails | ^ emails first value ].
	^ contact phones ifEmpty: [ '' ] ifNotEmpty: [ :phones | phones first value ]
]

{ #category : 'private - reading' }
NTVCardReader >> otherField: aName value: aString [
	"Keep a property the note taker does not know; a property met several times keeps all its values"

	| fields |
	fields := contact otherFields.
	fields
		at: aName
		put: (fields
				 at: aName
				 ifPresent: [ :old | (old isString ifTrue: [ { old } ] ifFalse: [ old ]) copyWith: aString ]
				 ifAbsent: [ aString ])
]

{ #category : 'private - reading' }
NTVCardReader >> property: aName types: aCollection value: aString [
	"Read the property aName of the card: the ones the note taker knows go to their field, the others are kept"

	(#( 'version' 'prodid' ) includes: aName) ifTrue: [ ^ self ].
	(self class propertyReaders at: aName ifAbsent: [ nil ])
		ifNil: [ self otherField: aName value: (self unescape: aString) ]
		ifNotNil: [ :selector | self perform: selector with: aString with: aCollection ]
]

{ #category : 'reading' }
NTVCardReader >> read: aString [
	"Answer the contacts of the vCards (3.0 or 4.0) of aString, in their order. A card with neither name, organisation, email nor phone gives no contact; text outside the cards is ignored"

	contacts := OrderedCollection new.
	(self unfoldedLinesOf: aString) do: [ :each | self readLine: each ].
	^ contacts asArray
]

{ #category : 'private - reading' }
NTVCardReader >> readAddress: aString types: aCollection [
	"ADR is post office box;extended address;street;city;region;postal code;country"

	| parts |
	parts := (self componentsOf: aString) collect: [ :each | each trimBoth ].
	parts := parts , (Array new: (7 - parts size max: 0) withAll: '').
	contact addAddress: (NTPostalAddress new
			 label: (self labelIn: aCollection among: #( 'work' 'home' ));
			 street: (parts at: 3);
			 city: (parts at: 4);
			 postalCode: (parts at: 6);
			 country: (parts at: 7);
			 yourself)
]

{ #category : 'private - reading' }
NTVCardReader >> readBirthday: aString [
	"A birthday is written 1975-03-01 or 19750301, maybe followed by a time; one without year (--0301) is kept as it is"

	| digits |
	digits := (aString trimBoth copyUpTo: $T) copyWithout: $-.
	(digits size = 8 and: [ digits allSatisfy: [ :each | each isDigit ] ]) ifFalse: [ ^ self otherField: 'bday' value: aString trimBoth ].
	contact birthday: (Date
			 year: (digits first: 4) asNumber
			 month: (digits copyFrom: 5 to: 6) asNumber
			 day: (digits last: 2) asNumber)
]

{ #category : 'private - reading' }
NTVCardReader >> readBirthday: aString types: aCollection [

	self readBirthday: aString
]

{ #category : 'private - reading' }
NTVCardReader >> readEmail: aString types: aCollection [

	contact addEmail: (self unescape: aString) trimBoth label: (self labelIn: aCollection among: #( 'work' 'home' ))
]

{ #category : 'private - reading' }
NTVCardReader >> readFormattedName: aString types: aCollection [

	formattedName := (self unescape: aString) trimBoth
]

{ #category : 'private - reading' }
NTVCardReader >> readLine: aLine [

	| colon head parts name |
	colon := self valueColonIn: aLine.
	colon = 0 ifTrue: [ ^ self ].
	head := aLine first: colon - 1.
	parts := head substrings: ';'.
	parts ifEmpty: [ ^ self ].
	name := parts first asLowercase.
	(name includes: $.) ifTrue: [ name := name copyAfterLast: $. ].
	name = 'begin' ifTrue: [ ^ self beginCard ].
	name = 'end' ifTrue: [ ^ self endCard ].
	contact ifNil: [ ^ self ].
	self property: name types: (self typesIn: parts allButFirst) value: (aLine allButFirst: colon)
]

{ #category : 'private - reading' }
NTVCardReader >> readName: aString [
	"N is family;given;additional;prefixes;suffixes. The additional names go with the given name"

	| parts |
	parts := (self componentsOf: aString) collect: [ :each | each trimBoth ].
	contact familyName: parts first.
	parts size > 1 ifTrue: [ contact givenName: (' ' join: ((parts copyFrom: 2 to: (parts size min: 3)) reject: [ :each | each isEmpty ])) ].
	hasName := contact name isNotEmpty
]

{ #category : 'private - reading' }
NTVCardReader >> readName: aString types: aCollection [

	self readName: aString
]

{ #category : 'private - reading' }
NTVCardReader >> readNote: aString [
	"Several notes are joined, one per line"

	| note |
	note := self unescape: aString.
	contact notes: (contact notes
			 ifEmpty: [ note ]
			 ifNotEmpty: [ :notes | String lf join: { notes. note } ])
]

{ #category : 'private - reading' }
NTVCardReader >> readNote: aString types: aCollection [

	self readNote: aString
]

{ #category : 'private - reading' }
NTVCardReader >> readOrganisation: aString types: aCollection [

	contact organisation: (self componentsOf: aString) first trimBoth
]

{ #category : 'private - reading' }
NTVCardReader >> readPhone: aString types: aCollection [
	"A cell phone is a mobile one; a 4.0 telephone may be an uri, tel:+33..."

	| number label |
	number := (self unescape: aString) trimBoth.
	(number asLowercase beginsWith: 'tel:') ifTrue: [ number := number allButFirst: 4 ].
	label := (aCollection includes: 'cell')
		         ifTrue: [ 'mobile' ]
		         ifFalse: [ self labelIn: aCollection among: #( 'work' 'home' ) ].
	contact addPhone: number label: label
]

{ #category : 'private - reading' }
NTVCardReader >> readTitle: aString types: aCollection [

	contact jobTitle: (self unescape: aString) trimBoth
]

{ #category : 'private - reading' }
NTVCardReader >> readWebsite: aString types: aCollection [

	contact addWebsite: (self unescape: aString) trimBoth
]

{ #category : 'private - reading' }
NTVCardReader >> takeNamesFrom: aString [
	"The last word is the family name, the words before the given name, as for a contact created from its name"

	| words |
	words := aString substrings.
	words ifEmpty: [ ^ self ].
	words size = 1 ifTrue: [ ^ contact givenName: words first ].
	contact
		givenName: (' ' join: words allButLast);
		familyName: words last
]

{ #category : 'private - syntax' }
NTVCardReader >> typesIn: aCollection [
	"Answer the types of the parameters aCollection, in lowercase: TYPE=work,voice, the same in quotes (4.0), or a bare WORK (2.1)"

	| types |
	types := OrderedCollection new.
	aCollection do: [ :each |
			(each includes: $=)
				ifTrue: [
					(each copyUpTo: $=) asLowercase = 'type' ifTrue: [
						types addAll: (((each copyAfter: $=) copyWithout: $") substrings: ',') ] ]
				ifFalse: [ types add: each ] ].
	^ types collect: [ :each | each trimBoth asLowercase ]
]

{ #category : 'private - syntax' }
NTVCardReader >> unescape: aString [
	"Answer aString with its escaped characters: \n (a line end), \, \; and \\"

	^ String streamContents: [ :out |
		  | in |
		  in := aString readStream.
		  [ in atEnd ] whileFalse: [
				  | each |
				  each := in next.
				  (each = $\ and: [ in atEnd not ])
					  ifTrue: [
						  | escaped |
						  escaped := in next.
						  out nextPut: (('nN' includes: escaped)
								   ifTrue: [ Character lf ]
								   ifFalse: [ escaped ]) ]
					  ifFalse: [ out nextPut: each ] ] ]
]

{ #category : 'private - syntax' }
NTVCardReader >> unfoldedLinesOf: aString [
	"Answer the logical lines of aString: a line starting with a space or a tab continues the previous one, without that character"

	| lines |
	lines := OrderedCollection new.
	aString lines do: [ :each |
			(lines isNotEmpty and: [ each isNotEmpty and: [ ' 	' includes: each first ] ])
				ifTrue: [ lines last nextPutAll: each allButFirst ]
				ifFalse: [ lines add: (WriteStream with: each copy) ] ].
	^ lines collect: [ :each | each contents ]
]

{ #category : 'private - syntax' }
NTVCardReader >> valueColonIn: aLine [
	"Answer the index of the colon between the name and the value of aLine, the first one outside quotes, or 0"

	| inQuotes |
	inQuotes := false.
	aLine doWithIndex: [ :each :index |
			each = $" ifTrue: [ inQuotes := inQuotes not ].
			(each = $: and: [ inQuotes not ]) ifTrue: [ ^ index ] ].
	^ 0
]
