"
I edit one task: its title, its project, its status, and its items in two tabs, Text then List. A task opens on the Text tab, the first place for input: people type their tasks freely there, and the List tab is for ticking and fine edits.

## Responsibility:

- I only edit the task list I am given: I never create one (my owner does, see `NTTasksPresenter>>#createListFromInput`). Without task list there is nothing to save.
- I show the name and the project (applied when Enter is pressed, or by Save), a small … button that asks the id (`requestId`, `changeIdTo:`; its help says the id), and the status; below them, a reminder of the keys and tags of an item line (`keysHint`). The name is always editable: typing it renames the task list shown.
- My List tab edits the items; my Text tab, selected when a task is shown, shows the body of the file without its metadata block (the title and project have their own fields): the items and the free text around them (see the comment of `NTTaskReader`). While empty it shows the convention (`NTTaskEditorPresenter class>>#textConvention`), also its help. The text read back replaces the items and free text only: the metadata of the task is kept.
- A Text edit is read back and saved when the Text tab is left, on Cmd+S, or when my owner calls `applyPendingText` before it shows another task. When a line cannot be read I stay on the Text tab, select the line and say why.
- When the task changes elsewhere (the List tab, a view), the Text tab shows it again, unless it holds an edit.
- I save the task to the repository after every change and tell my owner, so it can refresh.

## Collaborators: 

- `NTTask`: my model.
- `NTTaskRepository`: saves the task.
- `NTTaskHeaderPresenter`: the row of the name, project, id button and status (`header`), above the tabs.
- `NTTaskItemsPresenter`: the List tab.
- `NTTaskReader` / `NTTaskWriter`: the Text tab.

## Public API and Key Messages

- `NTTaskEditorPresenter newApplication: anApplication model: aTask`, then `repository:`
- `whenTaskSavedDo: aBlock`, `whenNewListRequestedDo: aBlock` (Cmd+N and the New task list item of the text menu; my owner shows its field that creates a task list)
- `renameTo:`, `toggleAbandon`, `showListPage`, `showTextPage`, `saveTask`
- `isOnListPage`, `isEditingText` (the Text tab is shown or could not be left), `hasPendingText` (its text was edited)
- `applyPendingText` answers #saved, #unchanged or #invalid; `refreshText`

See `NTTaskEditorPresenter class >> #exampleInMemory`.

## Internal Representation

- `notebook`: an `SpNotebookPresenter` with the List page (`itemsPresenter`) and the Text page (`textPresenter`).
- `errorLabel`: shows why the text could not be read.
- `savedBlock`: evaluated with the task after each save.
- `shownText`: the text the Text tab showed last; the tab holds an edit when its text differs.

### Implementation Points

- The notebook ignores a page change made while it announces the previous one, so going back to the Text tab after an invalid text is deferred (`SpApplication>>#defer:`).

## Saving and focus

- The Save button below the text and Cmd+S (the accept key of the text editor, announced by Spec as a submit) save what was typed: the name and project typed without Enter, then the text (`save`). An empty name is refused: the field shows the name again.
- Tab goes from the title to the project, then to the text (`focusOrder`; my owners include me in theirs: `NTTasksPresenter` and `NT3NoteTakerPresenter>>#presentersInFocusOrder`). The id button is reached with the mouse.
- The project field completes the name being typed with the projects of the task lists (`projectCompletion`, `NTTaskRepository>>#allProjects`), matching any part of their name, ignoring case.
- The status label is empty while the task list is open; it says Finished (all items done) or Abandoned.
- The id is what notes use to refer to the task list: its title by default. An empty id gives back the title; an id of another task list is refused, and the error line says so.

The Text tab underlines the `@task(id)`, `@contact(id)` and `@waitingOthers(id)` links of the task list and opens them on Cmd+click, as the notes do (`links`, an `NTTextLinks`). Opened links go to the blocks of `whenTaskLinkOpenedDo:` and `whenContactLinkOpenedDo:`; contact links are plain text when the application has no address book.
"
Class {
	#name : 'NTTaskEditorPresenter',
	#superclass : 'SpPresenterWithModel',
	#instVars : [
		'repository',
		'notebook',
		'listPage',
		'textPage',
		'itemsPresenter',
		'textPresenter',
		'errorLabel',
		'savedBlock',
		'isShowingText',
		'isSwitchingPage',
		'shownText',
		'keysHintLabel',
		'saveButton',
		'newListBlock',
		'links',
		'linkedText',
		'taskLinkBlock',
		'contactLinkBlock',
		'header'
	],
	#category : 'TheNoteTaker-Tasks-UI',
	#package : 'TheNoteTaker-Tasks-UI'
}

