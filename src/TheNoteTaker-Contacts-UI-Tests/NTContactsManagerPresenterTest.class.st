"
I test the table that manages several contacts. How `NTContactsPresenter` opens it is tested by `NTContactsPresenterTest`.
"
Class {
	#name : 'NTContactsManagerPresenterTest',
	#superclass : 'TestCase',
	#instVars : [
		'repository',
		'application'
	],
	#category : 'TheNoteTaker-Contacts-UI-Tests',
	#package : 'TheNoteTaker-Contacts-UI-Tests'
}

{ #category : 'helpers' }
NTContactsManagerPresenterTest >> contactNamed: aString email: anEmail phone: aPhone [

	| contact |
	contact := repository newContactNamed: aString.
	anEmail ifNotNil: [ contact addEmail: anEmail label: 'work' ].
	aPhone ifNotNil: [ contact addPhone: aPhone label: 'work' ].
	repository save: contact.
	^ contact
]

{ #category : 'helpers' }
NTContactsManagerPresenterTest >> namesIn: aPresenter [

	^ aPresenter contactTable items collect: [ :each | each name ] as: Array
]

{ #category : 'helpers' }
NTContactsManagerPresenterTest >> presenter [

	^ NTContactsManagerPresenter newApplication: application model: repository
]

{ #category : 'running' }
NTContactsManagerPresenterTest >> setUp [

	super setUp.
	repository := NTContactRepository on: FileSystem memory root / 'contacts'.
	application := SpApplication new
]

{ #category : 'tests' }
NTContactsManagerPresenterTest >> testCountSaysHowManyAreSelected [

	| presenter |
	self contactNamed: 'Marcus' email: nil phone: nil.
	self contactNamed: 'Anne' email: nil phone: nil.
	presenter := self presenter.
	self assert: presenter countLabel label equals: '0 of 2 selected'.
	presenter contactTable selectAll.
	self assert: presenter countLabel label equals: '2 of 2 selected'
]

{ #category : 'tests' }
NTContactsManagerPresenterTest >> testDeleteIsOnlyPossibleWithASelection [

	| presenter |
	self contactNamed: 'Anne' email: nil phone: nil.
	presenter := self presenter.
	self deny: presenter deleteButton isEnabled.
	presenter contactTable selectAll.
	self assert: presenter deleteButton isEnabled
]

{ #category : 'tests - deleting' }
NTContactsManagerPresenterTest >> testDeleteRemovesAllTheSelectedContacts [

	| presenter marcus anne |
	marcus := self contactNamed: 'Marcus' email: nil phone: nil.
	anne := self contactNamed: 'Anne' email: nil phone: nil.
	self contactNamed: 'Paul' email: nil phone: nil.
	presenter := self presenter.
	presenter contactTable selectItems: {
			marcus.
			anne }.
	presenter deleteButton click.
	self assert: (self namesIn: presenter) equals: #( 'Paul' ).
	self assert: repository contacts size equals: 1.
	self assertEmpty: presenter contactTable selectedItems
]

{ #category : 'tests - filtering' }
NTContactsManagerPresenterTest >> testEachFilterCanBeShown [

	| presenter |
	self contactNamed: 'Marcus' email: 'home@example.org' phone: nil.
	self contactNamed: 'Anne' email: 'home@example.org' phone: nil.
	presenter := self presenter.
	presenter filterList items do: [ :each |
			presenter showOnly: each value.
			self assert: presenter contactTable items asArray equals: (repository perform: each value) asArray ]
]

{ #category : 'tests - exporting' }
NTContactsManagerPresenterTest >> testExportGivesTheSelectedContacts [

	| presenter anne exported |
	anne := self contactNamed: 'Anne' email: nil phone: nil.
	self contactNamed: 'Marcus' email: nil phone: nil.
	presenter := self presenter.
	presenter whenExportRequestedDo: [ :contacts | exported := contacts ].
	presenter contactTable selectItems: { anne }.
	presenter exportButton click.
	self assert: exported asArray equals: { anne }
]

{ #category : 'tests - exporting' }
NTContactsManagerPresenterTest >> testExportWithoutSelectionGivesTheContactsShown [

	| presenter anne exported |
	anne := self contactNamed: 'Anne' email: nil phone: nil.
	self contactNamed: 'Marcus' email: nil phone: nil.
	presenter := self presenter.
	presenter whenExportRequestedDo: [ :contacts | exported := contacts ].
	presenter searchInput text: 'anne'.
	presenter exportButton click.
	self assert: exported asArray equals: { anne }
]

{ #category : 'tests - filtering' }
NTContactsManagerPresenterTest >> testSearchAndFilterAreCombined [

	| presenter |
	self contactNamed: 'Marcus' email: 'marcus@inria.fr' phone: nil.
	self contactNamed: 'Marc' email: nil phone: nil.
	self contactNamed: 'Anne' email: nil phone: nil.
	presenter := self presenter.
	presenter searchInput text: 'marc'.
	self assert: (self namesIn: presenter) equals: #( 'Marc' 'Marcus' ).
	presenter showOnly: #contactsWithoutPhoneAndEmail.
	self assert: (self namesIn: presenter) equals: #( 'Marc' )
]

{ #category : 'tests' }
NTContactsManagerPresenterTest >> testTableShowsTheContactsSortedByName [

	self contactNamed: 'Marcus' email: nil phone: nil.
	self contactNamed: 'Anne' email: nil phone: nil.
	self assert: (self namesIn: self presenter) equals: #( 'Anne' 'Marcus' )
]

{ #category : 'tests - deleting' }
NTContactsManagerPresenterTest >> testUndoBringsBackTheDeletionsLastOneFirst [

	| presenter marcus anne |
	marcus := self contactNamed: 'Marcus' email: nil phone: nil.
	anne := self contactNamed: 'Anne' email: nil phone: nil.
	presenter := self presenter.
	self deny: presenter undoButton isEnabled.
	presenter contactTable selectItems: { marcus }.
	presenter deleteButton click.
	presenter contactTable selectItems: { anne }.
	presenter deleteButton click.
	presenter undoButton click.
	self assert: (self namesIn: presenter) equals: #( 'Anne' ).
	self assert: presenter contactTable selectedItems asArray equals: { anne }.
	presenter undoButton click.
	self assert: (self namesIn: presenter) equals: #( 'Anne' 'Marcus' ).
	self deny: presenter undoButton isEnabled
]
