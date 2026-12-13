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

`NT3NoteTakerPresenter>>#showContacts` creates me on the first use of the contacts pane, on `NT3Application>>#contactsRepository`, and keeps me. Before another pane is shown, it asks my form to apply its changes (`NT3NoteTakerPresenter>>#leaveShownPane`).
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
		'isRefreshing'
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

{ #category : 'initialization' }
NTContactsPresenter >> connectPresenters [

	newContactInput whenSubmitDo: [ :text | self createContactFromInput ].
	contactList whenSelectionChangedDo: [ :selection | self contactSelected: selection selectedItem ].
	searchInput whenTextChangedDo: [ self refreshKeeping: self selectedContact ].
	editor whenContactSavedDo: [ :contact | self refreshKeeping: contact ]
]

{ #category : 'private' }
NTContactsPresenter >> contact: aContact matches: aString [

	^ ({ aContact name. aContact organisation } , (aContact emails collect: [ :each | each value ] as: Array)) anySatisfy: [ :each |
		  each includesSubstring: aString caseSensitive: false ]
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
	editor givenNameInput adapter ifNotNil: [ editor givenNameInput takeKeyboardFocus ]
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
						    add: deleteButton width: 28;
						    yourself)
				   expand: false;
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
	deleteButton := self newButton
		                icon: (self iconNamed: #remove);
		                help: 'Delete the selected contact';
		                action: [ self requestDeleteSelectedContact ];
		                yourself.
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

{ #category : 'initialization' }
NTContactsPresenter >> modelChanged [

	editor repository: self model.
	self refreshKeeping: nil
]

{ #category : 'accessing' }
NTContactsPresenter >> newContactInput [

	^ newContactInput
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
	^ self model contacts select: [ :each | search isEmpty or: [ self contact: each matches: search ] ]
]
