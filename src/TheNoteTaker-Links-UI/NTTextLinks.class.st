"
I handle the links (`NTLink`) of a text presenter: I underline them, open them on Cmd+click or from the menu, propose what to link to when the ( of a link is typed, and insert links. The note editor and the text of a task list share me.

## Examples

```
NTTextLinks instanceWithoutRepositories
```

## Design Rationale

- The links ask me what they need (`taskWithId:`, `contactWithId:`, `openTaskLink:`, `openContactLink:`, `openWaitingLink:`, `newTaskLinkChooser`, `newContactLinkChooser`): adding a kind of link adds methods here, not tests on classes.
- The repositories are given as blocks (`tasksRepository:`, `contactsRepository:`), read each time: the notes folder, and its repositories, can change. A kind of link whose repository is nil, such as contacts for the tasks shown on their own, is plain text.
- A link to something missing is underlined in orange and says so. Cmd+click on a missing contact offers to create it (`NTContactRepository>>#newContactWithId:`); on a missing task list it says so.
- Cmd+click: the text area gives it to its menu, unless a text action under the click takes it, so each link carries one (`decorate`).

## Usage

1. My owner creates me on its text presenter (`NTTextLinks class>>#on:`), gives me the repositories and the blocks run when a task list or a contact is opened (`whenTaskOpenedDo:`, `whenContactOpenedDo:`), then sends me `install`.
2. When the text changes, it sends me `textChangedFrom:to:`, removes the decorations of the text and sends me `decorate`.
3. `whenLinkTargetCreatedDo:` tells it to decorate again once a missing contact was created.

`NT3NoteEditorPresenter` and `NTTaskEditorPresenter` keep one of me each.
"
Class {
	#name : 'NTTextLinks',
	#superclass : 'Object',
	#instVars : [
		'textPresenter',
		'tasksRepositoryBlock',
		'contactsRepositoryBlock',
		'taskOpenedBlock',
		'contactOpenedBlock',
		'changedBlock'
	],
	#category : 'TheNoteTaker-Links-UI',
	#package : 'TheNoteTaker-Links-UI'
}

