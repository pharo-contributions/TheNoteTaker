"
I test `NTVCardWriter`, and that what it writes is read back the same by `NTVCardReader`.
"
Class {
	#name : 'NTVCardWriterTest',
	#superclass : 'TestCase',
	#category : 'TheNoteTaker-VCard-Tests',
	#package : 'TheNoteTaker-VCard-Tests'
}

{ #category : 'helpers' }
NTVCardWriterTest >> fullContact [

	^ NTContact instanceMarcus
		  displayName: 'Prof. Marcus Denker';
		  jobTitle: 'Researcher';
		  birthday: (Date year: 1975 month: 3 day: 1);
		  notes: (String lf join: #( 'Met at ESUG.' 'Works on Pharo.' ));
		  yourself
]

{ #category : 'helpers' }
NTVCardWriterTest >> linesOf: aContact [

	^ (NTVCardWriter write: { aContact }) lines
]

{ #category : 'tests - format' }
NTVCardWriterTest >> testCardIsVersion3WithCrLf [

	| text |
	text := NTVCardWriter write: { NTContact instanceMarcus }.
	self assert: (text beginsWith: (String crlf join: #( 'BEGIN:VCARD' 'VERSION:3.0' '' ))).
	self assert: (text endsWith: 'END:VCARD' , String crlf)
]

{ #category : 'tests - format' }
NTVCardWriterTest >> testEmailPhoneAndAddressLines [

	| lines |
	lines := self linesOf: NTContact instanceMarcus.
	self assert: (lines includes: 'EMAIL;TYPE=WORK:marcus@inria.fr').
	self assert: (lines includes: 'TEL;TYPE=CELL:+33 6 00 00 00 00').
	self assert: (lines includes: 'ADR;TYPE=WORK:;;40 avenue Halley;Villeneuve d''Ascq;;59650;France')
]

{ #category : 'tests - format' }
NTVCardWriterTest >> testLongLinesAreFolded [

	| contact text |
	contact := NTContact new
		           givenName: 'Ann';
		           notes: (String new: 200 withAll: $a);
		           yourself.
	text := NTVCardWriter write: { contact }.
	(text substrings: String crlf) do: [ :each | self assert: each size <= 75 ].
	self assert: (NTVCardReader read: text) first notes equals: contact notes
]

{ #category : 'tests - format' }
NTVCardWriterTest >> testNameLines [

	| lines |
	lines := self linesOf: NTContact instanceMarcus.
	self assert: (lines includes: 'N:Denker;Marcus;;;').
	self assert: (lines includes: 'FN:Marcus Denker')
]

{ #category : 'tests - round trip' }
NTVCardWriterTest >> testOtherFieldsOfAVCardAreWrittenBack [

	| contact |
	contact := NTContact new
		           givenName: 'Ann';
		           yourself.
	contact otherFields at: 'nickname' put: 'Annie'.
	contact otherFields at: 'x-social' put: #( '@ann' '@annie' ).
	self assert: ((NTVCardReader read: (NTVCardWriter write: { contact })) first otherFields at: 'x-social') equals: #( '@ann' '@annie' ).
	self assert: ((self linesOf: contact) includes: 'NICKNAME:Annie')
]

{ #category : 'tests - format' }
NTVCardWriterTest >> testSeveralContactsInOneText [

	| text |
	text := NTVCardWriter write: {
			        NTContact instanceMarcus.
			        (NTContact new
				         givenName: 'Anne';
				         yourself) }.
	self assert: (text lines count: [ :each | each = 'BEGIN:VCARD' ]) equals: 2
]

{ #category : 'tests - format' }
NTVCardWriterTest >> testSpecialCharactersAreEscaped [

	| contact |
	contact := NTContact new
		           givenName: 'Ann';
		           notes: (String lf join: #( 'a, b; c\d' 'next' ));
		           yourself.
	self assert: ((self linesOf: contact) includes: 'NOTE:a\, b\; c\\d\nnext')
]

{ #category : 'tests - round trip' }
NTVCardWriterTest >> testWrittenContactIsReadBack [

	| contact read |
	contact := self fullContact.
	read := (NTVCardReader read: (NTVCardWriter write: { contact })) first.
	self assert: read name equals: 'Prof. Marcus Denker'.
	self assert: read givenName equals: 'Marcus'.
	self assert: read familyName equals: 'Denker'.
	self assert: read organisation equals: 'Inria'.
	self assert: read jobTitle equals: 'Researcher'.
	self assert: read emails asArray equals: contact emails asArray.
	self assert: read phones asArray equals: contact phones asArray.
	self assert: read addresses asArray equals: contact addresses asArray.
	self assert: read websites asArray equals: contact websites asArray.
	self assert: read birthday equals: contact birthday.
	self assert: read notes equals: contact notes
]
