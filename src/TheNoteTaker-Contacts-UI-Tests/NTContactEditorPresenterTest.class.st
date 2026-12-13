"
I test `NTContactEditorPresenter` on a contact of an address book in a memory file system. `submit:` does what Enter does in a field. Leaving a field can only be observed through its widget: it runs the same `applyChanges` that the tests call directly.
"
Class {
	#name : 'NTContactEditorPresenterTest',
	#superclass : 'TestCase',
	#instVars : [
		'repository',
		'contact',
		'editor'
	],
	#category : 'TheNoteTaker-Contacts-UI-Tests',
	#package : 'TheNoteTaker-Contacts-UI-Tests'
}

{ #category : 'helpers' }
NTContactEditorPresenterTest >> readBack [

	^ (NTContactRepository on: repository folder) contactWithId: contact id
]

{ #category : 'running' }
NTContactEditorPresenterTest >> setUp [

	super setUp.
	repository := NTContactRepository on: FileSystem memory root / 'contacts'.
	contact := repository newContactNamed: 'Marcus Denker'.
	editor := NTContactEditorPresenter on: contact in: repository
]

{ #category : 'helpers' }
NTContactEditorPresenterTest >> submit: aTextPresenter [
	"Do what Enter does in aTextPresenter"

	(aTextPresenter internalActions allCommands detect: [ :each | each name beginsWith: 'shortcut' ]) execute
]

{ #category : 'tests - saving' }
NTContactEditorPresenterTest >> testAddedEmailIsSavedOnceItHasAValue [

	| row |
	editor addEmail.
	row := editor emailRows last.
	row valueInput text: 'marcus@inria.fr'.
	self submit: row valueInput.
	self assert: contact emails asArray equals: { NTLabeledValue label: 'work' value: 'marcus@inria.fr' }
]

{ #category : 'tests - saving' }
NTContactEditorPresenterTest >> testAddressIsSaved [

	| row |
	editor addAddress.
	row := editor addressRows last.
	row cityInput text: 'Lille'.
	self submit: row cityInput.
	self assert: contact addresses first city equals: 'Lille'.
	self assert: contact addresses first label equals: 'work'
]

{ #category : 'tests - saving' }
NTContactEditorPresenterTest >> testApplyWithoutChangeDoesNotSave [

	| date |
	date := DateAndTime year: 2026 month: 1 day: 1 hour: 0 minute: 0 second: 0.
	repository save: contact at: date.
	editor model: contact.
	editor applyChanges.
	self assert: contact lastModificationDate equals: date
]

{ #category : 'tests - saving' }
NTContactEditorPresenterTest >> testBirthdayIsSaved [

	editor birthdayInput text: '1975-03-01'.
	self submit: editor birthdayInput.
	self assert: contact birthday equals: (Date year: 1975 month: 3 day: 1)
]

{ #category : 'tests - saving' }
NTContactEditorPresenterTest >> testBirthdayNotWrittenAsIsoDateIsNotSaved [

	editor birthdayInput text: 'March'.
	editor applyChanges.
	self assert: contact birthday isNil.
	self assert: (editor errorLabel label includesSubstring: 'yyyy-mm-dd')
]

{ #category : 'tests - id' }
NTContactEditorPresenterTest >> testChangedIdIsSaved [

	editor changeIdTo: 'marcus'.
	self assert: contact id equals: 'marcus'.
	self assert: ((NTContactRepository on: repository folder) contactWithId: 'marcus') isNotNil
]

{ #category : 'tests - saving' }
NTContactEditorPresenterTest >> testChangedLabelIsSaved [

	contact addPhone: '+33 6' label: 'mobile'.
	editor model: contact.
	editor phoneRows first labelList selectItem: 'home'.
	self assert: contact phones first label equals: 'home'.
	self assert: self readBack phones first label equals: 'home'
]

{ #category : 'tests - id' }
NTContactEditorPresenterTest >> testEmptyIdGivesBackTheIdFromTheName [

	contact id: 'marcus'.
	editor changeIdTo: ' '.
	self assert: contact id equals: 'marcus-denker'
]

{ #category : 'tests - saving' }
NTContactEditorPresenterTest >> testEmptyRowIsNotSaved [

	editor addPhone.
	editor applyChanges.
	self assertEmpty: contact phones.
	self assert: editor phoneRows size equals: 1
]

{ #category : 'tests - showing' }
NTContactEditorPresenterTest >> testFieldsShowTheContact [

	contact organisation: 'Inria'.
	editor model: contact.
	self assert: editor givenNameInput text equals: 'Marcus'.
	self assert: editor familyNameInput text equals: 'Denker'.
	self assert: editor organisationInput text equals: 'Inria'.
	self assert: (editor idButton help includesSubstring: 'marcus-denker')
]

{ #category : 'tests - showing' }
NTContactEditorPresenterTest >> testFirstContactGivenIsShown [
	"The first model given to a presenter without model must update it too"

	| first |
	first := NTContactEditorPresenter newApplication: SpApplication new.
	first repository: repository.
	first model: contact.
	self assert: first givenNameInput text equals: 'Marcus'.
	self assert: first familyNameInput text equals: 'Denker'
]

{ #category : 'tests - showing' }
NTContactEditorPresenterTest >> testFormWithAllKindsOfRowsOpens [
	"Rows are built only when the form is opened"

	| window |
	contact
		addEmail: 'marcus@inria.fr' label: 'work';
		addAddress: NTPostalAddress instanceWorkAddress;
		addWebsite: 'https://marcusdenker.de'.
	editor model: contact.
	window := editor open.
	[
		editor addPhone.
		self assert: window isOpen ] ensure: [ window close ]
]

{ #category : 'tests - id' }
NTContactEditorPresenterTest >> testIdOfAnotherContactIsRefused [

	repository newContactNamed: 'Anne Dupont'.
	editor changeIdTo: 'anne-dupont'.
	self assert: contact id equals: 'marcus-denker'.
	self assert: (editor errorLabel label includesSubstring: 'anne-dupont')
]

{ #category : 'tests - saving' }
NTContactEditorPresenterTest >> testNotesAreSaved [

	editor notesText text: 'Met at ESUG.'.
	editor applyChanges.
	self assert: self readBack notes equals: 'Met at ESUG.'
]

{ #category : 'tests - showing' }
NTContactEditorPresenterTest >> testOtherFieldsAreShownReadOnly [

	contact otherFields at: 'nickname' put: 'Marcus D.'.
	editor model: contact.
	self assert: (editor otherFieldsText text asString includesSubstring: 'nickname').
	self deny: editor otherFieldsText isEditable
]

{ #category : 'tests - saving' }
NTContactEditorPresenterTest >> testRemoveButtonRemovesTheRowAndTheValue [

	contact addEmail: 'marcus@inria.fr' label: 'work'.
	editor model: contact.
	editor emailRows first removeButton click.
	self assertEmpty: editor emailRows.
	self assertEmpty: contact emails.
	self assertEmpty: self readBack emails
]

{ #category : 'tests - showing' }
NTContactEditorPresenterTest >> testRowsShowTheEmailsPhonesAddressesAndWebsites [

	contact
		addEmail: 'marcus@inria.fr' label: 'work';
		addPhone: '+33 6' label: 'mobile';
		addAddress: NTPostalAddress instanceWorkAddress;
		addWebsite: 'https://marcusdenker.de'.
	editor model: contact.
	self assert: editor emailRows first labeledValue equals: (NTLabeledValue label: 'work' value: 'marcus@inria.fr').
	self assert: editor phoneRows first labeledValue equals: (NTLabeledValue label: 'mobile' value: '+33 6').
	self assert: editor addressRows first address equals: NTPostalAddress instanceWorkAddress.
	self assert: editor websiteRows first website equals: 'https://marcusdenker.de'
]

{ #category : 'tests - saving' }
NTContactEditorPresenterTest >> testSavedBlockRunsAfterASave [

	| saved |
	editor whenContactSavedDo: [ :each | saved := each ].
	editor organisationInput text: 'Inria'.
	editor applyChanges.
	self assert: saved identicalTo: contact
]

{ #category : 'tests - saving' }
NTContactEditorPresenterTest >> testSubmittedFieldIsSaved [

	editor givenNameInput text: 'Marc'.
	self submit: editor givenNameInput.
	self assert: contact givenName equals: 'Marc'.
	self assert: self readBack givenName equals: 'Marc'
]

{ #category : 'tests - saving' }
NTContactEditorPresenterTest >> testWebsiteIsSaved [

	editor addWebsite.
	editor websiteRows last valueInput text: 'https://pharo.org'.
	editor applyChanges.
	self assert: contact websites asArray equals: #( 'https://pharo.org' )
]
