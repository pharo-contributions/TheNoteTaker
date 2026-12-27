"
I test `NT3NoteTakerPresenter` without opening it: the text search, the selection, saving and creating notes.

## Responsibility:

- Check the filtering by words, combined with the tag filter, and the highlighting in the editor.
- Check that the edited note is saved when another note is selected, when it is hidden and when the window closes.
- Check that Enter opens the note with that title or creates one with the searched tags.

## Collaborators:

- `NT3NoteTakerPresenter`, `NT3DeferringTestApplication` (in-memory notes folder, manual timer).

## Public API and Key Messages

- `testSearchFiltersTheList`, `testEnterCreatesANoteWithTheSearchedTags`, `testHiddenNoteComesBackWhenTheSearchIsCleared`, …
"
Class {
	#name : 'NT3NoteTakerPresenterTest',
	#superclass : 'TestCase',
	#instVars : [
		'application',
		'presenter',
		'specNote',
		'groceries',
		'old'
	],
	#category : 'TheNoteTaker-UI3-Tests',
	#package : 'TheNoteTaker-UI3-Tests'
}

{ #category : 'helpers' }
NT3NoteTakerPresenterTest >> does: aPresenter haveShortcut: aKeyCombination [

	^ aPresenter actions allCommands anySatisfy: [ :each | each hasShortcutKey and: [ each shortcutKey = aKeyCombination ] ]
]

{ #category : 'helpers' }
NT3NoteTakerPresenterTest >> listedNotes [

	^ presenter noteList entries select: [ :each | each isNote ]
]

{ #category : 'helpers' }
NT3NoteTakerPresenterTest >> noteWith: lines tagNames: tagNames daysAgo: days [

	| note |
	note := application newNoteTitled: lines first tagNames: tagNames.
	note
		contents: (String cr join: lines);
		modificationDate: DateAndTime now - days days.
	application
		noteEdited: note;
		saveNote: note.
	note modificationDate: DateAndTime now - days days.
	^ note
]

{ #category : 'helpers' }
NT3NoteTakerPresenterTest >> otherFolderWithNoteTitled: aString [
	"Answer a second notes folder holding one saved note whose title is aString"

	| other |
	other := application notesFolder fileSystem root / 'Other'.
	other ensureCreateDirectory.
	(NTNote content: aString)
		folderReference: other;
		save.
	^ other
]

{ #category : 'helpers' }
NT3NoteTakerPresenterTest >> selectNote: aNote [

	presenter noteList selectNote: aNote.
	application runDeferred
]

{ #category : 'helpers' }
NT3NoteTakerPresenterTest >> selectNotes: aCollectionOfNotes [
	"Select the rows of the notes, in this order, as successive Cmd-clicks do"

	| entries indexes |
	entries := presenter noteList entries.
	indexes := OrderedCollection new.
	aCollectionOfNotes do: [ :each |
			indexes add: (entries indexOf: each).
			presenter noteList noteList selectIndexes: indexes copy.
			application runDeferred ]
]

{ #category : 'running' }
NT3NoteTakerPresenterTest >> setUp [

	super setUp.
	application := NT3DeferringTestApplication new.
	specNote := self noteWith: #( 'Spec list' 'The new list view' ) tagNames: #( 'spec' ) daysAgo: 1.
	groceries := self noteWith: #( 'Groceries' 'bread' ) tagNames: #(  ) daysAgo: 2.
	old := self noteWith: #( 'Old spec notes' 'toplo' ) tagNames: #( 'spec' ) daysAgo: 30.
	presenter := NT3NoteTakerPresenter newApplication: application
]

{ #category : 'helpers' }
NT3NoteTakerPresenterTest >> shortcutForDigit: aCharacter [

	^ presenter actions allCommands detect: [ :each | each shortcutKey = aCharacter actionModifier ]
]

{ #category : 'tests - tags' }
NT3NoteTakerPresenterTest >> testApplyingATagChoiceKeepsTheSelection [

	| choice |
	self selectNotes: {
			specNote.
			groceries }.
	choice := presenter tagChoiceForSelectedNotes.
	choice addTagNamed: 'todo'.
	presenter applyTagChoice: choice.
	self assert: presenter noteList selectedNotes asSet equals: {
			specNote.
			groceries } asSet.
	self assert: presenter editor note identicalTo: groceries
]

{ #category : 'tests - tags' }
NT3NoteTakerPresenterTest >> testApplyingATagChoiceTagsTheSelectedNotes [

	| choice |
	self selectNotes: {
			specNote.
			groceries }.
	choice := presenter tagChoiceForSelectedNotes.
	choice
		addTagNamed: 'todo';
		toggle: 'spec'.
	presenter applyTagChoice: choice.
	self assert: (specNote tags collect: [ :each | each tagName ] as: Set) equals: #( 'spec' 'todo' ) asSet.
	self assert: (groceries tags collect: [ :each | each tagName ] as: Set) equals: #( 'spec' 'todo' ) asSet.
	self assert: (old tags collect: [ :each | each tagName ] as: Set) equals: #( 'spec' ) asSet
]

{ #category : 'tests - tags' }
NT3NoteTakerPresenterTest >> testApplyingATagChoiceUpdatesTheEditorInfo [

	| choice |
	self selectNotes: {
			specNote.
			groceries }.
	choice := presenter tagChoiceForSelectedNotes.
	choice addTagNamed: 'todo'.
	presenter applyTagChoice: choice.
	self assert: (presenter editor infoText includesSubstring: '#todo')
]

{ #category : 'tests - notes folder' }
NT3NoteTakerPresenterTest >> testChangingTheNotesFolderEmptiesTheEditor [

	self selectNote: groceries.
	application settings currentFolder: (self otherFolderWithNoteTitled: 'Elsewhere').
	self assert: presenter editor note isNil
]

{ #category : 'tests - notes folder' }
NT3NoteTakerPresenterTest >> testChangingTheNotesFolderListsItsNotes [

	application settings currentFolder: (self otherFolderWithNoteTitled: 'Elsewhere').
	self assert: (self listedNotes collect: [ :each | each title ] as: Array) equals: #( 'Elsewhere' )
]

{ #category : 'tests' }
NT3NoteTakerPresenterTest >> testClearingTheSearchShowsAllNotes [

	presenter searchText: 'list'.
	presenter clearSearch.
	self assert: self listedNotes size equals: 3
]

{ #category : 'tests - notes folder' }
NT3NoteTakerPresenterTest >> testClosedWindowNoLongerFollowsTheNotesFolder [

	| listed |
	listed := self listedNotes asArray.
	presenter windowClosed.
	application settings currentFolder: (self otherFolderWithNoteTitled: 'Elsewhere').
	self assert: self listedNotes asArray equals: listed
]

{ #category : 'tests - notes folder' }
NT3NoteTakerPresenterTest >> testClosingAWindowKeepsTheOtherOneFollowingTheNotesFolder [

	| other |
	other := NT3NoteTakerPresenter newApplication: application.
	other windowClosed.
	application settings currentFolder: (self otherFolderWithNoteTitled: 'Elsewhere').
	self assert: (self listedNotes collect: [ :each | each title ] as: Array) equals: #( 'Elsewhere' )
]

{ #category : 'tests' }
NT3NoteTakerPresenterTest >> testClosingTheWindowSavesTheNotes [

	self selectNote: groceries.
	presenter editor textEditor text: 'Groceries!'.
	presenter windowClosed.
	self deny: (application isUnsaved: groceries)
]

{ #category : 'tests - panes' }
NT3NoteTakerPresenterTest >> testCommandDigitsShowThePanes [

	self useDemoTasks.
	self useDemoContacts.
	(self shortcutForDigit: $3) execute.
	self assert: presenter isShowingContacts.
	(self shortcutForDigit: $2) execute.
	self assert: presenter isShowingTasks.
	(self shortcutForDigit: $1) execute.
	self assert: presenter isShowingNotes
]

{ #category : 'tests - panes' }
NT3NoteTakerPresenterTest >> testContactsButtonShowsTheContacts [

	self useDemoContacts.
	presenter contactsPaneButton click.
	self assert: presenter isShowingContacts.
	self assert: presenter contactsPane model identicalTo: application contactsRepository
]

{ #category : 'tests - creation' }
NT3NoteTakerPresenterTest >> testCreatedNoteHasTheCursorOnTheSecondLine [

	presenter searchText: 'New idea'.
	presenter openOrCreateNote.
	self assert: presenter editor textEditor selectionInterval equals: (10 to: 9)
]

{ #category : 'tests - creation' }
NT3NoteTakerPresenterTest >> testCreatingANoteClearsTheSearch [

	presenter searchText: 'New idea'.
	presenter openOrCreateNote.
	self assert: presenter searchText isEmpty.
	self assert: self listedNotes size equals: 4
]

{ #category : 'tests' }
NT3NoteTakerPresenterTest >> testEditingTheNoteMarksItInTheList [

	self selectNote: groceries.
	presenter editor textEditor text: 'Groceries!'.
	self assert: (presenter noteList isUnsaved: groceries)
]

{ #category : 'tests - tags' }
NT3NoteTakerPresenterTest >> testEditorShowsTheLastSelectedNote [

	self selectNotes: {
			specNote.
			groceries }.
	self assert: presenter editor note identicalTo: groceries
]

{ #category : 'tests - creation' }
NT3NoteTakerPresenterTest >> testEnterCreatesANoteEvenWhenOtherNotesMatch [

	| created |
	presenter searchText: 'spec'.
	presenter openOrCreateNote.
	created := presenter noteList selectedNote.
	self assert: created title equals: 'spec'.
	self assert: application container notes size equals: 4
]

{ #category : 'tests - creation' }
NT3NoteTakerPresenterTest >> testEnterCreatesANoteWithTheSearchedTags [

	| created |
	presenter noteList tagSearchText: 'spec '.
	presenter searchText: 'New idea'.
	presenter openOrCreateNote.
	created := presenter editor note.
	self assert: created title equals: 'New idea'.
	self assert: (created tags collect: [ :each | each tagName ] as: Array) equals: #( 'spec' ).
	self assert: created exists.
	self assert: presenter noteList selectedNote identicalTo: created
]

{ #category : 'tests - creation' }
NT3NoteTakerPresenterTest >> testEnterOnAnEmptySearchDoesNothing [

	presenter openOrCreateNote.
	self assert: application container notes size equals: 3
]

{ #category : 'tests - creation' }
NT3NoteTakerPresenterTest >> testEnterWithAnExactTitleSelectsTheNote [

	presenter searchText: 'groceries'.
	presenter openOrCreateNote.
	self assert: presenter noteList selectedNote identicalTo: groceries.
	self assert: application container notes size equals: 3
]

{ #category : 'tests - tasks' }
NT3NoteTakerPresenterTest >> testFolderButtonFollowsThePane [

	self assert: presenter folderButton help equals: 'Open the notes folder in the file browser'.
	self useDemoTasks.
	presenter showTasks.
	self assert: presenter folderButton help equals: 'Open the tasks folder in the file browser'
]

{ #category : 'tests' }
NT3NoteTakerPresenterTest >> testHiddenNoteComesBackWhenTheSearchIsCleared [

	self selectNote: groceries.
	presenter searchText: 'list'.
	presenter clearSearch.
	self assert: presenter editor note identicalTo: groceries
]

{ #category : 'tests' }
NT3NoteTakerPresenterTest >> testHidingTheEditedNoteSavesItAndEmptiesTheEditor [

	self selectNote: groceries.
	presenter editor textEditor text: 'Groceries and more'.
	presenter searchText: 'list'.
	self deny: (application isUnsaved: groceries).
	self assert: presenter editor note isNil
]

{ #category : 'tests - panes' }
NT3NoteTakerPresenterTest >> testLeavingTheContactsSavesTheEditedContact [

	| marcus |
	self useDemoContacts.
	presenter showContacts.
	marcus := application contactsRepository contactWithId: 'marcus-denker'.
	presenter contactsPane selectContact: marcus.
	presenter contactsPane editor organisationInput text: 'Inria'.
	presenter showNotes.
	self assert: marcus organisation equals: 'Inria'
]

{ #category : 'tests - tags' }
NT3NoteTakerPresenterTest >> testListHasATagsAction [

	self assert: presenter tagsAction name equals: 'Tags…'.
	self assert: presenter tagsAction shortcutKey equals: $t actionModifier
]

{ #category : 'tests' }
NT3NoteTakerPresenterTest >> testListShowsTheNotesOfTheApplication [

	self assert: self listedNotes asArray equals: { specNote. groceries. old }
]

{ #category : 'tests - panes' }
NT3NoteTakerPresenterTest >> testNotesButtonShowsTheNotesAgain [

	self useDemoContacts.
	presenter showContacts.
	presenter notesPaneButton click.
	self assert: presenter isShowingNotes
]

{ #category : 'tests - panes' }
NT3NoteTakerPresenterTest >> testOnlyTheButtonOfTheShownPaneIsPressed [

	self assert: presenter notesPaneButton state.
	self deny: presenter contactsPaneButton state.
	self useDemoContacts.
	presenter showContacts.
	self deny: presenter notesPaneButton state.
	self deny: presenter tasksPaneButton state.
	self assert: presenter contactsPaneButton state
]

{ #category : 'tests - panes' }
NT3NoteTakerPresenterTest >> testOpeningAContactLinkOfATaskListShowsTheContact [

	| marcus |
	self useDemoTasks.
	self useDemoContacts.
	marcus := application contactsRepository contactWithId: 'marcus-denker'.
	presenter showTasks.
	presenter tasksPane editor links openLink: (NTContactLink id: 'marcus-denker' interval: (1 to: 23)).
	self assert: presenter isShowingContacts.
	self assert: presenter contactsPane selectedContact identicalTo: marcus
]

{ #category : 'tests - panes' }
NT3NoteTakerPresenterTest >> testOpeningAContactLinkShowsTheContact [

	| marcus |
	self useDemoContacts.
	marcus := application contactsRepository contactWithId: 'marcus-denker'.
	presenter editor openLink: (NTContactLink id: 'marcus-denker' interval: (1 to: 23)).
	self assert: presenter isShowingContacts.
	self assert: presenter contactsPane selectedContact identicalTo: marcus
]

{ #category : 'tests - tasks' }
NT3NoteTakerPresenterTest >> testOpeningATaskLinkShowsTheTaskList [

	| task |
	self useDemoTasks.
	task := application tasksRepository tasks detect: [ :each | each title = 'Write paper' ].
	presenter showTaskList: task.
	self assert: presenter isShowingTasks.
	self assert: presenter tasksPane selectedTask identicalTo: task
]

{ #category : 'tests - panes' }
NT3NoteTakerPresenterTest >> testPaneButtonsAreAtTheLeftOfTheWindow [

	| column |
	column := presenter layout children first.
	self assert: column children asArray equals: {
			presenter notesPaneButton.
			presenter tasksPaneButton.
			presenter contactsPaneButton }
]

{ #category : 'tests - panes' }
NT3NoteTakerPresenterTest >> testPressingTheShownPaneButtonKeepsItPressed [

	presenter notesPaneButton click.
	application runDeferred.
	self assert: presenter isShowingNotes.
	self assert: presenter notesPaneButton state
]

{ #category : 'tests' }
NT3NoteTakerPresenterTest >> testSaveButtonRemovesTheUnsavedMarkInTheEditor [

	self selectNote: groceries.
	presenter editor textEditor text: 'Groceries!'.
	self assert: (presenter editor infoLabel label beginsWith: '•').
	presenter noteList saveButton click.
	self deny: (presenter editor infoLabel label beginsWith: '•')
]

{ #category : 'tests' }
NT3NoteTakerPresenterTest >> testSaveButtonSavesTheEditedNote [

	self selectNote: groceries.
	presenter editor textEditor text: 'Groceries!'.
	presenter noteList saveButton click.
	self deny: (application isUnsaved: groceries).
	self deny: (presenter noteList isUnsaved: groceries)
]

{ #category : 'tests' }
NT3NoteTakerPresenterTest >> testSaveNotesSavesTheEditedNote [

	self selectNote: groceries.
	presenter editor textEditor text: 'Groceries!'.
	presenter saveNotes.
	self deny: (application isUnsaved: groceries).
	self deny: (presenter noteList isUnsaved: groceries)
]

{ #category : 'tests - focus' }
NT3NoteTakerPresenterTest >> testSaveShortcutIsInTheListAndTheTagBar [

	{
		presenter noteList noteList.
		presenter noteList tagSearchInput } do: [ :each | self assert: (self does: each haveShortcut: $s actionModifier) ]
]

{ #category : 'tests' }
NT3NoteTakerPresenterTest >> testSavedNoteMovesToTheTop [

	self selectNote: old.
	presenter editor textEditor text: 'Old spec notes, revised'.
	application saveAll.
	self assert: self listedNotes first identicalTo: old
]

{ #category : 'tests' }
NT3NoteTakerPresenterTest >> testSearchCombinesWithTheTagFilter [

	presenter noteList tagSearchText: 'spec '.
	presenter searchText: 'notes'.
	self assert: self listedNotes asArray equals: { old }
]

{ #category : 'tests' }
NT3NoteTakerPresenterTest >> testSearchFiltersTheList [

	presenter searchText: 'LIST'.
	self assert: self listedNotes asArray equals: { specNote }
]

{ #category : 'tests' }
NT3NoteTakerPresenterTest >> testSearchHighlightsInTheEditor [

	self selectNote: specNote.
	presenter searchText: 'list'.
	self assert: presenter editor matchRanges size equals: 2
]

{ #category : 'tests - tasks' }
NT3NoteTakerPresenterTest >> testSearchRowIsPartOfTheNotesPane [
	"The tasks pane, shown instead of the notes, has its own search: the search row of the notes goes with them"

	self useDemoTasks.
	presenter showTasks.
	self deny: (presenter allPresentersInFocusOrder includes: presenter searchInput).
	presenter showNotes.
	self assert: (presenter allPresentersInFocusOrder includes: presenter searchInput)
]

{ #category : 'tests - focus' }
NT3NoteTakerPresenterTest >> testSearchShortcutIsInTheListTheTagBarAndTheText [

	{
		presenter noteList noteList.
		presenter noteList tagSearchInput.
		presenter editor textEditor } do: [ :each | self assert: (self does: each haveShortcut: $f actionModifier) ]
]

{ #category : 'tests' }
NT3NoteTakerPresenterTest >> testSearchWordsAreCombined [

	presenter searchText: 'spec toplo'.
	self assert: self listedNotes asArray equals: { old }
]

{ #category : 'tests' }
NT3NoteTakerPresenterTest >> testSelectingANoteShowsItInTheEditor [

	self selectNote: groceries.
	self assert: presenter editor note identicalTo: groceries
]

{ #category : 'tests' }
NT3NoteTakerPresenterTest >> testSelectingAnotherNoteSavesTheEditedOne [

	self selectNote: groceries.
	presenter editor textEditor text: 'Groceries and more'.
	self selectNote: specNote.
	self deny: (application isUnsaved: groceries).
	self assert: groceries fileReferenceContents equals: 'Groceries and more'
]

{ #category : 'tests - panes' }
NT3NoteTakerPresenterTest >> testShowingContactsSavesTheEditedNotes [

	self useDemoContacts.
	self selectNote: old.
	presenter editor textEditor text: 'Old spec notes, revised'.
	presenter showContacts.
	self deny: (application isUnsaved: old)
]

{ #category : 'tests' }
NT3NoteTakerPresenterTest >> testShowsTheNotesFirst [

	self assert: presenter isShowingNotes.
	self assert: presenter tasksPane isNil.
	self assert: presenter contactsPane isNil
]

{ #category : 'tests' }
NT3NoteTakerPresenterTest >> testSwitchShowsTheTasks [

	self useDemoTasks.
	presenter showTasks.

	self assert: presenter isShowingTasks.
	self assert: presenter tasksPane model identicalTo: application tasksRepository
]

{ #category : 'tests - tasks' }
NT3NoteTakerPresenterTest >> testSwitchToTasksSavesTheEditedNotes [

	self useDemoTasks.
	self selectNote: old.
	presenter editor textEditor text: 'Old spec notes, revised'.
	self assert: (application isUnsaved: old).

	presenter showTasks.

	self deny: (application isUnsaved: old)
]

{ #category : 'tests - focus' }
NT3NoteTakerPresenterTest >> testTabGoesFromSearchToListToTagBarToText [
	"The list gives the focus to the view it holds"

	| shown |
	shown := {
		         presenter searchInput.
		         presenter noteList noteList allPresentersInFocusOrder first.
		         presenter noteList tagSearchInput.
		         presenter editor textEditor }.
	self assert: presenter allPresentersInFocusOrder equals: shown
]

{ #category : 'tests - tasks' }
NT3NoteTakerPresenterTest >> testTabGoesFromTitleToProjectToTextWithTheTasks [

	| order editor title |
	self useDemoTasks.
	presenter showTasks.
	editor := presenter tasksPane editor.
	order := presenter allPresentersInFocusOrder.
	title := order indexOf: editor header titleInput.
	self assert: title > 0.
	self assert: (order at: title + 1) identicalTo: editor header projectInput.
	self assert: (order at: title + 2) identicalTo: editor textPresenter.
	self deny: (order includes: presenter noteList noteList)
]

{ #category : 'tests - tags' }
NT3NoteTakerPresenterTest >> testTagChoiceIsOnTheSelectedNotes [

	| choice |
	self selectNotes: {
			specNote.
			groceries }.
	choice := presenter tagChoiceForSelectedNotes.
	self assert: choice notes asSet equals: {
			specNote.
			groceries } asSet.
	self assert: (choice stateOf: 'spec') equals: #some
]

{ #category : 'tests - tags' }
NT3NoteTakerPresenterTest >> testTagChoiceOffersTheTagsOfAllTheNotes [

	application container addNote: (NT3Application
			 noteTitled: 'Books'
			 body: ''
			 modifiedAt: DateAndTime now
			 tagNames: #( 'books' )).
	self selectNote: groceries.
	self assert: (presenter tagChoiceForSelectedNotes tagNames includesAll: #( 'books' 'spec' ))
]

{ #category : 'tests - tags' }
NT3NoteTakerPresenterTest >> testTagsActionIsDisabledWithoutSelectedNote [

	self deny: presenter tagsAction isEnabled.
	self selectNote: groceries.
	self assert: presenter tagsAction isEnabled
]

{ #category : 'tests - focus' }
NT3NoteTakerPresenterTest >> testTagsShortcutIsInTheList [

	self assert: (self does: presenter noteList noteList haveShortcut: $t actionModifier)
]

{ #category : 'tests - panes' }
NT3NoteTakerPresenterTest >> testTasksPaneInTheWindowHasNoNotesButton [
	"The pane buttons of the window go to the notes"

	self useDemoTasks.
	presenter showTasks.
	self deny: (presenter tasksPane layout children first children includes: presenter tasksPane notesButton)
]

{ #category : 'tests - tasks' }
NT3NoteTakerPresenterTest >> testTasksPaneIsKeptBetweenSwitches [

	| pane |
	self useDemoTasks.
	presenter showTasks.
	pane := presenter tasksPane.
	presenter
		showNotes;
		showTasks.

	self assert: presenter tasksPane identicalTo: pane
]

{ #category : 'helpers' }
NT3NoteTakerPresenterTest >> useDemoContacts [

	| repository |
	repository := NTContactRepository on: FileSystem memory root / 'contacts'.
	repository newContactNamed: 'Marcus Denker'.
	application contactsRepository: repository
]

{ #category : 'tests - tasks' }
NT3NoteTakerPresenterTest >> useDemoTasks [

	application tasksRepository: NTTasksApplication demoRepository
]
