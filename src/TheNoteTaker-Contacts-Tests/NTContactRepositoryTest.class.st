"
I test `NTContactRepository` on a folder of a memory file system, created in `setUp`.
"
Class {
	#name : 'NTContactRepositoryTest',
	#superclass : 'TestCase',
	#instVars : [
		'repository'
	],
	#category : 'TheNoteTaker-Contacts-Tests',
	#package : 'TheNoteTaker-Contacts-Tests'
}

{ #category : 'helpers' }
NTContactRepositoryTest >> contactNamed: aString email: anEmail [

	| contact |
	contact := NTContact new.
	contact givenName: aString.
	contact id: (NTContact idFromName: aString).
	anEmail ifNotNil: [ contact addEmail: anEmail label: 'work' ].
	^ contact
]

{ #category : 'running' }
NTContactRepositoryTest >> setUp [

	super setUp.
	repository := NTContactRepository on: FileSystem memory root / 'contacts'
]

{ #category : 'tests - ids' }
NTContactRepositoryTest >> testChangedIdIsSavedButTheFileStays [

	| contact file |
	contact := repository newContactNamed: 'Marcus Denker'.
	file := contact fileReference.
	contact id: 'marcus'.
	repository save: contact.
	self assert: contact fileReference equals: file.
	self assert: ((NTContactRepository on: repository folder) contactWithId: 'marcus') isNotNil
]

{ #category : 'tests - ids' }
NTContactRepositoryTest >> testContactWithIdIgnoresCase [

	| contact |
	contact := repository newContactNamed: 'Marcus Denker'.
	self assert: (repository contactWithId: 'Marcus-Denker') identicalTo: contact.
	self assert: (repository contactWithId: 'nobody') isNil
]

{ #category : 'tests - reading' }
NTContactRepositoryTest >> testContactsAreSortedByName [

	repository newContactNamed: 'Marcus Denker'.
	repository newContactNamed: 'anne Dupont'.
	repository newContactNamed: 'Bob'.
	self assert: (repository contacts collect: [ :each | each name ] as: Array) equals: #( 'anne Dupont' 'Bob' 'Marcus Denker' )
]

{ #category : 'tests - importing' }
NTContactRepositoryTest >> testImportAddsAndSavesTheNewContacts [

	| imported |
	imported := repository import: {
			            (self contactNamed: 'Marcus' email: 'marcus@inria.fr').
			            (self contactNamed: 'Anne' email: nil) }.
	self assert: imported size equals: 2.
	self assert: ((NTContactRepository on: repository folder) contactWithId: 'marcus') emails first value equals: 'marcus@inria.fr'.
	imported do: [ :each | self assert: each creationDate isNotNil ]
]

{ #category : 'tests - importing' }
NTContactRepositoryTest >> testImportSkipsAContactSharingAnEmail [

	| existing imported |
	existing := repository newContactNamed: 'Marcus Denker'.
	existing addEmail: 'Marcus@Inria.fr' label: 'work'.
	repository save: existing.
	imported := repository import: { self contactNamed: 'Marcus' email: 'marcus@inria.fr' }.
	self assertEmpty: imported.
	self assert: repository contacts size equals: 1
]

{ #category : 'tests - importing' }
NTContactRepositoryTest >> testImportSkipsAContactWithTheSameId [

	| existing imported |
	existing := repository newContactNamed: 'Marcus'.
	imported := repository import: { self contactNamed: 'MARCUS' email: 'marcus@inria.fr' }.
	self assertEmpty: imported.
	self assert: repository contacts asArray equals: { existing }.
	self assertEmpty: existing emails
]

{ #category : 'tests - importing' }
NTContactRepositoryTest >> testImportSkipsTheSecondOfTwoSameContacts [

	| imported |
	imported := repository import: {
			            (self contactNamed: 'Marcus' email: nil).
			            (self contactNamed: 'Marcus' email: nil) }.
	self assert: imported size equals: 1
]

{ #category : 'tests - ids' }
NTContactRepositoryTest >> testIsIdTakenByAnotherContact [

	| marcus anne |
	marcus := repository newContactNamed: 'Marcus Denker'.
	anne := repository newContactNamed: 'Anne Dupont'.
	self assert: (repository isId: 'marcus-denker' takenBy: anne).
	self deny: (repository isId: 'marcus-denker' takenBy: marcus).
	self deny: (repository isId: 'nobody' takenBy: anne)
]

{ #category : 'tests - reading' }
NTContactRepositoryTest >> testMissingFolderHasNoContacts [

	self assertEmpty: repository contacts
]

{ #category : 'tests - creating' }
NTContactRepositoryTest >> testNewContactGetsAnIdFromItsName [

	self assert: (repository newContactNamed: 'Marcus Denker') id equals: 'marcus-denker'
]

{ #category : 'tests - creating' }
NTContactRepositoryTest >> testNewContactHasItsDates [

	| contact |
	contact := repository newContactNamed: 'Marcus Denker'.
	self assert: contact creationDate isNotNil.
	self assert: contact lastModificationDate isNotNil
]

{ #category : 'tests - creating' }
NTContactRepositoryTest >> testNewContactIdIsUnique [

	| second |
	repository newContactNamed: 'Marcus Denker'.
	second := repository newContactNamed: 'Marcus Denker'.
	self assert: second id equals: 'marcus-denker-2'.
	self assert: second fileReference basename equals: 'marcus-denker-2.contact.md'
]

{ #category : 'tests - creating' }
NTContactRepositoryTest >> testNewContactIsSavedInAFileNamedAfterItsId [

	| contact |
	contact := repository newContactNamed: 'Marcus Denker'.
	self assert: contact fileReference equals: repository folder / 'marcus-denker.contact.md'.
	self assert: contact fileReference exists.
	self assert: (repository contacts includes: contact)
]

{ #category : 'tests - creating' }
NTContactRepositoryTest >> testNewContactSplitsGivenAndFamilyName [

	| contact |
	contact := repository newContactNamed: 'Marcus Denker'.
	self assert: contact givenName equals: 'Marcus'.
	self assert: contact familyName equals: 'Denker'
]

{ #category : 'tests - creating' }
NTContactRepositoryTest >> testNewContactWithAnIdWrittenAnyHow [

	| contact |
	contact := repository newContactWithId: 'Marcus'.
	self assert: contact id equals: 'Marcus'.
	self assert: contact name equals: 'Marcus'
]

{ #category : 'tests - creating' }
NTContactRepositoryTest >> testNewContactWithIdKeepsTheIdAndTakesItsNameFromIt [

	| contact |
	contact := repository newContactWithId: 'marcus-denker'.
	self assert: contact id equals: 'marcus-denker'.
	self assert: contact givenName equals: 'Marcus'.
	self assert: contact familyName equals: 'Denker'.
	self assert: (repository contactWithId: 'marcus-denker') identicalTo: contact.
	self assert: contact fileReference exists
]

{ #category : 'tests - creating' }
NTContactRepositoryTest >> testNewContactWithOneWordHasOnlyAGivenName [

	| contact |
	contact := repository newContactNamed: 'Marcus'.
	self assert: contact givenName equals: 'Marcus'.
	self assertEmpty: contact familyName
]

{ #category : 'tests - creating' }
NTContactRepositoryTest >> testNewContactWithSeveralGivenNames [

	| contact |
	contact := repository newContactNamed: ' Anne Marie  Dupont '.
	self assert: contact givenName equals: 'Anne Marie'.
	self assert: contact familyName equals: 'Dupont'
]

{ #category : 'tests - reading' }
NTContactRepositoryTest >> testOtherFilesOfTheFolderAreIgnored [

	repository folder ensureCreateDirectory.
	(repository folder / 'notes.md') writeStreamDo: [ :stream | stream nextPutAll: 'Not a contact' ].
	self assertEmpty: repository contacts.
	self assertEmpty: repository unreadableFiles
]

{ #category : 'tests - removing' }
NTContactRepositoryTest >> testRemoveDeletesTheFile [

	| contact |
	contact := repository newContactNamed: 'Marcus Denker'.
	repository remove: contact.
	self deny: contact fileReference exists.
	self assertEmpty: repository contacts
]

{ #category : 'tests - errors' }
NTContactRepositoryTest >> testSaveOfAContactOfAnotherFolderRaisesError [

	| contact |
	contact := (NTContactRepository on: FileSystem memory root / 'other') newContactNamed: 'Marcus Denker'.
	self should: [ repository save: contact ] raise: NTContactFolderError
]

{ #category : 'tests - saving' }
NTContactRepositoryTest >> testSaveUpdatesTheModificationDate [

	| contact date |
	contact := repository newContactNamed: 'Marcus Denker'.
	date := DateAndTime year: 2026 month: 12 day: 13 hour: 18 minute: 0 second: 0.
	repository save: contact at: date.
	self assert: contact lastModificationDate equals: date
]

{ #category : 'tests - reading' }
NTContactRepositoryTest >> testSavedContactIsReadBack [

	| contact read |
	contact := repository newContactNamed: 'Marcus Denker'.
	contact organisation: 'Inria'.
	contact addEmail: 'marcus@inria.fr' label: 'work'.
	contact notes: 'Met at ESUG.'.
	repository save: contact.
	read := (NTContactRepository on: repository folder) contactWithId: 'marcus-denker'.
	self assert: read name equals: 'Marcus Denker'.
	self assert: read organisation equals: 'Inria'.
	self assert: read emails asArray equals: contact emails asArray.
	self assert: read notes equals: 'Met at ESUG.'.
	self assert: read fileReference equals: contact fileReference
]

{ #category : 'tests - reading' }
NTContactRepositoryTest >> testUnreadableFileIsSkippedAndListed [

	| file |
	repository newContactNamed: 'Marcus Denker'.
	file := repository folder / 'broken.contact.md'.
	file writeStreamDo: [ :stream | stream nextPutAll: '{ "givenName" : ' ].
	repository reload.
	self assert: (repository contacts collect: [ :each | each id ] as: Array) equals: #( 'marcus-denker' ).
	self assert: (repository unreadableFiles collect: [ :each | each key ] as: Array) equals: { file }
]