{ #category : 'instances' }
NTTextLinks class >> instanceWithoutRepositories [
	"The links of a text with no repository: its links are plain text"

	<sampleInstance>
	^ self on: (SpTextPresenter new
			   text: 'Ask @contact(marcus-denker) about @task(release)';
			   yourself)
]

{ #category : 'instance creation' }
NTTextLinks class >> on: aTextPresenter [

	^ self new
		  setTextPresenter: aTextPresenter;
		  yourself
]

{ #category : 'accessing' }
NTTextLinks >> application [

	^ textPresenter application
]

{ #category : 'decorating' }
NTTextLinks >> clickActionFor: aLink [
	"A Cmd+click on the link opens it. The text area looks at the actions of the text before using Cmd+click for its menu: a plain click still places the cursor"

	^ TextAction new
		  actOnClickBlock: [ :attribute :event |
				  (event commandKeyPressed or: [ event controlKeyPressed ])
					  ifTrue: [
							  self application defer: [ self openLink: aLink ].
							  true ]
					  ifFalse: [ false ] ];
		  yourself
]

{ #category : 'completion' }
NTTextLinks >> completeLink: aLinkClass with: anItem [
	"The cursor is after the prefix of a link and the id being typed: replace that id with the one of anItem and close the link"

	| position partial |
	position := textPresenter cursorPositionIndex.
	partial := (aLinkClass partialIdBefore: position in: textPresenter text asString) ifNil: [ ^ self insertLink: aLinkClass to: anItem ].
	self insertText: anItem id , ')' replacingFrom: position - partial size to: position - 1
]

{ #category : 'finding' }
NTTextLinks >> contactWithId: aString [

	^ self contactsRepository ifNotNil: [ :repository | repository contactWithId: aString ]
]

{ #category : 'accessing' }
NTTextLinks >> contactsRepository [

	^ contactsRepositoryBlock value
]

{ #category : 'accessing' }
NTTextLinks >> contactsRepository: aBlock [
	"aBlock answers the address book the @contact(id) and @waitingOthers(id) links refer to"

	contactsRepositoryBlock := aBlock
]

{ #category : 'decorating' }
NTTextLinks >> decorate [
	"Underline the links of the text and make them answer Cmd+click. The caller has removed the decorations of the text before"

	| shown |
	shown := self shownLinks.
	shown do: [ :each | textPresenter addTextSegmentDecoration: each value ].
	textPresenter withAdapterDo: [ :textAdapter |
			| text |
			text := textAdapter widget textArea text.
			text removeAttributesThat: [ :each | each class == TextAction ] replaceAttributesThat: [ :each | false ] by: [ :each | each ].
			shown do: [ :each | text addAttribute: (self clickActionFor: each key) from: each key interval first to: each key interval last ] ]
]

{ #category : 'decorating' }
NTTextLinks >> decorationFor: aLink [
	"Answer the underline of aLink: light blue, or orange when what it links to is missing. A link without repository (no address book) or without help (a @waitingOthers name that is no contact) is plain text: answer nil"

	| target help |
	(aLink class repositoryIn: self) ifNil: [ ^ nil ].
	target := aLink targetIn: self.
	help := (aLink helpFor: target) ifNil: [ ^ nil ].
	^ SpTextPresenterDecorator new
		  underline: true;
		  underlineColor: (target ifNil: [ Color orange ] ifNotNil: [ Color lightBlue ]);
		  title: help;
		  interval: (aLink interval first to: aLink interval last + 1);
		  yourself
]

{ #category : 'completion' }
NTTextLinks >> displayStringOfContact: aContact [

	^ aContact organisation
		  ifEmpty: [ aContact name ]
		  ifNotEmpty: [ :organisation | '{1}   {2}' format: { aContact name. organisation } ]
]

{ #category : 'completion' }
NTTextLinks >> displayStringOfTask: aTask [

	| project status |
	project := aTask project ifNil: [ '' ] ifNotNil: [ :name | '   ' , name ].
	status := aTask isOpen ifTrue: [ '' ] ifFalse: [ '   [{1}]' format: { aTask status } ].
	^ (aTask id = aTask title
		   ifTrue: [ aTask title ]
		   ifFalse: [ '{1}  ({2})' format: { aTask title. aTask id } ]) , project , status
]

{ #category : 'completion' }
NTTextLinks >> insertLink: aLinkClass to: anItem [
	"Insert a link to anItem at the cursor"

	| position |
	position := textPresenter cursorPositionIndex ifNil: [ textPresenter text size + 1 ].
	self insertText: (aLinkClass writeId: anItem id) replacingFrom: position to: position - 1
]

{ #category : 'completion' }
NTTextLinks >> insertText: aString replacingFrom: start to: stop [
	"Replace the characters start to stop of the text (none when stop < start) with aString, as an edit of the user, and put the cursor after it"

	| text |
	text := textPresenter text asString.
	textPresenter text: (text copyReplaceFrom: start to: stop with: aString).
	textPresenter cursorPositionIndex: start + aString size
]

{ #category : 'initialization' }
NTTextLinks >> install [
	"Add the link items to the menu of the text, and open the link under the cursor on Cmd+click (the click has put the cursor in it)"

	textPresenter addActionGroup: self linkActions.
	textPresenter eventHandler whenMouseUpDo: [ :event |
		(event commandKeyPressed or: [ event controlKeyPressed ]) ifTrue: [
			self application defer: [ self openLinkAtCursor ] ] ]
]

{ #category : 'menu' }
NTTextLinks >> linkActions [
	"The items of the menu of the text about links"

	^ SpActionGroup new
		  beDisplayedAsGroup;
		  add: (SpAction new
				   name: 'Link to task list…';
				   description: 'Insert @task(id) at the cursor, choosing the task list';
				   action: [ self requestLink: NTTaskLink ];
				   actionEnabled: [ self tasksRepository isNotNil ];
				   yourself);
		  add: (SpAction new
				   name: 'Link to contact…';
				   description: 'Insert @contact(id) at the cursor, choosing the contact';
				   action: [ self requestLink: NTContactLink ];
				   actionEnabled: [ self contactsRepository isNotNil ];
				   yourself);
		  add: (SpAction new
				   name: 'Open link';
				   description: 'Open the task list or the contact of the link under the cursor (Cmd+click)';
				   action: [ self openLinkAtCursor ];
				   actionEnabled: [ self linkAtCursor isNotNil ];
				   yourself);
		  yourself
]

{ #category : 'finding' }
NTTextLinks >> linkAtCursor [
	"Answer the link of any kind under the cursor, or nil"

	| position |
	position := textPresenter cursorPositionIndex ifNil: [ ^ nil ].
	^ NTLink anyIn: textPresenter text asString at: position
]

{ #category : 'completion' }
NTTextLinks >> linkKindJustTyped: newContents after: oldContents [
	"Answer the class of the link whose ( the edit from oldContents to newContents typed, or nil.
	The typed position is found by comparing the texts: the text area announces the change before it moves its cursor"

	| index |
	newContents size = (oldContents size + 1) ifFalse: [ ^ nil ].
	index := (1 to: oldContents size) detect: [ :i | (oldContents at: i) ~= (newContents at: i) ] ifNone: [ newContents size ].
	(newContents at: index) = $( ifFalse: [ ^ nil ].
	^ NTLink kindTypedBefore: index + 1 in: newContents
]

{ #category : 'completion' }
NTTextLinks >> moveSelectionOf: aList by: anInteger [

	aList items ifEmpty: [ ^ self ].
	aList selectIndex: ((aList selection selectedIndex + anInteger max: 1) min: aList items size)
]

{ #category : 'completion' }
NTTextLinks >> newContactLinkChooser [
	"Answer a filtering list of the contacts. The filter matches the shown string: name and organisation"

	^ self
		  newFilteringListOf: self contactsRepository contacts asArray
		  display: [ :contact | self displayStringOfContact: contact ]
		  placeholder: 'Filter the contacts'
]

{ #category : 'completion' }
NTTextLinks >> newFilteringListOf: items display: aBlock placeholder: aString [
	"Answer a Spec filtering list of items, matching any part of the shown string, ignoring case; Up and Down in the filter move the selection, which starts on the first item"

	| chooser list |
	chooser := SpFilteringListPresenter newApplication: self application.
	list := chooser listPresenter.
	chooser
		display: aBlock;
		items: items.
	chooser filterInputPresenter
		placeholder: aString;
		whenTextChangedDo: [ list items ifNotEmpty: [ list selectIndex: 1 ] ];
		addShortcutWith: [ :action |
				action
					shortcutKey: KeyboardKey down asKeyCombination;
					action: [ self moveSelectionOf: list by: 1 ] ];
		addShortcutWith: [ :action |
				action
					shortcutKey: KeyboardKey up asKeyCombination;
					action: [ self moveSelectionOf: list by: -1 ] ].
	list items ifNotEmpty: [ list selectIndex: 1 ].
	^ chooser
]

{ #category : 'completion' }
NTTextLinks >> newLinkChooserFor: aLinkClass [

	^ aLinkClass chooserIn: self
]

{ #category : 'completion' }
NTTextLinks >> newTaskLinkChooser [
	"Answer a filtering list of the task lists: open ones first, then by title. The filter matches the shown string: title, id and project"

	^ self
		  newFilteringListOf: (self tasksRepository tasks asArray sort: [ :a :b |
					   a isOpen = b isOpen
						   ifTrue: [ a title asLowercase <= b title asLowercase ]
						   ifFalse: [ a isOpen ] ])
		  display: [ :task | self displayStringOfTask: task ]
		  placeholder: 'Filter the task lists'
]

{ #category : 'completion' }
NTTextLinks >> openChooser: aChooser title: aString then: aBlock [
	"Open aChooser, a filtering list, as a dialog: Enter in the filter, a double click or Ok give the selected item to aBlock and close the dialog"

	| dialog |
	dialog := aChooser asDialogWindow
		          title: aString;
		          initialExtent: 400 @ 320;
		          okAction: [ :window |
				          window close.
				          aChooser selectedItem ifNotNil: [ :item | aBlock value: item ] ];
		          whenOpenedDo: [ aChooser filterInputPresenter takeKeyboardFocus ];
		          yourself.
	aChooser filterInputPresenter whenSubmitDo: [ :text | dialog triggerOkAction ].
	aChooser whenActivatedDo: [ :selection | dialog triggerOkAction ].
	dialog open
]

{ #category : 'opening' }
NTTextLinks >> openContactLink: aContactLink [
	"Give the contact of aContactLink to the block of whenContactOpenedDo:. When no contact has its id, offer to create it"

	| contact |
	contact := self contactWithId: aContactLink id.
	contact ifNil: [
			(self application newConfirm
				 title: 'Missing contact';
				 label: ('No contact has the id {1}. Create it?' format: { aContactLink id printString });
				 openModal) ifFalse: [ ^ self ].
			contact := self contactsRepository newContactWithId: aContactLink id.
			changedBlock value ].
	contactOpenedBlock value: contact
]

{ #category : 'opening' }
NTTextLinks >> openLink: aLink [
	"Open aLink; a link without repository is plain text"

	(aLink class repositoryIn: self) ifNil: [ ^ self ].
	aLink openIn: self
]

{ #category : 'opening' }
NTTextLinks >> openLinkAtCursor [

	self linkAtCursor ifNotNil: [ :link | self openLink: link ]
]

{ #category : 'opening' }
NTTextLinks >> openTaskLink: aTaskLink [
	"Give the task list of aTaskLink to the block of whenTaskOpenedDo:; say so when no task list has its id"

	| task |
	task := (self taskWithId: aTaskLink id) ifNil: [
			^ self application newInform
				  title: 'Missing task list';
				  label: ('No task list has the id {1}' format: { aTaskLink id printString });
				  openModal ].
	taskOpenedBlock value: task
]

{ #category : 'opening' }
NTTextLinks >> openWaitingLink: aWaitingLink [
	"Open the contact the task is waiting for; a name that is no contact is plain text: nothing is opened nor created"

	(self contactWithId: aWaitingLink id) ifNotNil: [ :contact | contactOpenedBlock value: contact ]
]

{ #category : 'completion' }
NTTextLinks >> requestLink: aLinkClass [
	"Choose what to link to and insert the link at the cursor (menu Link to task list…, Link to contact…)"

	self
		openChooser: (self newLinkChooserFor: aLinkClass)
		title: aLinkClass chooserTitle
		then: [ :item | self insertLink: aLinkClass to: item ]
]

{ #category : 'completion' }
NTTextLinks >> requestLinkCompletion: aLinkClass [
	"The ( of a link was just typed: choose what to complete the link with"

	self
		openChooser: (self newLinkChooserFor: aLinkClass)
		title: aLinkClass chooserTitle
		then: [ :item | self completeLink: aLinkClass with: item ]
]

{ #category : 'initialization' }
NTTextLinks >> setTextPresenter: aTextPresenter [

	textPresenter := aTextPresenter.
	tasksRepositoryBlock := [ nil ].
	contactsRepositoryBlock := [ nil ].
	taskOpenedBlock := [ :task |  ].
	contactOpenedBlock := [ :contact |  ].
	changedBlock := [  ]
]

{ #category : 'decorating' }
NTTextLinks >> shownLinks [
	"Answer the links of the text that are underlined, with their underline"

	^ (NTLink allKindsIn: textPresenter text asString) collect: [ :each | each -> (self decorationFor: each) ] thenSelect: [ :each | each value isNotNil ]
]

{ #category : 'finding' }
NTTextLinks >> taskWithId: aString [

	^ self tasksRepository ifNotNil: [ :repository | repository taskWithId: aString ]
]

{ #category : 'accessing' }
NTTextLinks >> tasksRepository [

	^ tasksRepositoryBlock value
]

{ #category : 'accessing' }
NTTextLinks >> tasksRepository: aBlock [
	"aBlock answers the task lists the @task(id) links refer to"

	tasksRepositoryBlock := aBlock
]

{ #category : 'completion' }
NTTextLinks >> textChangedFrom: oldContents to: newContents [
	"Typing the ( of a link proposes what to link to, when there is something to link to"

	(self linkKindJustTyped: newContents after: oldContents) ifNotNil: [ :kind |
		(kind repositoryIn: self) ifNotNil: [ self application defer: [ self requestLinkCompletion: kind ] ] ]
]

{ #category : 'events' }
NTTextLinks >> whenContactOpenedDo: aBlock [
	"aBlock gets the contact of a link opened"

	contactOpenedBlock := aBlock
]

{ #category : 'events' }
NTTextLinks >> whenLinkTargetCreatedDo: aBlock [
	"aBlock is run when opening a link created what it links to: the links are to be shown again"

	changedBlock := aBlock
]

{ #category : 'events' }
NTTextLinks >> whenTaskOpenedDo: aBlock [
	"aBlock gets the task list of a link opened"

	taskOpenedBlock := aBlock
]
