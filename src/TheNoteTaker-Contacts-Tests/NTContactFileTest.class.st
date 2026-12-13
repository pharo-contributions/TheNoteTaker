"
I test the contact file format, written by `NTContactWriter` and read by `NTContactReader`. The strings of the tests have CR line endings (method sources), while the files are written with LF: expected file contents and notes are compared with `withUnixLineEndings`.
"
Class {
	#name : 'NTContactFileTest',
	#superclass : 'TestCase',
	#category : 'TheNoteTaker-Contacts-Tests',
	#package : 'TheNoteTaker-Contacts-Tests'
}

{ #category : 'helpers' }
NTContactFileTest >> fullContact [

	^ NTContact new
		  id: 'marcus-denker';
		  givenName: 'Marcus';
		  familyName: 'Denker';
		  displayName: 'Prof. Marcus Denker';
		  organisation: 'Inria';
		  jobTitle: 'Researcher';
		  addEmail: 'marcus@inria.fr' label: 'work';
		  addEmail: 'marcus@home.org' label: 'home';
		  addPhone: '+33 6 00 00 00 00' label: 'mobile';
		  addAddress: (NTPostalAddress new
				   label: 'work';
				   street: '40 avenue Halley';
				   postalCode: '59650';
				   city: 'Villeneuve d''Ascq';
				   country: 'France';
				   yourself);
		  addWebsite: 'https://marcusdenker.de';
		  birthday: (Date year: 1975 month: 3 day: 1);
		  notes: 'Met at ESUG.

Works on Pharo.';
		  yourself
]

{ #category : 'helpers' }
NTContactFileTest >> readBack: aContact [

	^ NTContactReader read: (NTContactWriter write: aContact)
]

{ #category : 'tests - errors' }
NTContactFileTest >> testBirthdayNotWrittenAsIsoDateRaisesParseError [

	self should: [ NTContactReader read: '{
  "givenName" : "Marcus",
  "birthday" : "1st of March"
}
' ] raise: NTContactParseError
]

{ #category : 'tests - round trip' }
NTContactFileTest >> testDatesAreReadBack [

	| contact date read |
	date := DateAndTime year: 2026 month: 12 day: 13 hour: 18 minute: 0 second: 0.
	contact := self fullContact
		           creationDate: date;
		           lastModificationDate: date;
		           yourself.
	read := self readBack: contact.
	self assert: read creationDate equals: date.
	self assert: read lastModificationDate equals: date
]

{ #category : 'tests - format' }
NTContactFileTest >> testEmptyFieldsAreNotWritten [

	| written |
	written := NTContactWriter write: (NTContact new
			            id: 'marcus';
			            givenName: 'Marcus';
			            yourself).
	self deny: (written includesSubstring: 'emails').
	self deny: (written includesSubstring: 'familyName').
	self deny: (written includesSubstring: 'birthday')
]

{ #category : 'tests - errors' }
NTContactFileTest >> testFieldsBlockNotClosedRaisesParseError [

	self should: [ NTContactReader read: '{
  "givenName" : "Marcus"
' ] raise: NTContactParseError
]

{ #category : 'tests - format' }
NTContactFileTest >> testFileIsTheFieldsBlockThenTheNotes [

	| written |
	written := NTContactWriter write: self fullContact.
	self assert: (written beginsWith: '{').
	self assert: (written endsWith: '}

Met at ESUG.

Works on Pharo.
' withUnixLineEndings)
]

{ #category : 'tests - errors' }
NTContactFileTest >> testFileNotStartingWithAFieldsBlockRaisesParseError [

	self should: [ NTContactReader read: 'Marcus Denker' ] raise: NTContactParseError
]

{ #category : 'tests - format' }
NTContactFileTest >> testFileWithoutNotesHasEmptyNotes [

	| contact |
	contact := NTContactReader read: '{
  "id" : "marcus",
  "givenName" : "Marcus"
}
'.
	self assertEmpty: contact notes
]

{ #category : 'tests - errors' }
NTContactFileTest >> testInvalidFieldsRaiseParseError [

	self should: [ NTContactReader read: '{
  "givenName" : Marcus
}
' ] raise: NTContactParseError
]

{ #category : 'tests - round trip' }
NTContactFileTest >> testQuotesAndBackslashesAreReadBack [

	| contact |
	contact := NTContact new
		           id: 'ann';
		           givenName: 'Ann "the" O\Neil';
		           yourself.
	self assert: (self readBack: contact) givenName equals: 'Ann "the" O\Neil'
]

{ #category : 'tests - round trip' }
NTContactFileTest >> testUnknownFieldsAreKept [

	| contact written |
	contact := NTContactReader read: '{
  "id" : "marcus-denker",
  "givenName" : "Marcus",
  "nickname" : "Marcus D.",
  "social" : [ "@marcus" ]
}
'.
	self assert: (contact otherFields at: 'nickname') equals: 'Marcus D.'.
	written := NTContactWriter write: contact.
	self assert: (written includesSubstring: '"nickname" : "Marcus D."').
	self assert: ((NTContactReader read: written) otherFields at: 'social') asArray equals: #( '@marcus' )
]

{ #category : 'tests - round trip' }
NTContactFileTest >> testWrittenContactIsReadBackWithAllItsFields [
	"The notes are written with LF line endings, whatever the line endings they were given with"

	| contact read |
	contact := self fullContact.
	read := self readBack: contact.
	self assert: read id equals: 'marcus-denker'.
	self assert: read givenName equals: 'Marcus'.
	self assert: read familyName equals: 'Denker'.
	self assert: read displayName equals: 'Prof. Marcus Denker'.
	self assert: read organisation equals: 'Inria'.
	self assert: read jobTitle equals: 'Researcher'.
	self assert: read emails asArray equals: contact emails asArray.
	self assert: read phones asArray equals: contact phones asArray.
	self assert: read addresses asArray equals: contact addresses asArray.
	self assert: read websites asArray equals: #( 'https://marcusdenker.de' ).
	self assert: read birthday equals: (Date year: 1975 month: 3 day: 1).
	self assert: read notes equals: contact notes withUnixLineEndings
]
