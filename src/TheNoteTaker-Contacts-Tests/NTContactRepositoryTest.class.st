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

{ #category : 'helpers' }
NTContactRepositoryTest >> savedContactNamed: aString email: anEmail phone: aPhone [

	| contact |
	contact := repository newContactNamed: aString.
	anEmail ifNotNil: [ contact addEmail: anEmail label: 'work' ].
	aPhone ifNotNil: [ contact addPhone: aPhone label: 'work' ].
	repository save: contact.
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

{ #category : 'tests - finding' }
NTContactRepositoryTest >> testContactsWithoutOrganisation [

	| anne marcus |
	marcus := repository newContactNamed: 'Marcus'.
	marcus organisation: 'Inria'.
	anne := repository newContactNamed: 'Anne'.
	self assert: repository contactsWithoutOrganisation equals: { anne }
]

{ #category : 'tests - finding' }
NTContactRepositoryTest >> testContactsWithoutPhoneAndEmail [

	| anne |
	self savedContactNamed: 'Marcus' email: 'marcus@inria.fr' phone: nil.
	self savedContactNamed: 'Paul' email: nil phone: '0611111111'.
	anne := self savedContactNamed: 'Anne' email: nil phone: nil.
	self assert: repository contactsWithoutPhoneAndEmail equals: { anne }
]

{ #category : 'tests - merging' }
NTContactRepositoryTest >> testIdOfAMergedContactIsTaken [

	| kept other |
	kept := repository newContactNamed: 'Marcus Denker'.
	other := repository newContactNamed: 'M. Denker'.
	repository
		merge: {
				kept.
				other }
		into: kept.
	self assert: (repository isId: 'm-denker' takenBy: other).
	self deny: (repository isId: 'm-denker' takenBy: kept).
	self assert: (repository uniqueIdFor: 'm-denker') equals: 'm-denker-2'
]

{ #category : 'tests - importing' }
NTContactRepositoryTest >> testImportAddsAndSavesTheNewContacts [

	| import |
	import := repository import: {
			          (self contactNamed: 'Marcus' email: 'marcus@inria.fr').
			          (self contactNamed: 'Anne' email: nil) }.
	self assert: import added size equals: 2.
	self assert: ((NTContactRepository on: repository folder) contactWithId: 'marcus') emails first value equals: 'marcus@inria.fr'.
	import added do: [ :each | self assert: each creationDate isNotNil ]
]

{ #category : 'tests - importing' }
NTContactRepositoryTest >> testImportCompletesAndSavesTheContactWithTheSameName [

	| existing import |
	existing := repository newContactNamed: 'Marcus'.
	import := repository import: { (self contactNamed: 'MARCUS' email: 'marcus@inria.fr') }.
	self assertEmpty: import added.
	self assert: import completed asArray equals: { existing }.
	self assert: repository contacts equals: { existing }.
	self assert: ((NTContactRepository on: repository folder) contactWithId: 'marcus') emails first value equals: 'marcus@inria.fr'
]

{ #category : 'tests - importing' }
NTContactRepositoryTest >> testImportCompletesTheHomonymSharingAnEmail [

	| second |
	repository newContactNamed: 'Marcus'.
	second := repository newContactNamed: 'Marcus'.
	second addEmail: 'marcus@inria.fr' label: 'work'.
	repository save: second.
	self assert: (repository import: { (self contactNamed: 'Marcus' email: 'marcus@inria.fr') }) unchanged asArray equals: { second }
]

{ #category : 'tests - importing' }
NTContactRepositoryTest >> testImportGivesAnUnusedIdToAnotherName [
	"Marcus-D and Marcus D give the same id"

	| import |
	repository newContactNamed: 'Marcus-D'.
	import := repository import: { (self contactNamed: 'Marcus D' email: nil) }.
	self assert: import added first id equals: 'marcus-d-2'
]

{ #category : 'tests - importing' }
NTContactRepositoryTest >> testImportJoinsTheCardsOfTheSameName [

	| import |
	import := repository import: {
			          (self contactNamed: 'Marcus' email: 'marcus@inria.fr').
			          (self contactNamed: 'Marcus' email: 'marcus@example.org') }.
	self assert: import added size equals: 1.
	self assertEmpty: import completed.
	self assert: (repository contactWithId: 'marcus') emails size equals: 2
]

{ #category : 'tests - importing' }
NTContactRepositoryTest >> testImportKeepsApartDifferentNamesSharingAnEmail [

	| import |
	repository import: { (self contactNamed: 'Marcus' email: 'home@example.org') }.
	import := repository import: { (self contactNamed: 'Anne' email: 'home@example.org') }.
	self assert: import added size equals: 1.
	self assert: (repository contacts collect: [ :each | each name ]) equals: #( 'Anne' 'Marcus' )
]

{ #category : 'tests - importing' }
NTContactRepositoryTest >> testImportLeavesAContactAloneWithoutAnythingNew [

	| import |
	repository import: { (self contactNamed: 'Marcus' email: 'marcus@inria.fr') }.
	import := repository import: { (self contactNamed: 'Marcus' email: 'marcus@inria.fr') }.
	self assertEmpty: import added.
	self assertEmpty: import completed.
	self assert: import unchanged asArray equals: repository contacts
]

{ #category : 'tests - merging' }
NTContactRepositoryTest >> testImportingAMergedContactAgainCompletesTheKeptOne [

	| kept import |
	kept := repository newContactNamed: 'Marcus Denker'.
	repository
		merge: {
				kept.
				(repository newContactNamed: 'Marco') }
		into: kept.
	import := repository import: { (self contactNamed: 'Marco' email: 'marcus@inria.fr') }.
	self assertEmpty: import added.
	self assert: import completed asArray equals: { kept }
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

{ #category : 'tests - merging' }
NTContactRepositoryTest >> testLinksToAMergedContactFindTheKeptOne [
	"also when the files are read again"

	| kept other |
	kept := repository newContactNamed: 'Marcus Denker'.
	other := repository newContactNamed: 'M. Denker'.
	repository
		merge: {
				kept.
				other }
		into: kept.
	self assert: (repository contactWithId: 'M-Denker') identicalTo: kept.
	self assert: ((NTContactRepository on: repository folder) contactWithId: 'm-denker') name equals: 'Marcus Denker'
]

{ #category : 'tests - merging' }
NTContactRepositoryTest >> testMergeKeepsOneContactAndTrashesTheOthers [

	| kept other |
	kept := self savedContactNamed: 'Marcus Denker' email: 'marcus@inria.fr' phone: nil.
	other := self savedContactNamed: 'M. Denker' email: nil phone: '0611111111'.
	repository
		merge: {
				other.
				kept }
		into: kept.
	self assert: repository contacts equals: { kept }.
	self assert: repository trashFolder files size equals: 1.
	self assert: ((NTContactRepository on: repository folder) contactWithId: 'marcus-denker') phones size equals: 1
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

{ #category : 'tests - finding' }
NTContactRepositoryTest >> testPossibleDuplicatesFollowTheLinksBetweenContacts [
	"B shares an email with A and a phone with C"

	self savedContactNamed: 'A' email: 'a@inria.fr' phone: nil.
	self savedContactNamed: 'B' email: 'a@inria.fr' phone: '0611111111'.
	self savedContactNamed: 'C' email: nil phone: '0611111111'.
	self savedContactNamed: 'D' email: nil phone: nil.
	self
		assert: (repository duplicateGroups collect: [ :group | group collect: [ :each | each name ] as: Array ] as: Array)
		equals: #( #( 'A' 'B' 'C' ) )
]

{ #category : 'tests - finding' }
NTContactRepositoryTest >> testPossibleDuplicatesShareANameAPhoneOrAnEmail [
	"The contacts of a group follow each other. A national and an international number are the same"

	| marcus denker anne dupont |
	marcus := self savedContactNamed: 'Marcus' email: 'marcus@inria.fr' phone: nil.
	self savedContactNamed: 'Paul' email: 'paul@inria.fr' phone: '+33 6 99 99 99 99'.
	denker := self savedContactNamed: 'Denker' email: 'Marcus@inria.fr' phone: nil.
	anne := self savedContactNamed: 'Anne' email: nil phone: '06 11 11 11 11'.
	dupont := self savedContactNamed: 'Zoe' email: nil phone: '+33 6 11 11 11 11'.
	self assert: repository possibleDuplicates asArray equals: {
			anne.
			dupont.
			denker.
			marcus }
]

{ #category : 'tests - removing' }
NTContactRepositoryTest >> testRemoveKeepsEachFileOfTheSameNameInTheTrash [

	2 timesRepeat: [ repository remove: (repository newContactNamed: 'Marcus Denker') ].
	self assert: repository trashFolder files size equals: 2
]

{ #category : 'tests - removing' }
NTContactRepositoryTest >> testRemoveMovesTheFileToTheTrash [

	| contact file |
	contact := repository newContactNamed: 'Marcus Denker'.
	file := contact fileReference.
	repository remove: contact.
	self deny: file exists.
	self assert: contact fileReference parent equals: repository trashFolder.
	self assert: contact fileReference exists.
	self assertEmpty: repository contacts.
	self assertEmpty: (NTContactRepository on: repository folder) contacts
]

{ #category : 'tests - removing' }
NTContactRepositoryTest >> testRestoreBringsTheContactBack [

	| contact file |
	contact := self savedContactNamed: 'Marcus Denker' email: 'marcus@inria.fr' phone: nil.
	file := contact fileReference.
	repository remove: contact.
	repository restore: contact.
	self assert: repository contacts equals: { contact }.
	self assert: contact fileReference equals: file.
	self assertEmpty: repository trashFolder files.
	self assert: ((NTContactRepository on: repository folder) contactWithId: 'marcus-denker') emails size equals: 1
]

{ #category : 'tests - removing' }
NTContactRepositoryTest >> testRestoreGivesAnotherIdWhenItWasTakenMeanwhile [

	| contact other |
	contact := repository newContactNamed: 'Marcus Denker'.
	repository remove: contact.
	other := repository newContactNamed: 'Marcus Denker'.
	repository restore: contact.
	self assert: contact id equals: 'marcus-denker-2'.
	self assert: other id equals: 'marcus-denker'.
	self assert: (NTContactRepository on: repository folder) contacts size equals: 2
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

{ #category : 'tests - merging' }
NTContactRepositoryTest >> testUnmergeBringsBackTheContactsAsTheyWere [

	| kept other before |
	kept := self savedContactNamed: 'Marcus Denker' email: 'marcus@inria.fr' phone: nil.
	other := self savedContactNamed: 'M. Denker' email: nil phone: '0611111111'.
	before := kept copy.
	repository
		merge: {
				kept.
				other }
		into: kept.
	repository unmerge: { other } from: kept restoring: before.
	self assert: repository contacts asSet equals: {
			kept.
			other } asSet.
	self assertEmpty: kept phones.
	self assertEmpty: kept formerIds.
	self assert: other id equals: 'm-denker'.
	self assertEmpty: ((NTContactRepository on: repository folder) contactWithId: 'marcus-denker') phones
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
