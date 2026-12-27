"
I am the contacts pane of the note taker: on the left a ""New contact…"" field, the list of contacts and a search; on the right the form of the selected contact (`NTContactEditorPresenter`), or a hint when none is selected. My model is an `NTContactRepository`.

## Examples

```
NTContactsPresenter exampleInMemory
```

## Design Rationale

- Creating a contact happens only in the ""New contact…"" field (`createContactFromInput`): the form only edits the selected contact, so typing never creates one by surprise.
- The search matches the name, the organisation and the emails, ignoring case.
- The list is refreshed after each save of the form, to show the new name. While it is refilled, its selection changes are ignored (`isRefreshing`): otherwise the form would be filled again and the row being typed in rebuilt.
- The form and the hint are swapped in `detailLayout`; the form is kept and given each selected contact.
- Selecting another contact, or deleting one, saves the edits of the contact shown first.

## Usage

`NT3NoteTakerPresenter>>#showContacts` creates me on the first use of the contacts pane, on `NT3Application>>#contactsRepository`, and keeps me. Before another pane is shown, it asks me to save what is edited in my form (`applyChanges`, sent by `NT3NoteTakerPresenter>>#leaveShownPane`).

The buttons below the list import the contacts of a vCard file (`NTVCardReader`, then `NTContactRepository>>import:`, which gives a contact already there its missing phones and emails) and export the contacts shown, those the search keeps, as vCards 3.0 (`NTVCardWriter`). The last one opens the table that manages several contacts at once (`NTContactsManagerPresenter`).
"
Class {
	#name : 'NTContactsPresenter',
	#superclass : 'SpPresenterWithModel',
	#instVars : [
		'newContactInput',
		'contactList',
		'searchInput',
		'deleteButton',
		'editor',
		'noContactHint',
		'detailLayout',
		'isRefreshing',
		'importButton',
		'exportButton',
		'manageButton'
	],
	#category : 'TheNoteTaker-Contacts-UI',
	#package : 'TheNoteTaker-Contacts-UI'
}

