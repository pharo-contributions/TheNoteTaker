"
I am the form of a contact: its names, organisation, job title, birthday, rows of emails, phones, addresses and websites, notes, and its other fields, read-only. My model is the `NTContact` shown; I save it in my repository.

## Examples

```
NTContactEditorPresenter exampleMarcus
```

## Design Rationale

- There is no Save button: a change is applied and saved when Enter is pressed in a field or the field is left (`applyChanges`). It is saved only when the file would change, so that leaving a field does not touch the modification date.
- Emails, phones, addresses and websites are rows (`NTContactRowPresenter` subclasses) with a label menu, their inputs and a remove button; each section has an Add button. Empty rows stay in the form but are not saved.
- Filling the form from a contact changes its inputs and labels, which would apply them: nothing is applied meanwhile (`isUpdating`), or rows still being built would empty the contact.
- The id is changed with the ""…"" button, as for task lists; an empty id gives back the id made from the name, and the id of another contact is refused with a message in the error line.
- A birthday not written yyyy-mm-dd is not taken; the error line says how to write it.

## Usage

`NTContactsPresenter` creates me once and gives me each selected contact (`model:`), or nil. It is told of each save through `whenContactSavedDo:`.

## Implementation Notes

The first model given to a presenter without model is kept without `modelChanged`: `initialize` starts me with a nil model so that the first contact given is shown.
"
Class {
	#name : 'NTContactEditorPresenter',
	#superclass : 'SpPresenterWithModel',
	#instVars : [
		'repository',
		'givenNameInput',
		'familyNameInput',
		'displayNameInput',
		'organisationInput',
		'jobTitleInput',
		'birthdayInput',
		'notesText',
		'emailRows',
		'phoneRows',
		'addressRows',
		'websiteRows',
		'emailsLayout',
		'phonesLayout',
		'addressesLayout',
		'websitesLayout',
		'savedBlock',
		'lastWritten',
		'idButton',
		'errorLabel',
		'otherFieldsText',
		'isUpdating'
	],
	#category : 'TheNoteTaker-Contacts-UI',
	#package : 'TheNoteTaker-Contacts-UI'
}

