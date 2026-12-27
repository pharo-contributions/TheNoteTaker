"
I test `NTContactsPresenter` on an address book in a memory file system, without opening it.
"
Class {
	#name : 'NTContactsPresenterTest',
	#superclass : 'TestCase',
	#instVars : [
		'repository',
		'application',
		'lastVisitedDirectory'
	],
	#category : 'TheNoteTaker-Contacts-UI-Tests',
	#package : 'TheNoteTaker-Contacts-UI-Tests'
}

{ #category : 'helpers' }
NTContactsPresenterTest >> fileOf: aCollection [
	"Answer a vCard file of the contacts of aCollection"

	| file |
	file := FileSystem memory root / 'contacts.vcf'.
	file writeStreamDo: [ :stream | stream nextPutAll: (NTVCardWriter write: aCollection) ].
	^ file
]

{ #category : 'helpers' }
NTContactsPresenterTest >> manageIn: aPresenter do: aBlock [
	"Evaluate aBlock with the presenter of the window that manages the contacts, then close it"

	SpWindowSimulateOpenModal value: [ :window | aBlock value: window presenter ] during: [ aPresenter manageButton click ]
]

{ #category : 'helpers' }
NTContactsPresenterTest >> namesIn: aPresenter [

	^ aPresenter contactList items collect: [ :each | each name ] as: Array
]

{ #category : 'helpers' }
NTContactsPresenterTest >> presenter [

	^ NTContactsPresenter newApplication: application model: repository
]

{ #category : 'running' }
NTContactsPresenterTest >> setUp [

	super setUp.
	"the file dialogs change the last visited folder of the file browser"
	lastVisitedDirectory := StFileSystemModel lastVisitedDirectory.
	repository := NTContactRepository on: FileSystem memory root / 'contacts'.
	application := SpApplication new
]

{ #category : 'running' }
NTContactsPresenterTest >> tearDown [

	StFileSystemModel new currentDirectory: lastVisitedDirectory.
	super tearDown
]

{ #category : 'tests - managing' }
NTContactsPresenterTest >> testActivatedContactIsShownInTheForm [

	| presenter marcus |
	marcus := repository newContactNamed: 'Marcus Denker'.
	presenter := self presenter.
	presenter searchInput text: 'Anne'.
	self manageIn: presenter do: [ :manager | manager openContact: marcus ].
	self assert: presenter selectedContact identicalTo: marcus.
	self assert: presenter isShowingEditor
]

{ #category : 'tests - deleting' }
NTContactsPresenterTest >> testDeleteRemovesTheSelectedContact [

	| presenter marcus |
	marcus := repository newContactNamed: 'Marcus Denker'.
	presenter := self presenter.
	presenter selectContact: marcus.
	presenter deleteSelectedContact.
	self assertEmpty: repository contacts.
	self assertEmpty: presenter contactList items.
	self deny: presenter isShowingEditor
]

{ #category : 'tests - managing' }
NTContactsPresenterTest >> testDeletedContactsAreGoneFromTheListWhenGoingBack [
	"The form shows none of them: its next save would write the file again"

	| presenter marcus |
	marcus := repository newContactNamed: 'Marcus Denker'.
	repository newContactNamed: 'Anne Dupont'.
	presenter := self presenter.
	presenter selectContact: marcus.
	self manageIn: presenter do: [ :manager |
			manager contactTable selectItems: { marcus }.
			manager deleteButton click ].
	self assert: (self namesIn: presenter) equals: #( 'Anne Dupont' ).
	self assert: presenter editor model isNil
]

{ #category : 'tests - editing' }
NTContactsPresenterTest >> testEditedNameIsShownInTheListAndStaysSelected [

	| presenter marcus |
	marcus := repository newContactNamed: 'Marcus Denker'.
	repository newContactNamed: 'Anne Dupont'.
	presenter := self presenter.
	presenter selectContact: marcus.
	presenter editor givenNameInput text: 'Alain'.
	presenter editor applyChanges.
	self assert: (self namesIn: presenter) equals: #( 'Alain Denker' 'Anne Dupont' ).
	self assert: presenter selectedContact identicalTo: marcus
]

{ #category : 'tests - creating' }
NTContactsPresenterTest >> testEmptyNewContactFieldCreatesNothing [

	| presenter |
	presenter := self presenter.
	presenter newContactInput text: '  '.
	presenter createContactFromInput.
	self assertEmpty: repository contacts
]

{ #category : 'tests - vcard' }
NTContactsPresenterTest >> testExportDialogBelongsToTheApplication [

	self assert: self presenter newExportDialog application identicalTo: application
]

{ #category : 'tests - vcard' }
NTContactsPresenterTest >> testExportWritesTheShownContacts [

	| presenter file |
	repository newContactNamed: 'Marcus Denker'.
	repository newContactNamed: 'Anne Dupont'.
	presenter := self presenter.
	presenter searchInput text: 'anne'.
	file := FileSystem memory root / 'out.vcf'.
	presenter exportTo: file.
	self assert: ((NTVCardReader read: file contents) collect: [ :each | each name ] as: Array) equals: #( 'Anne Dupont' )
]

{ #category : 'tests - vcard' }
NTContactsPresenterTest >> testImportDialogBelongsToTheApplication [

	self assert: self presenter newImportDialog application identicalTo: application
]

{ #category : 'tests - vcard' }
NTContactsPresenterTest >> testImportFileAddsTheNewContacts [

	| presenter |
	repository newContactNamed: 'Marcus Denker'.
	presenter := self presenter.
	self
		assert: (presenter importFile: (self fileOf: {
						  (NTContact new
							   givenName: 'Marcus';
							   familyName: 'Denker';
							   yourself).
						  (NTContact new
							   givenName: 'Anne';
							   familyName: 'Dupont';
							   yourself) }))
		equals: 'Contacts of contacts.vcf: 1 added, 0 completed, 1 unchanged.'.
	self assert: (self namesIn: presenter) equals: #( 'Anne Dupont' 'Marcus Denker' ).
	self assert: presenter selectedContact name equals: 'Anne Dupont'
]

{ #category : 'tests - vcard' }
NTContactsPresenterTest >> testImportFileKeepsTheEditsAndCompletesTheContactInTheForm [
	"The form is saved before the import, and filled again after it: otherwise its next save would remove what the import added"

	| presenter marcus |
	marcus := repository newContactNamed: 'Marcus Denker'.
	presenter := self presenter.
	presenter selectContact: marcus.
	presenter editor organisationInput text: 'RMoD'.
	self
		assert: (presenter importFile: (self fileOf: { NTContact instanceMarcus }))
		equals: 'Contacts of contacts.vcf: 0 added, 1 completed, 0 unchanged.'.
	presenter editor applyChanges.
	self assert: marcus organisation equals: 'RMoD'.
	self assert: marcus emails first value equals: 'marcus@inria.fr'.
	self assert: marcus phones size equals: 1
]

{ #category : 'tests - vcard' }
NTContactsPresenterTest >> testImportFileWithoutCardSaysSo [

	| file |
	file := FileSystem memory root / 'notes.txt'.
	file writeStreamDo: [ :stream | stream nextPutAll: 'Not a card' ].
	self assert: (self presenter importFile: file) equals: 'No contact found in notes.txt.'
]

{ #category : 'tests - showing' }
NTContactsPresenterTest >> testListShowsTheContactsSortedByName [

	repository newContactNamed: 'Marcus Denker'.
	repository newContactNamed: 'Anne Dupont'.
	self assert: (self namesIn: self presenter) equals: #( 'Anne Dupont' 'Marcus Denker' )
]

{ #category : 'tests - managing' }
NTContactsPresenterTest >> testManagingSavesTheFormFirst [

	| presenter marcus organisation |
	marcus := repository newContactNamed: 'Marcus Denker'.
	presenter := self presenter.
	presenter selectContact: marcus.
	presenter editor organisationInput text: 'Inria'.
	self manageIn: presenter do: [ :manager | organisation := manager contactTable items first organisation ].
	self assert: organisation equals: 'Inria'
]

{ #category : 'tests - creating' }
NTContactsPresenterTest >> testNewContactFieldCreatesAndSelectsTheContact [

	| presenter marcus |
	presenter := self presenter.
	presenter newContactInput text: 'Marcus Denker'.
	presenter createContactFromInput.
	marcus := repository contactWithId: 'marcus-denker'.
	self assert: marcus familyName equals: 'Denker'.
	self assert: presenter selectedContact identicalTo: marcus.
	self assert: presenter isShowingEditor.
	self assertEmpty: presenter newContactInput text
]

{ #category : 'tests - editing' }
NTContactsPresenterTest >> testSavingKeepsTheRowsOfTheForm [
	"The list is refreshed after a save: the form must not be filled again, which would rebuild the row being typed in"

	| presenter marcus row |
	marcus := repository newContactNamed: 'Marcus Denker'.
	presenter := self presenter.
	presenter selectContact: marcus.
	presenter editor addEmail.
	row := presenter editor emailRows first.
	row valueInput text: 'marcus@inria.fr'.
	presenter editor applyChanges.
	self assert: presenter editor emailRows first identicalTo: row
]

{ #category : 'tests - searching' }
NTContactsPresenterTest >> testSearchMatchesNameOrganisationAndEmails [

	| presenter marcus |
	marcus := repository newContactNamed: 'Marcus Denker'.
	marcus addEmail: 'marcus@inria.fr' label: 'work'.
	repository save: marcus.
	(repository newContactNamed: 'Anne Dupont')
		organisation: 'Pharo Consortium';
		yourself.
	repository newContactNamed: 'Bob'.
	presenter := self presenter.
	presenter searchInput text: 'INRIA'.
	self assert: (self namesIn: presenter) equals: #( 'Marcus Denker' ).
	presenter searchInput text: 'consortium'.
	self assert: (self namesIn: presenter) equals: #( 'Anne Dupont' ).
	presenter searchInput text: 'du'.
	self assert: (self namesIn: presenter) equals: #( 'Anne Dupont' )
]

{ #category : 'tests - showing' }
NTContactsPresenterTest >> testSelectedContactIsShownInTheEditor [

	| presenter marcus |
	marcus := repository newContactNamed: 'Marcus Denker'.
	presenter := self presenter.
	presenter selectContact: marcus.
	self assert: presenter isShowingEditor.
	self assert: presenter editor model identicalTo: marcus
]

{ #category : 'tests - editing' }
NTContactsPresenterTest >> testSelectingAnotherContactSavesTheEditedOne [

	| presenter marcus anne |
	marcus := repository newContactNamed: 'Marcus Denker'.
	anne := repository newContactNamed: 'Anne Dupont'.
	presenter := self presenter.
	presenter selectContact: marcus.
	presenter editor organisationInput text: 'Inria'.
	presenter selectContact: anne.
	self assert: marcus organisation equals: 'Inria'
]

{ #category : 'tests - showing' }
NTContactsPresenterTest >> testWithoutSelectionTheHintIsShown [

	| presenter |
	repository newContactNamed: 'Marcus Denker'.
	presenter := self presenter.
	self deny: presenter isShowingEditor.
	self assert: presenter selectedContact isNil
]
