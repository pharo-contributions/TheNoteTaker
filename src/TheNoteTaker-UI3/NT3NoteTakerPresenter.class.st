"
I am the note taker window: a search bar on top, the note list on the left and the editor on the right. Three small buttons at the left (notes, tasks, contacts, also Cmd+1, Cmd+2 and Cmd+3) show the notes, the tasks pane or the contacts pane; the button of the pane shown is pressed.

## Responsibility:

- I filter the list with the words of the search bar and give them to the editor to highlight.
- On Enter in the search bar I open the note having that title, or create a note with that title and the searched tags.
- With Cmd+T or the list menu 'Tags…', I open `NT3TagsPresenter` to add and remove tags of all the selected notes at once.
- Beside the search bar, the folder button opens the folder of what I show (notes or tasks) in the file browser, and the pane buttons show the tasks pane (an `NTTasksPresenter` on the task repository of the application, without its own Notes button) or the contacts pane (an `NTContactsPresenter` on the contacts repository) instead of the notes. Each pane is created on first use and kept; what is edited in the pane shown is saved before another one is shown (`leaveShownPane`).
- I save the note being edited when another note is selected, when it is hidden by a filter and when I am closed, and I refresh the list when the title, the unsaved mark or the order of a note changes.

## Collaborators:

- `NT3NoteListPresenter`: the list with its tag search bar and mode buttons.
- `NT3NoteEditorPresenter`: the editor, showing the note selected last; `NT3TextQuery`: the search.
- `NT3TagsPresenter` and `NT3TagChoice`: the tags dialog and the choice it edits.
- `NT3Application`: the notes, their saving and creation, and the task repository (`tasksRepository`).
- `NTTasksPresenter`: the tasks pane.

## Public API and Key Messages

- `searchText` / `searchText:`, `clearSearch` (Escape), `openOrCreateNote` (Enter).
- `focusSearch` (Cmd+F anywhere), `focusList` (Down in the search bar); Enter in the list goes to the editor.
- `editTagsOfSelectedNotes` (Cmd+T), `tagChoiceForSelectedNotes`, `applyTagChoice:`, `tagsAction`.
- `noteList`, `editor`, `searchInput`, `folderButton`, `tasksPane`, `contactsPane`.
- `showNotes`, `showTasks`, `showContacts`, `isShowingNotes`, `isShowingTasks`, `isShowingContacts`, `openFolder`.

```
NT3NoteTakerPresenter example open
```

## Internal Representation

- `searchInput`: an `SpSearchInputFieldPresenter`; `noteList`, `editor`: the notes list and editor, laid out in `notesPane`.
- `folderButton`: the button beside the search bar; `notesPaneButton`, `tasksPaneButton`, `contactsPaneButton`: the toggle buttons of the panes.
- `tasksPane`: the `NTTasksPresenter`, nil until the tasks are first shown.
- Tab goes through the pane shown (`presentersInFocusOrder`): the search bar, then the notes list, tag bar and editor, or the tasks pane.
- `contentLayout`: the box below the search bar, holding `notesPane` or `tasksPane`. The notes are wrapped in the presenter `notesPane` because a box can show again a presenter taken out of it, not a layout.
- `tagsAction`: the `SpAction` of the list (context menu and Cmd+T), enabled when notes are selected.
- `listedState`: the title and unsaved mark of the edited note as the list shows them, to refresh it only when they change.

The search row (search bar and folder button) belongs to `notesPane`: when another pane is shown instead, the row goes with the notes; the tasks and contacts panes have their own search bar.
"
Class {
	#name : 'NT3NoteTakerPresenter',
	#superclass : 'SpPresenter',
	#instVars : [
		'searchInput',
		'noteList',
		'editor',
		'listedState',
		'tagsAction',
		'folderButton',
		'tasksPane',
		'notesPane',
		'contentLayout',
		'notesPaneButton',
		'tasksPaneButton',
		'contactsPaneButton',
		'contactsPane',
		'isUpdatingButtons'
	],
	#category : 'TheNoteTaker-UI3',
	#package : 'TheNoteTaker-UI3'
}