{ #category : 'labels' }
NTContactEditorPresenter class >> addressLabels [

	^ #( 'work' 'home' 'other' )
]

{ #category : 'labels' }
NTContactEditorPresenter class >> emailLabels [

	^ #( 'work' 'home' 'other' )
]

{ #category : 'examples' }
NTContactEditorPresenter class >> exampleMarcus [
	"The form of a contact with all kinds of fields, on an address book in memory"

	<example>
	| repository |
	repository := NTContactRepository instanceInMemory.
	^ (self on: (repository contactWithId: 'marcus-denker') in: repository) open
]

{ #category : 'instance creation' }
NTContactEditorPresenter class >> on: aContact in: aRepository [

	^ self new
		  repository: aRepository;
		  model: aContact;
		  yourself
]

{ #category : 'labels' }
NTContactEditorPresenter class >> phoneLabels [

	^ #( 'mobile' 'work' 'home' 'other' )
]

{ #category : 'adding' }
NTContactEditorPresenter >> addAddress [

	self addRow: self newAddressRow to: addressRows in: addressesLayout
]

{ #category : 'adding' }
NTContactEditorPresenter >> addEmail [

	self addRow: self newEmailRow to: emailRows in: emailsLayout
]

{ #category : 'adding' }
NTContactEditorPresenter >> addPhone [

	self addRow: self newPhoneRow to: phoneRows in: phonesLayout
]

{ #category : 'private' }
NTContactEditorPresenter >> addRow: aRow to: aCollection in: aLayout [
	"Show an empty row and go to it: it is saved once something is typed in it"

	aCollection add: aRow.
	self show: aRow in: aLayout.
	aRow takeKeyboardFocus
]

{ #category : 'adding' }
NTContactEditorPresenter >> addWebsite [

	self addRow: self newWebsiteRow to: websiteRows in: websitesLayout
]

{ #category : 'accessing' }
NTContactEditorPresenter >> addressRows [

	^ addressRows
]

{ #category : 'private' }
NTContactEditorPresenter >> applyBirthday [

	| text |
	text := birthdayInput text asString trimBoth.
	text ifEmpty: [ ^ self model birthday: nil ].
	[ self model birthday: (NTContactReader new dateFrom: text) ]
		on: NTContactParseError
		do: [ errorLabel label: 'The birthday is written yyyy-mm-dd, for example 1975-03-01' ]
]

{ #category : 'saving' }
NTContactEditorPresenter >> applyChanges [
	"Put the fields into the contact shown and save it, when something changed. Empty rows are left out. A birthday that is not written yyyy-mm-dd is not taken, and the error line says why"

	| contact |
	contact := self model.
	(contact isNil or: [ self isUpdating ]) ifTrue: [ ^ self ].
	errorLabel label: ''.
	contact
		givenName: givenNameInput text asString trimBoth;
		familyName: familyNameInput text asString trimBoth;
		displayName: displayNameInput text asString trimBoth;
		organisation: organisationInput text asString trimBoth;
		jobTitle: jobTitleInput text asString trimBoth;
		notes: notesText text asString.
	self applyBirthday.
	self applyRows.
	(NTContactWriter write: contact) = lastWritten ifTrue: [ ^ self ].
	self save
]

{ #category : 'private' }
NTContactEditorPresenter >> applyRows [

	| contact |
	contact := self model.
	contact emails
		removeAll;
		addAll: (emailRows reject: [ :each | each isEmpty ] thenCollect: [ :each | each labeledValue ]).
	contact phones
		removeAll;
		addAll: (phoneRows reject: [ :each | each isEmpty ] thenCollect: [ :each | each labeledValue ]).
	contact addresses
		removeAll;
		addAll: (addressRows reject: [ :each | each isEmpty ] thenCollect: [ :each | each address ]).
	contact websites
		removeAll;
		addAll: (websiteRows reject: [ :each | each isEmpty ] thenCollect: [ :each | each website ])
]

{ #category : 'accessing' }
NTContactEditorPresenter >> birthdayInput [

	^ birthdayInput
]

{ #category : 'id' }
NTContactEditorPresenter >> changeIdTo: aString [
	"Change the id of the contact shown and save it. An empty id gives back the id made from its name; an id of another contact is refused and the error line says why"

	| id |
	self model ifNil: [ ^ self ].
	id := aString asString trimBoth ifEmpty: [ NTContact idFromName: self model name ].
	id = self model id ifTrue: [ ^ self ].
	(repository isId: id takenBy: self model) ifTrue: [
			^ errorLabel label: ('Another contact has the id {1}' format: { id printString }) ].
	self model id: id.
	self updateIdButton.
	self save
]

{ #category : 'initialization' }
NTContactEditorPresenter >> connectPresenters [
	"A change is saved when Enter is pressed in its field or the field is left"

	self textInputs do: [ :each |
			each whenSubmitDo: [ :text | self applyChanges ].
			each eventHandler whenFocusLostDo: [ self applyChanges ] ].
	notesText whenSubmitDo: [ :text | self applyChanges ].
	notesText eventHandler whenFocusLostDo: [ self applyChanges ]
]

{ #category : 'api - focus' }
NTContactEditorPresenter >> defaultKeyboardFocus [

	^ givenNameInput
]

{ #category : 'layout' }
NTContactEditorPresenter >> defaultLayout [

	^ SpScrollableLayout with: (SpBoxLayout newTopToBottom
			   spacing: 6;
			   add: (SpBoxLayout newLeftToRight
					    spacing: 4;
					    add: givenNameInput;
					    add: familyNameInput;
					    add: idButton width: 28;
					    yourself)
			   height: 28;
			   add: displayNameInput height: 28;
			   add: (SpBoxLayout newLeftToRight
					    spacing: 4;
					    add: organisationInput;
					    add: jobTitleInput;
					    yourself)
			   height: 28;
			   add: birthdayInput height: 28;
			   add: errorLabel expand: false;
			   add: (self section: 'Emails' rows: emailsLayout adding: [ self addEmail ]) expand: false;
			   add: (self section: 'Phones' rows: phonesLayout adding: [ self addPhone ]) expand: false;
			   add: (self section: 'Addresses' rows: addressesLayout adding: [ self addAddress ]) expand: false;
			   add: (self section: 'Websites' rows: websitesLayout adding: [ self addWebsite ]) expand: false;
			   add: 'Notes' expand: false;
			   add: notesText height: 160;
			   add: 'Other fields' expand: false;
			   add: otherFieldsText height: 80;
			   yourself)
]

{ #category : 'accessing' }
NTContactEditorPresenter >> displayNameInput [

	^ displayNameInput
]

{ #category : 'accessing' }
NTContactEditorPresenter >> emailRows [

	^ emailRows
]

{ #category : 'accessing' }
NTContactEditorPresenter >> errorLabel [

	^ errorLabel
]

{ #category : 'accessing' }
NTContactEditorPresenter >> familyNameInput [

	^ familyNameInput
]

{ #category : 'accessing' }
NTContactEditorPresenter >> givenNameInput [

	^ givenNameInput
]

{ #category : 'accessing' }
NTContactEditorPresenter >> idButton [

	^ idButton
]

{ #category : 'initialization' }
NTContactEditorPresenter >> initialize [

	super initialize.
	"the first model: of a presenter without model only keeps it, without modelChanged: start with a nil model, so that the first contact given is shown"
	self announcingObject ifNil: [ self model: nil ]
]

{ #category : 'initialization' }
NTContactEditorPresenter >> initializePresenters [

	givenNameInput := self newTextInput placeholder: 'Given name'; yourself.
	familyNameInput := self newTextInput placeholder: 'Family name'; yourself.
	displayNameInput := self newTextInput placeholder: 'Display name, when it is not the given then the family name'; yourself.
	organisationInput := self newTextInput placeholder: 'Organisation'; yourself.
	jobTitleInput := self newTextInput placeholder: 'Job title'; yourself.
	birthdayInput := self newTextInput placeholder: 'Birthday, yyyy-mm-dd'; yourself.
	idButton := self newButton
		            label: '…';
		            action: [ self requestId ];
		            yourself.
	errorLabel := self newLabel.
	notesText := self newText placeholder: 'Notes'; yourself.
	otherFieldsText := self newText beNotEditable; yourself.
	emailRows := OrderedCollection new.
	phoneRows := OrderedCollection new.
	addressRows := OrderedCollection new.
	websiteRows := OrderedCollection new.
	emailsLayout := SpBoxLayout newTopToBottom spacing: 2; yourself.
	phonesLayout := SpBoxLayout newTopToBottom spacing: 2; yourself.
	addressesLayout := SpBoxLayout newTopToBottom spacing: 2; yourself.
	websitesLayout := SpBoxLayout newTopToBottom spacing: 2; yourself
]

{ #category : 'testing' }
NTContactEditorPresenter >> isUpdating [
	"Answer whether the form is being filled from the contact"

	^ isUpdating ifNil: [ false ]
]

{ #category : 'accessing' }
NTContactEditorPresenter >> jobTitleInput [

	^ jobTitleInput
]

{ #category : 'initialization' }
NTContactEditorPresenter >> modelChanged [

	self updatePresenter
]

{ #category : 'private' }
NTContactEditorPresenter >> newAddressRow [

	^ self newRow: NTPostalAddressRowPresenter labels: self class addressLabels
]

{ #category : 'private' }
NTContactEditorPresenter >> newEmailRow [

	^ self newRow: NTLabeledValueRowPresenter labels: self class emailLabels
]

{ #category : 'private' }
NTContactEditorPresenter >> newPhoneRow [

	^ self newRow: NTLabeledValueRowPresenter labels: self class phoneLabels
]

{ #category : 'private' }
NTContactEditorPresenter >> newRow: aRowClass labels: aCollection [
	"Answer a new row, saved when it changes, removed with its value by its remove button"

	| row |
	row := self instantiate: aRowClass.
	aCollection ifNotNil: [ row labels: aCollection ].
	row whenValueChangedDo: [ self applyChanges ].
	row whenRemoveRequestedDo: [ :each | self removeRow: each ].
	^ row
]

{ #category : 'private' }
NTContactEditorPresenter >> newWebsiteRow [

	^ self newRow: NTWebsiteRowPresenter labels: nil
]

{ #category : 'accessing' }
NTContactEditorPresenter >> notesText [

	^ notesText
]

{ #category : 'accessing' }
NTContactEditorPresenter >> organisationInput [

	^ organisationInput
]

{ #category : 'accessing' }
NTContactEditorPresenter >> otherFieldsText [

	^ otherFieldsText
]

{ #category : 'accessing' }
NTContactEditorPresenter >> phoneRows [

	^ phoneRows
]

{ #category : 'private' }
NTContactEditorPresenter >> removeRow: aRow [

	{ emailRows. phoneRows. addressRows. websiteRows } do: [ :each | each remove: aRow ifAbsent: [ nil ] ].
	{ emailsLayout. phonesLayout. addressesLayout. websitesLayout } do: [ :each |
			(each children includes: aRow) ifTrue: [ each remove: aRow ] ].
	self applyChanges
]

{ #category : 'accessing' }
NTContactEditorPresenter >> repository: aContactRepository [

	repository := aContactRepository
]

{ #category : 'id' }
NTContactEditorPresenter >> requestId [
	"Ask the id of the contact shown, starting with its current id, and change it"

	| id |
	self model ifNil: [ ^ self ].
	id := self application newRequest
		      title: 'Id of the contact';
		      label: 'Notes refer to this contact by its id. Empty gives back the id made from its name';
		      text: self model id;
		      openModal.
	id ifNotNil: [ self changeIdTo: id ]
]

{ #category : 'saving' }
NTContactEditorPresenter >> save [

	repository save: self model.
	lastWritten := NTContactWriter write: self model.
	savedBlock ifNotNil: [ savedBlock value: self model ]
]

{ #category : 'layout' }
NTContactEditorPresenter >> section: aTitle rows: aLayout adding: aBlock [
	"Answer a section: its title with an Add button, then the rows of aLayout"

	^ SpBoxLayout newTopToBottom
		  spacing: 2;
		  add: (SpBoxLayout newLeftToRight
				   add: aTitle;
				   add: (self newButton
						    icon: (self iconNamed: #add);
						    help: 'Add';
						    action: aBlock;
						    yourself)
				   width: 28;
				   yourself)
		  height: 24;
		  add: aLayout expand: false;
		  yourself
]

{ #category : 'private' }
NTContactEditorPresenter >> show: aRow in: aLayout [

	aLayout add: aRow height: aRow rowHeight
]

{ #category : 'private' }
NTContactEditorPresenter >> showRows: aCollection in: aLayout [

	aLayout removeAll.
	aCollection do: [ :each | self show: each in: aLayout ]
]

{ #category : 'private' }
NTContactEditorPresenter >> textInputs [

	^ {
		  givenNameInput.
		  familyNameInput.
		  displayNameInput.
		  organisationInput.
		  jobTitleInput.
		  birthdayInput }
]

{ #category : 'private' }
NTContactEditorPresenter >> updateFields [

	| contact |
	contact := self model.
	givenNameInput text: contact givenName.
	familyNameInput text: contact familyName.
	displayNameInput text: contact displayName.
	organisationInput text: contact organisation.
	jobTitleInput text: contact jobTitle.
	birthdayInput text: (contact birthday ifNil: [ '' ] ifNotNil: [ :date | date yyyymmdd ]).
	notesText text: contact notes.
	otherFieldsText text: (String cr join: (contact otherFields associations collect: [ :each |
				  '{1}: {2}' format: {
						  each key.
						  (STONJSON toString: each value) } ]))
]

{ #category : 'private' }
NTContactEditorPresenter >> updateIdButton [

	idButton help: ('Id, to link from notes: {1}. Click to change it' format: { self model id })
]

{ #category : 'updating' }
NTContactEditorPresenter >> updatePresenter [
	"Show the contact. Filling the fields and rows changes them: nothing is applied meanwhile"

	errorLabel label: ''.
	self model ifNil: [ ^ self ].
	isUpdating := true.
	[
		self updateFields.
		self updateIdButton.
		self updateRows ] ensure: [ isUpdating := false ].
	lastWritten := NTContactWriter write: self model
]

{ #category : 'private' }
NTContactEditorPresenter >> updateRows [

	emailRows := self model emails collect: [ :each | self newEmailRow labeledValue: each; yourself ].
	phoneRows := self model phones collect: [ :each | self newPhoneRow labeledValue: each; yourself ].
	addressRows := self model addresses collect: [ :each | self newAddressRow address: each; yourself ].
	websiteRows := self model websites collect: [ :each | self newWebsiteRow website: each; yourself ].
	self showRows: emailRows in: emailsLayout.
	self showRows: phoneRows in: phonesLayout.
	self showRows: addressRows in: addressesLayout.
	self showRows: websiteRows in: websitesLayout
]

{ #category : 'accessing' }
NTContactEditorPresenter >> websiteRows [

	^ websiteRows
]

{ #category : 'events' }
NTContactEditorPresenter >> whenContactSavedDo: aBlock [
	"aBlock is run with the contact once it is saved"

	savedBlock := aBlock
]