{ #category : 'examples' }
NTContactsPresenter class >> exampleInMemory [
	"The contacts pane on an address book in memory, with its first contact selected"

	<example>
	| presenter repository |
	repository := NTContactRepository instanceInMemory.
	presenter := self on: repository.
	presenter open.
	presenter selectContact: (repository contactWithId: 'marcus-denker').
	^ presenter
]

{ #category : 'contacts' }
NTContactsPresenter >> applyChanges [
	"Save what is edited in the form of the contact shown"

	editor applyChanges
]

{ #category : 'initialization' }
NTContactsPresenter >> connectPresenters [

	newContactInput whenSubmitDo: [ :text | self createContactFromInput ].
	contactList whenSelectionChangedDo: [ :selection | self contactSelected: selection selectedItem ].
	searchInput whenTextChangedDo: [ self refreshKeeping: self selectedContact ].
	editor whenContactSavedDo: [ :contact | self refreshKeeping: contact ]
]

{ #category : 'accessing' }
NTContactsPresenter >> contactList [

	^ contactList
]

{ #category : 'private' }
NTContactsPresenter >> contactSelected: aContactOrNil [
	"Show the contact selected in the form, after saving the one shown; without selection, show the hint"

	self isRefreshing ifTrue: [ ^ self ].
	aContactOrNil ifNil: [ ^ self showHint ].
	aContactOrNil == editor model ifTrue: [ ^ self showEditor ].
	editor applyChanges.
	editor model: aContactOrNil.
	self showEditor
]

{ #category : 'contacts' }
NTContactsPresenter >> createContactFromInput [
	"Create a contact named as typed in the new contact field, select it and go to its form. An empty name creates nothing"

	| name contact |
	name := newContactInput text asString trimBoth.
	name ifEmpty: [ ^ self ].
	contact := self model newContactNamed: name.
	newContactInput text: ''.
	searchInput text: ''.
	self refreshKeeping: contact.
	editor takeKeyboardFocus
]

{ #category : 'layout' }
NTContactsPresenter >> defaultLayout [

	^ SpPanedLayout newLeftToRight
		  positionOfSlider: 30 percent;
		  add: (SpBoxLayout newTopToBottom
				   spacing: 4;
				   add: 'Contacts' expand: false;
				   add: newContactInput expand: false;
				   add: contactList;
				   add: searchInput expand: false;
				   add: (SpBoxLayout newLeftToRight
						    spacing: 4;
						    add: deleteButton width: 32;
						    add: importButton width: 32;
						    add: exportButton width: 32;
						    add: manageButton width: 32;
						    yourself)
				   withConstraints: [ :constraints | constraints height: 28 ];
				   yourself);
		  add: detailLayout;
		  yourself
]

{ #category : 'accessing' }
NTContactsPresenter >> deleteButton [

	^ deleteButton
]

{ #category : 'contacts' }
NTContactsPresenter >> deleteSelectedContact [

	| contact |
	contact := self selectedContact.
	contact ifNil: [ ^ self ].
	editor model: nil.
	self model remove: contact.
	self refreshKeeping: nil
]

{ #category : 'accessing' }
NTContactsPresenter >> editor [

	^ editor
]

{ #category : 'vcard' }
NTContactsPresenter >> export: aCollection to: aFileReference [
	"Write the contacts of aCollection as vCards 3.0 in aFileReference"

	aFileReference ensureDelete.
	aFileReference writeStreamDo: [ :stream | stream nextPutAll: (NTVCardWriter write: aCollection) ]
]

{ #category : 'vcard' }
NTContactsPresenter >> exportTo: aFileReference [
	"Write the contacts shown, those the search keeps"

	self export: self shownContacts to: aFileReference
]

{ #category : 'vcard' }
NTContactsPresenter >> importFile: aFileReference [
	"Add the contacts of the vCard file aFileReference, completing those already there; answer what was done, to tell the user. The form is saved first and filled again after: it would otherwise lose its edits, or remove what was added to its contact at its next save"

	| read import shown |
	read := NTVCardReader read: aFileReference contents.
	read ifEmpty: [ ^ 'No contact found in {1}.' format: { aFileReference basename } ].
	self applyChanges.
	import := self model import: read.
	(import completed includes: editor model) ifTrue: [ editor updatePresenter ].
	shown := import added , import completed.
	self refreshKeeping: (shown ifEmpty: [ self selectedContact ] ifNotEmpty: [ shown first ]).
	^ 'Contacts of {1}: {2} added, {3} completed, {4} unchanged.' format: {
			  aFileReference basename.
			  import added size.
			  import completed size.
			  import unchanged size }
]

{ #category : 'initialization' }
NTContactsPresenter >> initializeButtons [

	deleteButton := self newButton
		                icon: (self iconNamed: #remove);
		                help: 'Delete the selected contact';
		                action: [ self requestDeleteSelectedContact ];
		                yourself.
	importButton := self newButton
		                icon: (self iconNamed: #smallOpen);
		                help: 'Import…: add the contacts of a vCard file';
		                action: [ self requestImport ];
		                yourself.
	exportButton := self newButton
		                icon: (self iconNamed: #smallExport);
		                help: 'Export…: write the contacts shown in a vCard file';
		                action: [ self requestExport ];
		                yourself.
	manageButton := self newButton
		                icon: (self iconNamed: #table);
		                help: 'Manage…: show the contacts in a table, to delete or export several at once';
		                action: [ self manageContacts ];
		                yourself
]

{ #category : 'initialization' }
NTContactsPresenter >> initializePresenters [
	"creating a contact happens only here: the form on the right only edits the selected one"

	newContactInput := self newTextInput
		                   placeholder: 'New contact…';
		                   help: 'Type the name of a new contact, then Enter creates it';
		                   yourself.
	contactList := self newList
		               display: [ :contact | contact name ];
		               yourself.
	searchInput := self newSearchInput
		               placeholder: 'Search the contacts';
		               yourself.
	self initializeButtons.
	editor := self instantiate: NTContactEditorPresenter.
	noContactHint := self newLabel
		                 label: 'Select a contact, or type a name in New contact… to create one';
		                 yourself.
	detailLayout := SpBoxLayout newTopToBottom
		                add: noContactHint;
		                yourself.
	self focusOrder
		add: newContactInput;
		add: contactList;
		add: searchInput;
		add: editor
]

{ #category : 'testing' }
NTContactsPresenter >> isRefreshing [
	"Answer whether the list is being refilled"

	^ isRefreshing ifNil: [ false ]
]

{ #category : 'testing' }
NTContactsPresenter >> isShowingEditor [

	^ detailLayout children includes: editor
]

{ #category : 'accessing' }
NTContactsPresenter >> manageButton [

	^ manageButton
]

{ #category : 'managing' }
NTContactsPresenter >> manageContacts [
	"Open the table of the contacts, then show the contact opened from it, if any. The form is saved and shows no contact meanwhile: the table may delete the one it had. The window is modal, so that no contact is edited here while the table deletes it"

	| manager |
	self applyChanges.
	self refreshKeeping: nil.
	manager := self newManager.
	manager openModal.
	self refreshKeeping: nil.
	manager openedContact ifNotNil: [ :contact | self selectContact: contact ]
]

{ #category : 'initialization' }
NTContactsPresenter >> modelChanged [

	editor repository: self model.
	self refreshKeeping: nil
]

{ #category : 'accessing' }
NTContactsPresenter >> newContactInput [

	^ newContactInput
]

{ #category : 'vcard' }
NTContactsPresenter >> newExportDialog [
	"Answer the dialog choosing the file the contacts shown are written in"

	^ (self application instantiate: StSaveFilePresenter)
		  defaultFolder: FileLocator documents asFileReference;
		  nameText: 'contacts.vcf';
		  yourself
]

{ #category : 'vcard' }
NTContactsPresenter >> newImportDialog [
	"Answer the dialog choosing the vCard file to import"

	^ (self application instantiate: StOpenFilePresenter)
		  openFolder: FileLocator documents asFileReference;
		  title: 'Import contacts from a vCard file';
		  extensions: #( 'vcf' 'vcard' ) named: 'vCard files';
		  yourself
]

{ #category : 'managing' }
NTContactsPresenter >> newManager [

	^ (self instantiate: NTContactsManagerPresenter on: self model)
		  whenExportRequestedDo: [ :contacts | self requestExportOf: contacts ];
		  yourself
]

{ #category : 'private' }
NTContactsPresenter >> refreshKeeping: aContactOrNil [
	"Show the contacts again, with aContactOrNil selected when it is shown. The selection changes while the list is refilled: the form is left alone meanwhile, so that it is not filled again while being typed in"

	| contacts |
	contacts := self shownContacts.
	isRefreshing := true.
	[
		contactList items: contacts.
		(aContactOrNil isNotNil and: [ contacts includes: aContactOrNil ]) ifTrue: [ contactList selectItem: aContactOrNil ] ] ensure: [ isRefreshing := false ].
	self contactSelected: contactList selectedItem
]

{ #category : 'contacts' }
NTContactsPresenter >> requestDeleteSelectedContact [

	self selectedContact ifNil: [ ^ self ].
	(self application newConfirm
		 title: 'Delete contact';
		 label: ('Delete {1}? Links to it are left as they are' format: { self selectedContact name });
		 openModal) ifTrue: [ self deleteSelectedContact ]
]

{ #category : 'vcard' }
NTContactsPresenter >> requestExport [

	self requestExportOf: self shownContacts
]

{ #category : 'vcard' }
NTContactsPresenter >> requestExportOf: aCollection [
	"Choose a file and write the contacts of aCollection in it, as vCards"

	self newExportDialog
		okAction: [ :file |
				self export: aCollection to: file.
				self inform: ('Exported {1} contacts to {2}.' format: {
									 aCollection size.
									 file basename }) ];
		openModal
]

{ #category : 'vcard' }
NTContactsPresenter >> requestImport [
	"Choose a vCard file and add its new contacts"

	| selection file |
	selection := self newImportDialog openModal.
	selection ifNil: [ ^ self ].
	"the dialog answers the entries selected"
	file := selection isCollection
		        ifTrue: [ selection ifEmpty: [ ^ self ] ifNotEmpty: [ :entries | entries first ] ]
		        ifFalse: [ selection ].
	self inform: (self importFile: file asFileReference)
]

{ #category : 'accessing' }
NTContactsPresenter >> searchInput [

	^ searchInput
]

{ #category : 'contacts' }
NTContactsPresenter >> selectContact: aContact [
	"Show aContact, clearing the search when it hides it"

	(contactList items includes: aContact) ifFalse: [ searchInput text: '' ].
	contactList selectItem: aContact
]

{ #category : 'contacts' }
NTContactsPresenter >> selectedContact [

	^ contactList selectedItem
]

{ #category : 'private' }
NTContactsPresenter >> showEditor [

	(detailLayout children includes: editor) ifTrue: [ ^ self ].
	detailLayout
		removeAll;
		add: editor
]

{ #category : 'private' }
NTContactsPresenter >> showHint [

	(detailLayout children includes: noContactHint) ifTrue: [ ^ self ].
	editor applyChanges.
	editor model: nil.
	detailLayout
		removeAll;
		add: noContactHint
]

{ #category : 'private' }
NTContactsPresenter >> shownContacts [
	"Answer the contacts whose name, organisation or emails include the search, ignoring case"

	| search |
	search := searchInput text asString trimBoth.
	^ self model contacts select: [ :each | search isEmpty or: [ each matches: search ] ]
]