{ #category : 'examples' }
NTTaskEditorPresenter class >> exampleInMemory [

	<sampleInstance>
	| repository |
	repository := NTTasksApplication demoRepository.
	^ (self newApplication: NTTasksApplication new model: repository tasks first)
		  repository: repository;
		  yourself
]

{ #category : 'documentation' }
NTTaskEditorPresenter class >> keysHint [
	"Answer the reminder of the keys and tags of a task line, shown between the title and the tabs"

	^ '@due(2026-12-01) @prio(high) @waitingOthers(Stef) #tag'
]

{ #category : 'documentation' }
NTTaskEditorPresenter class >> textConvention [
	"Answer how to write tasks in the Text tab, shown while it is empty and as its help"

	^ 'Type freely. Only the lines starting with "- " become tasks:
- [ ] an open task
- [x] a done task
- a task written quickly, saved as "- [ ] ..."
  an indented line below a task is its description
Add to a task: @due(2026-12-20) @start(2026-12-01) @prio(high) @waitingOthers(Marcus) #tag
Any other line (headings, notes, blank lines) is kept as written.
Cmd+S saves.'
]

{ #category : 'actions' }
NTTaskEditorPresenter >> applyPendingText [
	"Apply what was typed and not saved yet: the title and the project typed without Enter, then the text of the Text tab, and save the task.
	Answer #saved, #unchanged when there was nothing to apply, or #invalid when the text cannot be read: the error is then shown and the edit stays pending"

	| fieldsChanged |
	self model ifNil: [ ^ #unchanged ].
	fieldsChanged := header takeTypedFields.
	self hasPendingText ifFalse: [
			fieldsChanged ifFalse: [ ^ #unchanged ].
			self saveTask.
			^ #saved ].
	self readTextIfInvalid: [ ^ #invalid ].
	^ #saved
]

{ #category : 'actions' }
NTTaskEditorPresenter >> changeIdTo: aString [
	"Change the id of the task list shown and save it. An empty id gives back the title as id; an id of another task list is refused and the error line says why"

	| id |
	self model ifNil: [ ^ self ].
	id := aString asString trimBoth ifEmpty: [ self model title ].
	id = self model id ifTrue: [ ^ self ].
	(repository isNotNil and: [ repository isId: id takenBy: self model ]) ifTrue: [
		^ errorLabel label: ('Another task list has the id {1}' format: { id printString }) ].
	self model id: id.
	header updateIdButton.
	self saveTask
]

{ #category : 'initialization' }
NTTaskEditorPresenter >> configureLinks: aTextLinks [
	"Say what aTextLinks link to and who opens them. The contacts are those of the application, when it has an address book"

	aTextLinks
		tasksRepository: [ repository ];
		contactsRepository: [ self application contactsRepository ];
		whenTaskOpenedDo: [ :task | taskLinkBlock ifNotNil: [ taskLinkBlock value: task ] ];
		whenContactOpenedDo: [ :contact | contactLinkBlock ifNotNil: [ contactLinkBlock value: contact ] ];
		whenLinkTargetCreatedDo: [
				self updateLinks.
				itemsPresenter updateItemLinks ]
]

{ #category : 'initialization' }
NTTaskEditorPresenter >> connectPresenters [

	header
		projects: [ repository ifNil: [ #(  ) ] ifNotNil: [ repository allProjects ] ];
		whenTaskChangedDo: [ self saveTask ];
		whenIdRequestedDo: [ self requestId ].
	itemsPresenter whenItemsChangedDo: [ self saveTask ].
	notebook whenSelectedPageChangedDo: [ :page | self pageChangedTo: page ].
	"Cmd+S is the accept key of the text editor: Spec announces it as a submit"
	textPresenter whenSubmitDo: [ :text | self save ].
	textPresenter whenTextChangedDo: [ :text | self linkedTextChanged: text asString ].
	links install
]

{ #category : 'private' }
NTTaskEditorPresenter >> cursorIndexIn: newText from: anIndex in: oldText [
	"Answer where the cursor at anIndex of oldText goes in newText, the same text written again by a save: on the same line, as far from the start of the title, as the checkboxes may be written differently. After the last line, it stays there"

	| line lines start column |
	(anIndex > oldText size and: [ oldText isNotEmpty and: [ String crlf includes: oldText last ] ]) ifTrue: [ ^ newText size + 1 ].
	line := ((oldText first: (anIndex - 1 min: oldText size)) , '|') lines size.
	lines := newText lines.
	line > lines size ifTrue: [ ^ newText size + 1 ].
	start := (self intervalOfLine: line in: oldText) first.
	column := anIndex - start.
	column := column - (self titleOffsetIn: (oldText lines at: line ifAbsent: [ '' ])) + (self titleOffsetIn: (lines at: line)).
	column := (column max: 0) min: (lines at: line) size.
	^ (self intervalOfLine: line in: newText) first + column
]

{ #category : 'api - focus' }
NTTaskEditorPresenter >> defaultKeyboardFocus [

	^ textPresenter
]

{ #category : 'layout' }
NTTaskEditorPresenter >> defaultLayout [

	^ SpBoxLayout newTopToBottom
		  spacing: 4;
		  add: header expand: false;
		  add: keysHintLabel expand: false;
		  add: notebook;
		  add: (SpBoxLayout newLeftToRight
				   spacing: 4;
				   add: errorLabel;
				   add: saveButton expand: false;
				   yourself)
		  expand: false;
		  yourself
]

{ #category : 'private - pages' }
NTTaskEditorPresenter >> enterTextPage [

	isShowingText := true.
	errorLabel label: ''.
	self showModelText
]

{ #category : 'accessing' }
NTTaskEditorPresenter >> errorLabel [

	^ errorLabel
]

{ #category : 'testing' }
NTTaskEditorPresenter >> hasPendingText [
	"Answer whether the text of the Text tab was edited since it was shown"

	^ isShowingText and: [ self model isNotNil and: [ textPresenter text asString ~= shownText ] ]
]

{ #category : 'accessing' }
NTTaskEditorPresenter >> header [
	"Answer the row of the name, the project, the button that changes the id, and the status. My owner can show it outside of me: see layoutWithoutHeader"

	^ header
]

{ #category : 'initialization' }
NTTaskEditorPresenter >> initializeLinks [
	"The @task(id), @contact(id) and @waitingOthers(id) links of the text, and of the description of the item selected in the List tab"

	linkedText := ''.
	links := NTTextLinks on: textPresenter.
	self
		configureLinks: links;
		configureLinks: itemsPresenter itemLinks
]

{ #category : 'initialization' }
NTTaskEditorPresenter >> initializePresenters [

	savedBlock := [ :task |  ].
	newListBlock := [ ].
	isShowingText := false.
	isSwitchingPage := false.
	header := self instantiate: NTTaskHeaderPresenter.
	itemsPresenter := self instantiate: NTTaskItemsPresenter.
	textPresenter := self newText
		                 placeholder: self class textConvention;
		                 help: self class textConvention;
		                 actions: self textActions;
		                 yourself.
	self initializeLinks.
	errorLabel := self newLabel.
	saveButton := self newButton
		              label: 'Save';
		              icon: (self iconNamed: #smallSave);
		              help: 'Save the task list (Cmd+S)';
		              action: [ self save ];
		              yourself.
	keysHintLabel := self newLabel
		                 label: self class keysHint;
		                 addStyle: 'dim';
		                 yourself.
	listPage := SpNotebookPage title: 'List' provider: [ itemsPresenter ].
	textPage := SpNotebookPage title: 'Text' provider: [ textPresenter ].
	"the Text tab comes first: people type their tasks freely, the List tab is for ticking and fine edits"
	notebook := self newNotebook
		            addPage: textPage;
		            addPage: listPage;
		            yourself.
	"Tab goes from the title to the project, then to the text"
	self focusOrder
		add: header;
		add: textPresenter
]

{ #category : 'private - pages' }
NTTaskEditorPresenter >> intervalOfLine: aNumber in: aString [
	"Answer the interval of the characters of line aNumber of aString, whatever its line endings."

	| line |
	line := 0.
	aString lineIndicesDo: [ :start :endWithoutDelimiters :end |
			line := line + 1.
			line = aNumber ifTrue: [ ^ start to: endWithoutDelimiters ] ].
	^ 1 to: 0
]

{ #category : 'private - pages' }
NTTaskEditorPresenter >> isEditingText [
	"Answer whether a Text tab edit is pending: the Text tab is shown, or could not be left because its text is invalid."

	^ isShowingText
]

{ #category : 'accessing' }
NTTaskEditorPresenter >> isOnListPage [

	^ notebook selectedPage = listPage
]

{ #category : 'accessing' }
NTTaskEditorPresenter >> itemsPresenter [

	^ itemsPresenter
]

{ #category : 'accessing' }
NTTaskEditorPresenter >> keysHintLabel [

	^ keysHintLabel
]

{ #category : 'private - pages' }
NTTaskEditorPresenter >> leaveTextPage [

	(self readTextIfInvalid: [ ^ self ]) ifNil: [ ^ isShowingText := false ].
	isShowingText := false
]

{ #category : 'links' }
NTTaskEditorPresenter >> linkedTextChanged: aString [
	"Typing the ( of a link proposes what to link to; the links are underlined again"

	| old |
	old := linkedText.
	linkedText := aString.
	links textChangedFrom: old to: aString.
	self updateLinks
]

{ #category : 'accessing' }
NTTaskEditorPresenter >> links [

	^ links
]

{ #category : 'initialization' }
NTTaskEditorPresenter >> modelChanged [

	self updatePresenter
]

{ #category : 'accessing' }
NTTaskEditorPresenter >> notebook [

	^ notebook
]

{ #category : 'private - pages' }
NTTaskEditorPresenter >> pageChangedTo: aPage [
	"Entering the Text tab shows the file; leaving it reads the text back, or goes back to it when the text cannot be read."

	isSwitchingPage ifTrue: [ ^ self ].
	aPage = textPage ifTrue: [ ^ self enterTextPage ].
	isShowingText ifTrue: [ self leaveTextPage ]
]

{ #category : 'private - pages' }
NTTaskEditorPresenter >> readTextIfInvalid: aBlock [
	"Read the items and free text of the Text tab into the model and save it; answer the model, or nil when there is none.
	When the text cannot be read, show the error and answer the value of aBlock"

	| text parsed |
	self model ifNil: [ ^ nil ].
	text := textPresenter text asString.
	parsed := [ NTTaskReader read: text ]
		          on: NTTaskParseError
		          do: [ :error |
				          self showError: error.
				          ^ aBlock value ].
	shownText := text.
	errorLabel label: ''.
	self model replaceItemsFrom: parsed.
	self updateFields.
	self saveTask.
	^ self model
]

{ #category : 'updating' }
NTTaskEditorPresenter >> refreshText [
	"Show the model again on the Text tab after it was saved or changed elsewhere (the List tab, a view), unless the tab holds an edit. A text that is the same is left alone: setting it would move the cursor and forget what can be undone. Otherwise the cursor stays at the same place of its line"

	| oldText index newText |
	self hasPendingText ifTrue: [ ^ self ].
	oldText := textPresenter text asString.
	newText := self model ifNil: [ '' ] ifNotNil: [ :task | NTTaskWriter writeItemsOf: task ].
	oldText = newText ifTrue: [
			shownText := newText.
			^ self ].
	index := textPresenter cursorPositionIndex.
	self showModelText.
	index isInteger ifFalse: [ ^ self ].
	index := self cursorIndexIn: textPresenter text asString from: index in: oldText.
	textPresenter selectionInterval: (index to: index - 1)
]

{ #category : 'actions' }
NTTaskEditorPresenter >> renameTo: aString [
	"Rename the task list shown and save it. An empty name is ignored"

	| title |
	self model ifNil: [ ^ self ].
	title := aString trimBoth.
	(title isEmpty or: [ title = self model title ]) ifTrue: [ ^ self ].
	self model title: title.
	header updateTitle.
	self saveTask
]

{ #category : 'accessing' }
NTTaskEditorPresenter >> repository [

	^ repository
]

{ #category : 'accessing' }
NTTaskEditorPresenter >> repository: aTaskRepository [

	repository := aTaskRepository
]

{ #category : 'actions' }
NTTaskEditorPresenter >> requestId [
	"Ask the id of the task list shown, starting with its current id, and change it"

	| id |
	self model ifNil: [ ^ self ].
	id := self application newRequest
		      title: 'Id of the task list';
		      label: 'Notes refer to this task list by its id. Empty gives back its name';
		      text: self model id;
		      openModal.
	id ifNotNil: [ self changeIdTo: id ]
]

{ #category : 'actions' }
NTTaskEditorPresenter >> save [
	"Save what was typed: the name, project and id changed without Enter, and the text of the Text tab (Save button, Cmd+S, menu of the text). Without task list shown there is nothing to save: task lists are created by my owner"

	self model ifNil: [ ^ self ].
	self applyPendingText = #saved ifFalse: [ self saveTask ]
]

{ #category : 'accessing' }
NTTaskEditorPresenter >> saveButton [

	^ saveButton
]

{ #category : 'actions' }
NTTaskEditorPresenter >> saveTask [
	"Write the task to its file, show its new status and tell my owner. The Text tab then shows the task as saved, unless it holds an edit"

	self model ifNil: [ ^ self ].
	repository ifNotNil: [ repository save: self model ].
	header updateStatus.
	self refreshText.
	savedBlock value: self model
]

{ #category : 'private - pages' }
NTTaskEditorPresenter >> showError: aParseError [
	"Refuse to leave the Text tab: keep the text edit pending, select the faulty line and say why. The notebook cannot be switched back while it announces the page change, so going back to the Text tab is deferred."

	isShowingText := true.
	errorLabel label: aParseError messageText.
	textPresenter selectionInterval: (self intervalOfLine: aParseError lineNumber in: textPresenter text asString).
	self application defer: [ isShowingText ifTrue: [ self switchToPage: textPage ] ]
]

{ #category : 'actions' }
NTTaskEditorPresenter >> showListPage [

	notebook selectPage: listPage
]

{ #category : 'private - pages' }
NTTaskEditorPresenter >> showModelText [
	"Show the items of the model on the Text tab, as written in its file. The metadata block is hidden: the title and project have their own fields"

	shownText := self model ifNil: [ '' ] ifNotNil: [ :task | NTTaskWriter writeItemsOf: task ].
	"the text shown is not typed: it proposes no link"
	linkedText := shownText.
	textPresenter text: shownText.
	self updateLinks
]

{ #category : 'actions' }
NTTaskEditorPresenter >> showTextPage [

	notebook selectPage: textPage
]

{ #category : 'private - pages' }
NTTaskEditorPresenter >> switchToPage: aPage [
	"Select aPage without reacting to the change."

	isSwitchingPage := true.
	[ notebook selectPage: aPage ] ensure: [ isSwitchingPage := false ].
	isShowingText := aPage = textPage
]

{ #category : 'initialization' }
NTTaskEditorPresenter >> textActions [

	^ SpActionGroup new
		  add: (SpAction new
				   name: 'Save';
				   description: 'Save the task list (Cmd+S)';
				   action: [ self save ];
				   yourself);
		  add: (SpAction new
				   name: 'New task list';
				   description: 'Go to the field that creates a task list (Cmd+N)';
				   shortcutKey: $n meta;
				   action: [ newListBlock value ];
				   yourself);
		  yourself
]

{ #category : 'accessing' }
NTTaskEditorPresenter >> textPresenter [

	^ textPresenter
]

{ #category : 'private' }
NTTaskEditorPresenter >> titleOffsetIn: aString [

	^ (NTTaskReader new titleStartIn: aString) - 1
]

{ #category : 'actions' }
NTTaskEditorPresenter >> toggleAbandon [

	self model ifNil: [ ^ self ].
	self model isAbandoned
		ifTrue: [ self model reopen ]
		ifFalse: [ self model abandon ].
	self saveTask
]

{ #category : 'updating' }
NTTaskEditorPresenter >> updateFields [
	"Show the title, project, id, items and status of the model"

	header
		model: self model;
		"the first model given to a presenter is not announced"updatePresenter.
	itemsPresenter model: self model.
	errorLabel label: ''
]

{ #category : 'links' }
NTTaskEditorPresenter >> updateLinks [

	textPresenter removeAllTextSegmentDecorations.
	links decorate
]

{ #category : 'updating' }
NTTaskEditorPresenter >> updatePresenter [
	"Show the model on the Text tab, the default one. Pending Text edits are applied by my owner before it changes my model: see applyPendingText"

	self updateFields.
	self switchToPage: textPage.
	self showModelText
]

{ #category : 'events' }
NTTaskEditorPresenter >> whenContactLinkOpenedDo: aBlock [
	"aBlock gets the contact of a link opened from the text"

	contactLinkBlock := aBlock
]

{ #category : 'initialization' }
NTTaskEditorPresenter >> whenNewListRequestedDo: aBlock [
	"aBlock is run by Cmd+N and the New task list item of the text menu: my owner shows the field that creates a task list"

	newListBlock := aBlock
]

{ #category : 'events' }
NTTaskEditorPresenter >> whenTaskLinkOpenedDo: aBlock [
	"aBlock gets the task list of a link opened from the text"

	taskLinkBlock := aBlock
]

{ #category : 'actions' }
NTTaskEditorPresenter >> whenTaskSavedDo: aBlock [

	savedBlock := aBlock
]