{ #category : 'examples' }
NT3NoteTakerPresenter class >> example [
	"A note taker on the sample notes, kept in memory"

	<sampleInstance>
	^ self newApplication: NT3Application example
]

{ #category : 'examples' }
NT3NoteTakerPresenter class >> scriptOpen [
	"Open the note taker on the sample notes, kept in memory"

	<example>
	^ self example open
]

{ #category : 'tags' }
NT3NoteTakerPresenter >> applyTagChoice: aTagChoice [
	"Add and remove the tags of the notes of aTagChoice and save them; the list and the editor show the new tags"

	self application tagNotes: aTagChoice notes adding: aTagChoice addedTagNames removing: aTagChoice removedTagNames
]

{ #category : 'search' }
NT3NoteTakerPresenter >> clearSearch [

	self searchText: ''
]

{ #category : 'initialization' }
NT3NoteTakerPresenter >> connectApplication [
	"Follow the application until the window is closed (windowClosed)"

	self application
		whenNoteSavedDo: [ :note | self noteSaved: note ];
		whenNotesFolderChangedDo: [ self updateSearch ]
]

{ #category : 'initialization' }
NT3NoteTakerPresenter >> connectEditor [

	editor
		whenNoteEditedDo: [ :note | self noteEdited: note ];
		whenTaskLinkOpenedDo: [ :task | self showTaskList: task ];
		whenContactLinkOpenedDo: [ :contact | self showContact: contact ]
]

{ #category : 'initialization' }
NT3NoteTakerPresenter >> connectFocus [
	"Cmd+F goes back to the search bar from anywhere; Cmd+S saves the edited notes from the list and the tag bar too (the editor saves on Cmd+S itself); Tab goes from the search bar to the list, the tag bar and the editor"

	noteList
		addShortcut: $f actionModifier do: [ self focusSearch ];
		addShortcut: $s actionModifier do: [ self saveNotes ].
	editor addShortcut: $f actionModifier do: [ self focusSearch ].
	self focusOrder
		removeAll;
		add: searchInput;
		add: noteList;
		add: editor
]

{ #category : 'initialization' }
NT3NoteTakerPresenter >> connectNoteList [

	noteList whenNoteSelectedDo: [ :note | self noteSelected: note ].
	"deferred, so that the key press that activated the row is not typed into the editor"
	noteList whenNoteActivatedDo: [ self defer: [ editor takeKeyboardFocus ] ].
	noteList addNotesAction: tagsAction
]

{ #category : 'initialization' }
NT3NoteTakerPresenter >> connectPresenters [

	self
		connectSearch;
		connectNoteList;
		connectEditor;
		connectApplication;
		connectFocus
]

{ #category : 'initialization' }
NT3NoteTakerPresenter >> connectSearch [

	searchInput
		whenTextChangedDo: [ self updateSearch ];
		whenSubmitDo: [ :text | self openOrCreateNote ].
	self
		on: searchInput key: KeyboardKey escape asKeyCombination do: [ self clearSearch ];
		on: searchInput key: KeyboardKey down asKeyCombination do: [ self focusList ];
		on: searchInput key: $g actionModifier do: [ editor selectNextMatch ];
		on: searchInput key: $g shift actionModifier do: [ editor selectPreviousMatch ]
]

{ #category : 'accessing' }
NT3NoteTakerPresenter >> contactsPane [

	^ contactsPane
]

{ #category : 'accessing' }
NT3NoteTakerPresenter >> contactsPaneButton [

	^ contactsPaneButton
]

{ #category : 'actions' }
NT3NoteTakerPresenter >> createNoteTitled: aString [
	"Create the note, show all the notes again and put the cursor on the line after the title"

	| note |
	note := self application newNoteTitled: aString tagNames: noteList tagQuery searchedTagNames.
	self clearSearch.
	noteList selectNote: note.
	editor focusEndOfText
]

{ #category : 'layout' }
NT3NoteTakerPresenter >> defaultLayout [

	^ SpBoxLayout newLeftToRight
		  spacing: 4;
		  add: (SpBoxLayout newTopToBottom
				   spacing: 4;
				   add: notesPaneButton height: 28;
				   add: tasksPaneButton height: 28;
				   add: contactsPaneButton height: 28;
				   yourself)
		  width: 28;
		  add: contentLayout;
		  yourself
]

{ #category : 'tags' }
NT3NoteTakerPresenter >> editTagsOfSelectedNotes [
	"Open the dialog to check and uncheck the tags of the selected notes; Apply changes the notes"

	| choice |
	noteList selectedNotes ifEmpty: [ ^ self ].
	choice := self tagChoiceForSelectedNotes.
	(self application instantiate: NT3TagsPresenter on: choice) openDialog okAction: [ self applyTagChoice: choice ]
]

{ #category : 'accessing' }
NT3NoteTakerPresenter >> editor [

	^ editor
]

{ #category : 'focus' }
NT3NoteTakerPresenter >> focusList [

	noteList
		selectFirstNote;
		takeKeyboardFocus
]

{ #category : 'focus' }
NT3NoteTakerPresenter >> focusSearch [

	searchInput
		takeKeyboardFocus;
		selectAll
]

{ #category : 'accessing' }
NT3NoteTakerPresenter >> folderButton [

	^ folderButton
]

{ #category : 'initialization' }
NT3NoteTakerPresenter >> initializePaneButtons [
	"Three small buttons at the top left go to the notes, the tasks and the contacts, as Cmd+1, Cmd+2 and Cmd+3 do; the button of the pane shown is pressed"

	notesPaneButton := self paneButtonIcon: #page help: 'Notes (Cmd+1)' action: [ self showNotes ].
	tasksPaneButton := self paneButtonIcon: #checkedBox help: 'Tasks (Cmd+2)' action: [ self showTasks ].
	contactsPaneButton := self paneButtonIcon: #user help: 'Contacts (Cmd+3)' action: [ self showContacts ].
	{
		$1 -> [ self showNotes ].
		$2 -> [ self showTasks ].
		$3 -> [ self showContacts ] } do: [ :each |
			self addShortcutWith: [ :action |
					action
						shortcutKey: each key actionModifier;
						action: each value ] ]
]

{ #category : 'initialization' }
NT3NoteTakerPresenter >> initializePresenters [

	searchInput := self newSearchInput
		               placeholder: 'Search, or Enter to create a note';
		               yourself.
	folderButton := self newButton
		                icon: (self iconNamed: #open);
		                action: [ self openFolder ];
		                yourself.
	self initializePaneButtons.
	noteList := self instantiate: NT3NoteListPresenter.
	editor := self instantiate: NT3NoteEditorPresenter.
	notesPane := self newPresenter
		             layout: self notesLayout;
		             yourself.
	"kept, to show another pane instead of the notes"
	contentLayout := SpBoxLayout newTopToBottom
		                 add: notesPane;
		                 yourself.
	tagsAction := self newTagsAction
]

{ #category : 'initialization' }
NT3NoteTakerPresenter >> initializeWindow: aWindowPresenter [

	super initializeWindow: aWindowPresenter.
	aWindowPresenter
		title: 'Notes';
		initialExtent: 1000 @ 650;
		whenOpenedDo: [ self focusSearch ];
		whenClosedDo: [ self windowClosed ]
]

{ #category : 'panes' }
NT3NoteTakerPresenter >> isShowingContacts [
	"Answer whether the window shows the contacts pane instead of the notes"

	^ contactsPane isNotNil and: [ contentLayout isNotNil and: [ contentLayout children includes: contactsPane ] ]
]

{ #category : 'panes' }
NT3NoteTakerPresenter >> isShowingNotes [

	^ contentLayout isNil or: [ contentLayout children includes: notesPane ]
]

{ #category : 'testing' }
NT3NoteTakerPresenter >> isShowingTasks [
	"Answer whether the window shows the tasks pane instead of the notes"

	^ tasksPane isNotNil and: [ contentLayout isNotNil and: [ contentLayout children includes: tasksPane ] ]
]

{ #category : 'testing' }
NT3NoteTakerPresenter >> isUpdatingButtons [
	"Answer whether the pane buttons are being set to the pane shown"

	^ isUpdatingButtons ifNil: [ false ]
]

{ #category : 'panes' }
NT3NoteTakerPresenter >> leaveShownPane [
	"Save what is edited in the pane shown before another one is shown. Answer false when the pane must stay: the text of the tasks pane cannot be read, it shows the error"

	self isShowingTasks ifTrue: [ ^ tasksPane applyPendingText ].
	self isShowingContacts ifTrue: [ contactsPane applyChanges ].
	self isShowingNotes ifTrue: [ self application saveAll ].
	^ true
]

{ #category : 'private' }
NT3NoteTakerPresenter >> listedStateOf: aNote [
	"Answer what the list shows of aNote that editing can change"

	^ aNote ifNotNil: [ { aNote displayTitle. self application isUnsaved: aNote } ]
]

{ #category : 'initialization' }
NT3NoteTakerPresenter >> newTagsAction [

	^ SpAction new
		  name: 'Tags…';
		  description: 'Add or remove tags of the selected notes';
		  shortcutKey: $t actionModifier;
		  action: [ self editTagsOfSelectedNotes ];
		  actionEnabled: [ noteList selectedNotes isNotEmpty ];
		  yourself
]

{ #category : 'events' }
NT3NoteTakerPresenter >> noteEdited: aNote [
	"Refresh the list only when what it shows of the note changed: its title or its unsaved bullet"

	| state |
	state := self listedStateOf: aNote.
	state = listedState ifTrue: [ ^ self ].
	listedState := state.
	noteList refresh
]

{ #category : 'accessing' }
NT3NoteTakerPresenter >> noteList [

	^ noteList
]

{ #category : 'events' }
NT3NoteTakerPresenter >> noteSaved: aNote [

	listedState := self listedStateOf: editor note.
	noteList refresh.
	editor updateInfo
]

{ #category : 'events' }
NT3NoteTakerPresenter >> noteSelected: aNote [
	"Save the note being edited before showing aNote (nil when no note is selected)"

	editor note ifNotNil: [ :previous | self application saveNote: previous ].
	editor note: aNote.
	listedState := self listedStateOf: aNote
]

{ #category : 'layout' }
NT3NoteTakerPresenter >> notesLayout [
	"The notes pane holds the search row: the tasks and contacts panes, shown instead, have their own search"

	^ SpBoxLayout newTopToBottom
		  spacing: 4;
		  add: (SpBoxLayout newLeftToRight
				   spacing: 4;
				   add: searchInput;
				   add: folderButton withConstraints: [ :constraints |
						   constraints
							   expand: false;
							   width: 28 ];
				   yourself)
		  expand: false;
		  add: (SpPanedLayout newLeftToRight
				   positionOfSlider: 30 percent;
				   add: noteList;
				   add: editor;
				   yourself);
		  yourself
]

{ #category : 'accessing' }
NT3NoteTakerPresenter >> notesPane [

	^ notesPane
]

{ #category : 'accessing' }
NT3NoteTakerPresenter >> notesPaneButton [

	^ notesPaneButton
]

{ #category : 'private' }
NT3NoteTakerPresenter >> on: aPresenter key: aKeyCombination do: aBlock [

	aPresenter addShortcutWith: [ :action |
		action
			shortcutKey: aKeyCombination;
			action: aBlock ]
]

{ #category : 'actions' }
NT3NoteTakerPresenter >> openFolder [
	"Open the folder of what the window shows, the notes or the tasks, in the file browser of the operating system"

	self isShowingTasks
		ifTrue: [ self application openTasksFolderInOSFileBrowser ]
		ifFalse: [ self application openNotesFolderInOSFileBrowser ]
]

{ #category : 'actions' }
NT3NoteTakerPresenter >> openOrCreateNote [
	"Select the note whose title is the searched text, or create a note with that title and the searched tags"

	| title note |
	title := self searchText trimBoth.
	title ifEmpty: [ ^ self ].
	note := self application container notes
		        detect: [ :each | each displayTitle asLowercase = title asLowercase ]
		        ifNone: [ ^ self createNoteTitled: title ].
	noteList selectNote: note.
	editor takeKeyboardFocus
]

{ #category : 'initialization' }
NT3NoteTakerPresenter >> paneButtonIcon: anIconName help: aString action: aBlock [
	"Answer a toggle button running aBlock when it is pressed. Pressing the button of the pane shown keeps it pressed: the button is pressed again after the event, as a state set while its change is announced does not stay"

	^ self newToggleButton
		  icon: (self iconNamed: anIconName);
		  help: aString;
		  whenChangedDo: [ :pressed |
			  self isUpdatingButtons ifFalse: [
					  pressed
						  ifTrue: [ aBlock value ]
						  ifFalse: [ self defer: [ self updateButtons ] ] ] ];
		  yourself
]

{ #category : 'private' }
NT3NoteTakerPresenter >> presentersInFocusOrder [
	"Tab goes through the pane shown: the notes (search bar, list, tag bar, editor) or the tasks"

	self isShowingTasks ifTrue: [ ^ { tasksPane } ].
	^ super presentersInFocusOrder
]

{ #category : 'actions' }
NT3NoteTakerPresenter >> saveNotes [
	"Save the edited notes at once (Cmd+S in the list of notes and its tag bar, as in the editor). The application announces each note saved, which shows it as saved"

	self application saveAll
]

{ #category : 'accessing' }
NT3NoteTakerPresenter >> searchInput [

	^ searchInput
]

{ #category : 'search' }
NT3NoteTakerPresenter >> searchText [

	^ searchInput text
]

{ #category : 'search' }
NT3NoteTakerPresenter >> searchText: aString [

	searchInput text: aString
]

{ #category : 'panes' }
NT3NoteTakerPresenter >> showContact: aContact [
	"Show aContact in the contacts pane: a link of a note was opened"

	self showContacts.
	self isShowingContacts ifFalse: [ ^ self ].
	contactsPane selectContact: aContact
]

{ #category : 'panes' }
NT3NoteTakerPresenter >> showContacts [
	"Show the contacts pane, creating it on first use, once what is edited in the pane shown is saved"

	self isShowingContacts ifTrue: [ ^ self updateButtons ].
	self leaveShownPane ifFalse: [ ^ self updateButtons ].
	contactsPane ifNil: [ contactsPane := self instantiate: NTContactsPresenter on: self application contactsRepository ].
	self showPane: contactsPane
]

{ #category : 'actions' }
NT3NoteTakerPresenter >> showNotes [
	"Show the notes list and editor, once what is edited in the pane shown is saved"

	self isShowingNotes ifTrue: [ ^ self updateButtons ].
	self leaveShownPane ifFalse: [ ^ self updateButtons ].
	self showPane: notesPane
]

{ #category : 'private' }
NT3NoteTakerPresenter >> showPane: aPresenter [
	"Show aPresenter, the notes or the tasks pane, below the search bar.
	The panes are presenters: a box can show again a presenter taken out of it, not a layout"

	contentLayout
		removeAll;
		add: aPresenter.
	self updateButtons
]

{ #category : 'actions' }
NT3NoteTakerPresenter >> showTaskList: aTask [
	"Show aTask in the tasks pane: a link of a note was opened"

	self showTasks.
	self isShowingTasks ifFalse: [ ^ self ].
	tasksPane showTaskList: aTask
]

{ #category : 'actions' }
NT3NoteTakerPresenter >> showTasks [
	"Show the tasks pane, creating it on first use, once what is edited in the pane shown is saved"

	self isShowingTasks ifTrue: [ ^ self updateButtons ].
	self leaveShownPane ifFalse: [ ^ self updateButtons ].
	tasksPane ifNil: [
			tasksPane := self instantiate: NTTasksPresenter on: self application tasksRepository.
			tasksPane removeNotesButton.
			tasksPane whenContactRequestedDo: [ :contact | self showContact: contact ] ].
	self showPane: tasksPane
]

{ #category : 'tags' }
NT3NoteTakerPresenter >> tagChoiceForSelectedNotes [
	"Answer the choice of tags for the selected notes, offering the tags of all the notes"

	^ NT3TagChoice notes: noteList selectedNotes tagNames: self application tagNames
]

{ #category : 'accessing' }
NT3NoteTakerPresenter >> tagsAction [

	^ tagsAction
]

{ #category : 'accessing' }
NT3NoteTakerPresenter >> tasksPane [

	^ tasksPane
]

{ #category : 'accessing' }
NT3NoteTakerPresenter >> tasksPaneButton [

	^ tasksPaneButton
]

{ #category : 'search' }
NT3NoteTakerPresenter >> textQuery [

	^ NT3TextQuery text: self searchText
]

{ #category : 'private' }
NT3NoteTakerPresenter >> updateButtons [
	"The button of the pane shown is pressed; the folder button opens the folder of what is shown"

	isUpdatingButtons := true.
	[
		notesPaneButton state: self isShowingNotes.
		tasksPaneButton state: self isShowingTasks.
		contactsPaneButton state: self isShowingContacts ] ensure: [ isUpdatingButtons := false ].
	folderButton help: (self isShowingTasks
			 ifTrue: [ 'Open the tasks folder in the file browser' ]
			 ifFalse: [ 'Open the notes folder in the file browser' ])
]

{ #category : 'initialization' }
NT3NoteTakerPresenter >> updatePresenter [

	self updateButtons.
	self updateSearch
]

{ #category : 'search' }
NT3NoteTakerPresenter >> updateSearch [
	"List the notes matching the text search and highlight its words in the editor"

	| query |
	query := self textQuery.
	editor textQuery: query.
	noteList notes: (self application container notes select: [ :each | query matches: each ])
]

{ #category : 'events' }
NT3NoteTakerPresenter >> windowClosed [
	"Save the edited notes, and the pending Text edit of the tasks pane when its text can be read, then stop following the application, which may outlive the window"

	self application saveAll.
	tasksPane ifNotNil: [ tasksPane applyPendingText ].
	self application unsubscribe: self
]
