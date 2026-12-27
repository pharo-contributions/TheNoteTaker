"
I test `NTVCardReader` on cards built in the test, with CRLF line ends (`card:`). The round trip with the writer is tested in `NTVCardWriterTest`.
"
Class {
	#name : 'NTVCardReaderTest',
	#superclass : 'TestCase',
	#category : 'TheNoteTaker-VCard-Tests',
	#package : 'TheNoteTaker-VCard-Tests'
}

{ #category : 'helpers' }
NTVCardReaderTest >> card: anArray [
	"Answer a vCard 3.0 of the lines of anArray, with CRLF line endings"

	^ self text: #( 'BEGIN:VCARD' 'VERSION:3.0' ) , anArray , #( 'END:VCARD' )
]

{ #category : 'helpers' }
NTVCardReaderTest >> readOne: anArray [

	| contacts |
	contacts := NTVCardReader read: (self card: anArray).
	self assert: contacts size equals: 1.
	^ contacts first
]

{ #category : 'tests - values' }
NTVCardReaderTest >> testAddress [

	self
		assert: (self readOne: #( 'FN:Marcus Denker' 'ADR;TYPE=WORK:;;40 avenue Halley;Villeneuve d''Ascq;;59650;France' )) addresses first
		equals: NTPostalAddress instanceWorkAddress
]

{ #category : 'tests - values' }
NTVCardReaderTest >> testBirthdayWithoutYearIsKeptAsOtherField [

	| contact |
	contact := self readOne: #( 'FN:Marcus Denker' 'BDAY:--0301' ).
	self assert: contact birthday isNil.
	self assert: (contact otherFields at: 'bday') equals: '--0301'
]

{ #category : 'tests - cards' }
NTVCardReaderTest >> testCardWithNothingToNameItGivesNoContact [

	self assertEmpty: (NTVCardReader read: (self card: #( 'N:;;;;' 'NOTE:Nobody' )))
]

{ #category : 'tests - cards' }
NTVCardReaderTest >> testCardWithoutNameIsNamedAfterItsOrganisationEmailOrPhone [

	self
		assert: (self readOne: #( 'TEL:+33 6 00 00 00 00' 'EMAIL:marcus@inria.fr' 'EMAIL:other@inria.fr' 'ORG:Inria;Evref' )) name
		equals: 'Inria'.
	self
		assert: (self readOne: #( 'TEL:+33 6 00 00 00 00' 'EMAIL:marcus@inria.fr' 'EMAIL:other@inria.fr' )) name
		equals: 'marcus@inria.fr'.
	self assert: (self readOne: #( 'N:;;;;' 'FN:' 'TEL:+33 6 00 00 00 00' )) name equals: '+33 6 00 00 00 00'
]

{ #category : 'tests - cards' }
NTVCardReaderTest >> testCardWithoutNameKeepsAllItsEmails [

	| contact |
	contact := self readOne: #( 'EMAIL:marcus@inria.fr' 'EMAIL:other@inria.fr' ).
	self assert: contact emails size equals: 2.
	self assert: contact id equals: 'marcus-inria-fr'
]

{ #category : 'tests - values' }
NTVCardReaderTest >> testEmailsAndPhonesWithTheirLabels [

	| contact |
	contact := self readOne: #( 'FN:Marcus Denker' 'EMAIL;TYPE=INTERNET,WORK:marcus@inria.fr' 'EMAIL;TYPE=HOME:marcus@home.org' 'TEL;TYPE=CELL:+33 6' 'TEL;TYPE=WORK;TYPE=VOICE:+33 3' 'TEL:+1 555' ).
	self assert: (contact emails collect: [ :each | each label ] as: Array) equals: #( 'work' 'home' ).
	self assert: (contact phones collect: [ :each | each label -> each value ] as: Array) equals: { 'mobile' -> '+33 6'. 'work' -> '+33 3'. 'other' -> '+1 555' }
]

{ #category : 'tests - syntax' }
NTVCardReaderTest >> testEscapedCharacters [

	self assert: (self readOne: #( 'FN:Marcus Denker' 'NOTE:a\, b\; c\\d' )) notes equals: 'a, b; c\d'
]

{ #category : 'tests - syntax' }
NTVCardReaderTest >> testFoldedLinesAreJoined [

	self assert: (self readOne: #( 'FN:Marcus Denker' 'NOTE:Met at' '  ESUG.' )) notes equals: 'Met at ESUG.'
]

{ #category : 'tests - names' }
NTVCardReaderTest >> testFormattedNameAloneGivesTheNames [

	| contact |
	contact := self readOne: #( 'FN:Marcus Denker' ).
	self assert: contact givenName equals: 'Marcus'.
	self assert: contact familyName equals: 'Denker'
]

{ #category : 'tests - names' }
NTVCardReaderTest >> testFormattedNameOtherThanTheNameIsTheDisplayName [

	self assert: (self readOne: #( 'N:Denker;Marcus;;;' 'FN:Prof. Marcus Denker' )) displayName equals: 'Prof. Marcus Denker'
]

{ #category : 'tests - syntax' }
NTVCardReaderTest >> testGroupsAndLowercaseNamesAreRead [

	| contact |
	contact := (NTVCardReader read: (self text: #( 'begin:vcard' 'version:3.0' 'fn:Marcus Denker' 'item1.EMAIL;type=WORK:marcus@inria.fr' 'end:vcard' ))) first.
	self assert: contact emails first equals: (NTLabeledValue label: 'work' value: 'marcus@inria.fr')
]

{ #category : 'tests - syntax' }
NTVCardReaderTest >> testLinesEndingWithLineFeedOnly [

	self assert: (NTVCardReader read: (String lf join: #( 'BEGIN:VCARD' 'FN:Marcus Denker' 'END:VCARD' ))) first name equals: 'Marcus Denker'
]

{ #category : 'tests - names' }
NTVCardReaderTest >> testNamesOrganisationAndTitle [

	| contact |
	contact := self readOne: #( 'N:Denker;Marcus;;;' 'FN:Marcus Denker' 'ORG:Inria;RMoD' 'TITLE:Researcher' ).
	self assert: contact givenName equals: 'Marcus'.
	self assert: contact familyName equals: 'Denker'.
	self assertEmpty: contact displayName.
	self assert: contact organisation equals: 'Inria'.
	self assert: contact jobTitle equals: 'Researcher'.
	self assert: contact id equals: 'marcus-denker'
]

{ #category : 'tests - cards' }
NTVCardReaderTest >> testSeveralCards [

	| contacts |
	contacts := NTVCardReader read: (self card: #( 'FN:Marcus Denker' )) , (self card: #( 'FN:Anne Dupont' )).
	self assert: (contacts collect: [ :each | each name ] as: Array) equals: #( 'Marcus Denker' 'Anne Dupont' )
]

{ #category : 'tests - cards' }
NTVCardReaderTest >> testTextWithoutCardGivesNoContact [

	self assertEmpty: (NTVCardReader read: 'Marcus Denker, marcus@inria.fr')
]

{ #category : 'tests - values' }
NTVCardReaderTest >> testUnknownPropertiesAreKeptAsOtherFields [

	| contact |
	contact := self readOne: #( 'FN:Marcus Denker' 'PRODID:-//Apple Inc.//EN' 'NICKNAME:Marcus D.' 'X-SOCIAL:@marcus' 'X-SOCIAL:@marcusd' ).
	self assert: (contact otherFields at: 'nickname') equals: 'Marcus D.'.
	self assert: (contact otherFields at: 'x-social') equals: #( '@marcus' '@marcusd' ).
	self deny: (contact otherFields includesKey: 'prodid')
]

{ #category : 'tests - values' }
NTVCardReaderTest >> testVersion4TypesAndTelephoneUris [

	| contact |
	contact := NTVCardReader read: (self text: #( 'BEGIN:VCARD' 'VERSION:4.0' 'FN:Marcus Denker' 'EMAIL;TYPE="work,internet":marcus@inria.fr' 'TEL;VALUE=uri;TYPE="cell,voice":tel:+33-6' 'END:VCARD' )).
	contact := contact first.
	self assert: contact emails first label equals: 'work'.
	self assert: contact phones first equals: (NTLabeledValue label: 'mobile' value: '+33-6')
]

{ #category : 'tests - values' }
NTVCardReaderTest >> testWebsitesBirthdayAndNote [

	| contact |
	contact := self readOne: #( 'FN:Marcus Denker' 'URL:https://marcusdenker.de' 'BDAY:19750301' 'NOTE:Met at ESUG.\nWorks on Pharo.' ).
	self assert: contact websites asArray equals: #( 'https://marcusdenker.de' ).
	self assert: contact birthday equals: (Date year: 1975 month: 3 day: 1).
	self assert: contact notes equals: (String lf join: #( 'Met at ESUG.' 'Works on Pharo.' ))
]

{ #category : 'helpers' }
NTVCardReaderTest >> text: anArray [

	^ String crlf join: anArray , #( '' )
]
