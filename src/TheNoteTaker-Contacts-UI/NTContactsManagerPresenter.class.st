"
I am the window that manages many contacts at once: a table of the contacts of an `NTContactRepository`, my model, where several are selected, then merged, deleted or exported together. A search and a list of filters choose the contacts shown.

## Examples

```
NTContactsManagerPresenter exampleInMemory
```

## Design Rationale

- Deleting asks no confirmation: it only moves the files to the trash folder (`NTContactRepository>>#remove:`), and `undo` brings back the contacts deleted together. It also undoes a merge. The last action is undone first (`undoBlocks`); what can be undone is forgotten when I am closed, but the files stay in the trash.
- A merge asks only which contact to keep (`requestMerge`), and proposes the one with the most information first, so that Enter is most often enough.
- A filter is a message of the repository (`filters`): the possible duplicates, the contacts without phone and email…, so that finding contacts can be tested and used without me.
- I do not edit a contact: a double click closes me and gives it to my owner (`openedContact`), which shows it in its form.
- I am a modal window, not a pane swapped with the form. Spec builds a pane again each time it is put back, and hiding it squashes its rows. Modal, so that no contact is edited in the form while I delete it.

## Usage

1. `NTContactsPresenter>>#manageContacts` creates me on its repository and opens me, once its form is saved.
2. The contacts to export are given to the block of `whenExportRequestedDo:`, which asks the file.
3. When I am closed, `NTContactsPresenter` shows its list again. I am not reused.
"
Class {
	#name : 'NTContactsManagerPresenter',
	#superclass : 'SpPresenterWithModel',
	#instVars : [
		'searchInput',
		'filterList',
		'countLabel',
		'contactTable',
		'exportButton',
		'deleteButton',
		'undoButton',
		'exportBlock',
		'openedContact',
		'undoBlocks',
		'mergeButton'
	],
	#category : 'TheNoteTaker-Contacts-UI',
	#package : 'TheNoteTaker-Contacts-UI'
}

{ #category : 'examples' }
NTContactsManagerPresenter class >> exampleInMemory [
	"The contacts of an address book in memory, in the table"

	<example>
	^ (self on: NTContactRepository instanceInMemory)
		  open;
		  yourself
]

{ #category : 'initialization' }
NTContactsManagerPresenter >> connectPresenters [

	searchInput whenTextChangedDo: [ self refresh ].
	filterList whenSelectedItemChangedDo: [ self refresh ].
	contactTable
		whenSelectionChangedDo: [ self updateSelection ];
		whenActivatedDo: [ :selection | selection selectedItems ifNotEmpty: [ :contacts | self openContact: contacts first ] ].
	{
		KeyboardKey backspace.
		KeyboardKey delete } do: [ :key |
			contactTable addShortcutWith: [ :action |
					action
						shortcutKey: key asKeyCombination;
						action: [ self deleteSelectedContacts ] ] ]
]

{ #category : 'accessing' }
NTContactsManagerPresenter >> contactTable [

	^ contactTable
]

{ #category : 'accessing' }
NTContactsManagerPresenter >> countLabel [

	^ countLabel
]

{ #category : 'layout' }
NTContactsManagerPresenter >> defaultLayout [
	"The buttons keep their natural size: with a fixed width, one with a label becomes higher than its row and does not show it"

	^ SpBoxLayout newTopToBottom
		  spacing: 4;
		  add: (SpBoxLayout newLeftToRight
				   spacing: 4;
				   add: searchInput;
				   add: filterList width: 200;
				   yourself)
		  height: 28;
		  add: contactTable;
		  add: (SpBoxLayout newLeftToRight
				   spacing: 4;
				   add: countLabel;
				   add: mergeButton expand: false;
				   add: exportButton expand: false;
				   add: deleteButton expand: false;
				   add: undoButton expand: false;
				   yourself)
		  expand: false;
		  yourself
]

{ #category : 'accessing' }
NTContactsManagerPresenter >> deleteButton [

	^ deleteButton
]

{ #category : 'contacts' }
NTContactsManagerPresenter >> deleteSelectedContacts [
	"Move the selected contacts to the trash. No confirmation is asked: undo brings them back"

	| contacts |
	contacts := contactTable selectedItems asArray.
	contacts ifEmpty: [ ^ self ].
	contacts do: [ :each | self model remove: each ].
	undoBlocks addLast: [
			contacts do: [ :each | self model restore: each ].
			contacts ].
	self refreshSelecting: #(  )
]

{ #category : 'private' }
NTContactsManagerPresenter >> descriptionOf: aContact [
	"Answer the name of aContact and what tells it from its possible duplicates"

	^ ' — ' join: ({
			   aContact name.
			   aContact organisation.
			   (self textOf: aContact emails).
			   (self textOf: aContact phones) } reject: [ :each | each isEmpty ])
]

{ #category : 'accessing' }
NTContactsManagerPresenter >> exportButton [

	^ exportButton
]

{ #category : 'contacts' }
NTContactsManagerPresenter >> exportContacts [
	"Give the selected contacts, or those shown when none is selected, to my owner, which asks the file"

	exportBlock value: (contactTable selectedItems ifEmpty: [ self shownContacts ])
]

{ #category : 'accessing' }
NTContactsManagerPresenter >> filterList [

	^ filterList
]

{ #category : 'filtering' }
NTContactsManagerPresenter >> filters [
	"Answer the filters: their label and the message giving their contacts, sent to the repository"

	^ {
		  ('All contacts' -> #contacts).
		  ('Possible duplicates' -> #possibleDuplicates).
		  ('Without phone and email' -> #contactsWithoutPhoneAndEmail).
		  ('Without organisation' -> #contactsWithoutOrganisation) }
]

{ #category : 'initialization' }
NTContactsManagerPresenter >> initialize [

	undoBlocks := OrderedCollection new.
	exportBlock := [ :contacts |  ].
	super initialize
]

{ #category : 'initialization' }
NTContactsManagerPresenter >> initializeButtons [

	mergeButton := self newButton
		               icon: (self iconNamed: #group);
		               label: 'Merge…';
		               help: 'Make one contact of the selected ones, keeping all their phones and emails. The links to them still work';
		               action: [ self requestMerge ];
		               yourself.
	exportButton := self newButton
		                icon: (self iconNamed: #smallExport);
		                label: 'Export…';
		                help: 'Write the selected contacts, or all those shown when none is selected, in a vCard file';
		                action: [ self exportContacts ];
		                yourself.
	deleteButton := self newButton
		                icon: (self iconNamed: #remove);
		                label: 'Delete';
		                help: 'Move the selected contacts to the trash folder. Links to them are left as they are';
		                action: [ self deleteSelectedContacts ];
		                yourself.
	undoButton := self newButton
		              icon: (self iconNamed: #undo);
		              label: 'Undo';
		              help: 'Undo the last deletion or merge';
		              action: [ self undo ];
		              yourself
]

{ #category : 'initialization' }
NTContactsManagerPresenter >> initializeDialogWindow: aDialogWindowPresenter [

	aDialogWindowPresenter addDefaultButton: 'Close' do: [ :dialog | dialog close ]
]

{ #category : 'initialization' }
NTContactsManagerPresenter >> initializePresenters [

	searchInput := self newSearchInput
		               placeholder: 'Search the contacts';
		               yourself.
	filterList := self newDropList
		              items: self filters;
		              display: [ :filter | filter key ];
		              yourself.
	countLabel := self newLabel.
	contactTable := self newContactTable.
	self initializeButtons.
	self focusOrder
		add: searchInput;
		add: filterList;
		add: contactTable
]

{ #category : 'initialization' }
NTContactsManagerPresenter >> initializeWindow: aWindowPresenter [

	aWindowPresenter
		title: 'Manage contacts';
		initialExtent: 900 @ 600
]

{ #category : 'contacts' }
NTContactsManagerPresenter >> merge: aCollection into: aContact [

	| others before |
	others := aCollection reject: [ :each | each == aContact ].
	before := aContact copy.
	self model merge: others into: aContact.
	undoBlocks addLast: [
			self model unmerge: others from: aContact restoring: before.
			aCollection ].
	self refreshSelecting: { aContact }
]

{ #category : 'accessing' }
NTContactsManagerPresenter >> mergeButton [

	^ mergeButton
]

{ #category : 'updating' }
NTContactsManagerPresenter >> modelChanged [

	self refresh
]

{ #category : 'initialization' }
NTContactsManagerPresenter >> newContactTable [

	^ self newTable
		  beMultipleSelection;
		  beResizable;
		  addColumn: (SpStringTableColumn title: 'Name' evaluated: [ :contact | contact name ]) beSortable;
		  addColumn: (SpStringTableColumn title: 'Organisation' evaluated: [ :contact | contact organisation ]) beSortable;
		  addColumn: (SpStringTableColumn title: 'Email' evaluated: [ :contact | self textOf: contact emails ]) beSortable;
		  addColumn: (SpStringTableColumn title: 'Phone' evaluated: [ :contact | self textOf: contact phones ]) beSortable;
		  yourself
]

{ #category : 'contacts' }
NTContactsManagerPresenter >> openContact: aContact [
	"Close my window; my owner then shows aContact in its form"

	openedContact := aContact.
	self withWindowDo: [ :window | window close ]
]

{ #category : 'accessing' }
NTContactsManagerPresenter >> openedContact [
	"The contact double-clicked, or nil"

	^ openedContact
]

{ #category : 'updating' }
NTContactsManagerPresenter >> refresh [
	"Show the contacts again; those selected stay so when they are still shown"

	self refreshSelecting: contactTable selectedItems
]

{ #category : 'updating' }
NTContactsManagerPresenter >> refreshSelecting: aCollection [

	| contacts |
	contacts := self shownContacts.
	contactTable
		items: contacts;
		selectItems: (aCollection select: [ :each | contacts includes: each ]).
	self updateSelection
]

{ #category : 'contacts' }
NTContactsManagerPresenter >> requestMerge [
	"Ask which of the selected contacts to keep, proposing the one with the most information, then merge the others into it"

	| contacts kept |
	contacts := contactTable selectedItems asArray.
	contacts size > 1 ifFalse: [ ^ self ].
	kept := self application newSelect
		        title: 'Merge contacts';
		        message: ('Which of these {1} contacts to keep? It gets what the others have.' format: { contacts size });
		        display: [ :contact | self descriptionOf: contact ];
		        items: (contacts sorted: [ :a :b | a informationCount >= b informationCount ]);
		        openModal.
	kept ifNotNil: [ self merge: contacts into: kept ]
]

{ #category : 'accessing' }
NTContactsManagerPresenter >> searchInput [

	^ searchInput
]

{ #category : 'filtering' }
NTContactsManagerPresenter >> showOnly: aSelector [
	"Show the contacts answered by the repository to aSelector, one of my filters"

	filterList selectItem: (filterList items detect: [ :each | each value = aSelector ])
]

{ #category : 'filtering' }
NTContactsManagerPresenter >> shownContacts [
	"Answer the contacts of the filter that match the search"

	| search filter |
	self model ifNil: [ ^ #(  ) ].
	search := searchInput text asString trimBoth.
	filter := filterList selectedItem ifNil: [ #contacts ] ifNotNil: [ :item | item value ].
	^ (self model perform: filter) select: [ :each | search isEmpty or: [ each matches: search ] ]
]

{ #category : 'private' }
NTContactsManagerPresenter >> textOf: aCollection [
	"Answer the values of the phones or emails of a contact, on one line"

	^ ', ' join: (aCollection collect: [ :each | each value ])
]

{ #category : 'contacts' }
NTContactsManagerPresenter >> undo [
	"Undo the last deletion or merge; its contacts are then selected"

	undoBlocks ifEmpty: [ ^ self ].
	self refreshSelecting: undoBlocks removeLast value
]

{ #category : 'accessing' }
NTContactsManagerPresenter >> undoButton [

	^ undoButton
]

{ #category : 'updating' }
NTContactsManagerPresenter >> updateSelection [

	| selectedCount |
	selectedCount := contactTable selectedItems size.
	countLabel label: ('{1} of {2} selected' format: {
				 selectedCount.
				 contactTable items size }).
	mergeButton enabled: selectedCount > 1.
	deleteButton enabled: selectedCount > 0.
	undoButton enabled: undoBlocks isNotEmpty
]

{ #category : 'events' }
NTContactsManagerPresenter >> whenExportRequestedDo: aBlock [
	"aBlock receives the contacts to export"

	exportBlock := aBlock
]
