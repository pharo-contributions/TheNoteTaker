"
I edit one task: its title, its project, its status, and its items in two tabs, Text then List. A task opens on the Text tab, the first place for input: people type their tasks freely there, and the List tab is for ticking and fine edits.

## Responsibility:

- I show the name (read only, changed by Rename…), the project and the id (applied when Enter is pressed, or by Save), the status, and a button to abandon or reopen the task; below them, a reminder of the keys and tags of an item line (`keysHint`).
- My List tab edits the items; my Text tab, selected when a task is shown, shows the body of the file without its metadata block (the title and project have their own fields): the items and the free text around them (see the comment of `NTTaskReader`). While empty it shows the convention (`NTTaskEditorPresenter class>>#textConvention`), also its help. The text read back replaces the items and free text only: the metadata of the task is kept.
- A Text edit is read back and saved when the Text tab is left, on Cmd+S, or when my owner calls `applyPendingText` before it shows another task. When a line cannot be read I stay on the Text tab, select the line and say why.
- When the task changes elsewhere (the List tab, a view), the Text tab shows it again, unless it holds an edit.
- I save the task to the repository after every change and tell my owner, so it can refresh.

## Collaborators: 

- `NTTask`: my model.
- `NTTaskRepository`: saves the task.
- `NTTaskItemsPresenter`: the List tab.
- `NTTaskReader` / `NTTaskWriter`: the Text tab.

## Public API and Key Messages

- `NTTaskEditorPresenter newApplication: anApplication model: aTask`, then `repository:`
- `whenTaskSavedDo: aBlock`, `whenNewListRequestedDo: aBlock` (New list and Cmd+N; by default `startNewList`)
- `renameTo:`, `applyProject`, `toggleAbandon`, `showListPage`, `showTextPage`, `saveTask`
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

- The Save button below the text and Cmd+S (the accept key of the text editor, announced by Spec as a submit) save what was typed: the project and id typed without Enter, then the text (`save`). Saving never renames the task list shown.
- Tab goes from the title to the project, then to the text (`focusOrder`; my owners include me in theirs: `NTTasksPresenter` and `NT3NoteTakerPresenter>>#presentersInFocusOrder`). The id field is reached with the mouse.
- The project field completes the name being typed with the projects of the task lists (`projectCompletion`, `NTTaskRepository>>#allProjects`), matching any part of their name, ignoring case.
- The status label is empty while the task list is open; it says Finished (all items done) or Abandoned.
- The id is what notes use to refer to the task list: its title by default. An empty id gives back the title; an id of another task list is refused, and the error line says so.
- Without task list shown, the fields stay editable and Save creates a task list from them (`createTaskFromFields`); a name is needed. The text has a Save item in its context menu.
- Two modes, so that Save always means ""save what I see"": with a task list shown, its name is read only and Rename… asks a new one (`renameList`, `renameTo:`); without task list shown, the mode line (`modeLabel`) says a new task list is being written, the name is editable and Save creates it.
- New list (left of the name) and Cmd+N switch to the new task list mode: the pending text of the task list shown is saved first, the editor empties and the name field takes the focus (`startNewList`, or the block of my owner).
"
Class {
	#name : 'NTTaskEditorPresenter',
	#superclass : 'SpPresenterWithModel',
	#instVars : [
		'repository',
		'titleInput',
		'statusLabel',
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
		'projectInput',
		'idInput',
		'newListButton',
		'renameButton',
		'modeLabel',
		'newListBlock',
		'isHeaderOutside'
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
NTTaskEditorPresenter >> applyId [
	"Apply the id typed in its field (Enter) and save"

	self model ifNil: [ ^ self ].
	self takeTypedId ifTrue: [ self saveTask ]
]

{ #category : 'actions' }
NTTaskEditorPresenter >> applyPendingText [
	"Apply what was typed and not saved yet: the title and the project typed without Enter, then the text of the Text tab, and save the task.
	Answer #saved, #unchanged when there was nothing to apply, or #invalid when the text cannot be read: the error is then shown and the edit stays pending"

	| fieldsChanged |
	self model ifNil: [ ^ #unchanged ].
	fieldsChanged := self takeTypedFields.
	self hasPendingText ifFalse: [
			fieldsChanged ifFalse: [ ^ #unchanged ].
			self saveTask.
			^ #saved ].
	self readTextIfInvalid: [ ^ #invalid ].
	^ #saved
]

{ #category : 'actions' }
NTTaskEditorPresenter >> applyProject [
	"An empty project removes the task from its project: it goes to Unsorted."

	| project |
	self model ifNil: [ ^ self ].
	project := projectInput text asString trimBoth.
	self model project: (project ifEmpty: [ nil ]).
	self saveTask
]

{ #category : 'initialization' }
NTTaskEditorPresenter >> beHeaderOutside [
	"My owner shows my headerLayout itself, in its top row: I leave it out of my layout"

	isHeaderOutside := true.
	self layout: self defaultLayout
]

{ #category : 'initialization' }
NTTaskEditorPresenter >> connectPresenters [

	projectInput whenSubmitDo: [ :text | self applyProject ].
	idInput whenSubmitDo: [ :text | self applyId ].
	itemsPresenter whenItemsChangedDo: [ self saveTask ].
	notebook whenSelectedPageChangedDo: [ :page | self pageChangedTo: page ].
	"Cmd+S is the accept key of the text editor: Spec announces it as a submit"
	textPresenter whenSubmitDo: [ :text | self save ]
]

{ #category : 'actions' }
NTTaskEditorPresenter >> createTaskFromFields [
	"Create a task list from the name, project, id and text typed in the empty editor, and save it. A name is needed"

	| title project id text |
	repository ifNil: [ ^ self ].
	title := titleInput text asString trimBoth.
	title ifEmpty: [
			errorLabel label: 'Give the task list a name to create it'.
			^ titleInput takeKeyboardFocus ].
	[ NTTaskReader read: textPresenter text asString ]
		on: NTTaskParseError
		do: [ :error | ^ self showError: error ].
	project := projectInput text.
	id := idInput text.
	text := textPresenter text.
	self model: (repository newTaskTitled: title).
	projectInput text: project.
	idInput text: id.
	textPresenter text: text.
	self applyPendingText = #saved ifFalse: [ self saveTask ]
]

{ #category : 'layout' }
NTTaskEditorPresenter >> defaultLayout [

	| column |
	column := SpBoxLayout newTopToBottom
		          spacing: 4;
		          yourself.
	isHeaderOutside == true ifFalse: [ column add: self headerLayout expand: false ].
	^ column
		  add: modeLabel expand: false;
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

{ #category : 'layout' }
NTTaskEditorPresenter >> headerLayout [
	"Answer the row of New list, the name, Rename, the project, the id and the status. The project and id fields say what they are by their placeholder and help. My owner can show this row outside of me: see beHeaderOutside"

	^ SpBoxLayout newLeftToRight
		  spacing: 4;
		  add: newListButton width: 24;
		  add: titleInput;
		  add: renameButton width: 24;
		  add: projectInput width: 150;
		  add: idInput width: 150;
		  add: statusLabel width: 80;
		  yourself
]

{ #category : 'accessing' }
NTTaskEditorPresenter >> idInput [

	^ idInput
]

{ #category : 'initialization' }
NTTaskEditorPresenter >> initializePresenters [

	savedBlock := [ :task |  ].
	newListBlock := [ self startNewList ].
	isShowingText := false.
	isSwitchingPage := false.
	newListButton := self newButton
		                 icon: (self iconNamed: #add);
		                 help: 'Start a new task list (Cmd+N): the editor empties, type its name, project and text, then Save';
		                 action: [ newListBlock value ];
		                 yourself.
	titleInput := self newTextInput
		              placeholder: 'Task list name';
		              yourself.
	renameButton := self newButton
		                icon: (self iconNamed: #edit);
		                help: 'Rename the task list shown: its name is read only, so that saving never renames it';
		                action: [ self renameList ];
		                yourself.
	modeLabel := self newLabel.
	projectInput := self newTextInput
		                placeholder: 'Project';
		                help: 'The project of the task list; empty puts it in Unsorted';
		                entryCompletion: self projectCompletion;
		                yourself.
	idInput := self newTextInput
		           placeholder: 'Id, to link from notes';
		           help: 'The id notes use to refer to this task list, its title by default';
		           yourself.
	statusLabel := self newLabel.
	itemsPresenter := self instantiate: NTTaskItemsPresenter.
	textPresenter := self newText
		                 placeholder: self class textConvention;
		                 help: self class textConvention;
		                 yourself.
	textPresenter actions: (SpActionGroup new
			 add: (SpAction new
					  name: 'Save';
					  description: 'Save the task list (Cmd+S)';
					  action: [ self save ];
					  yourself);
			 add: (SpAction new
					  name: 'New task list';
					  description: 'Start a new task list (Cmd+N)';
					  shortcutKey: $n meta;
					  action: [ newListBlock value ];
					  yourself);
			 yourself).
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
		add: titleInput;
		add: projectInput;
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

{ #category : 'accessing' }
NTTaskEditorPresenter >> modeLabel [

	^ modeLabel
]

{ #category : 'initialization' }
NTTaskEditorPresenter >> modelChanged [

	self updatePresenter
]

{ #category : 'accessing' }
NTTaskEditorPresenter >> newListButton [

	^ newListButton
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

{ #category : 'initialization' }
NTTaskEditorPresenter >> projectCompletion [
	"Complete the project being typed with the projects of the other task lists, matching any part of their name, ignoring case"

	^ EntryCompletion new
		  dataSourceBlock: [ :text | self projectsMatching: text ];
		  filterBlock: [ :project :text | true ];
		  chooseBlock: [ :project | projectInput text: project ];
		  yourself
]

{ #category : 'accessing' }
NTTaskEditorPresenter >> projectInput [

	^ projectInput
]

{ #category : 'private' }
NTTaskEditorPresenter >> projectsMatching: aString [
	"Answer the existing projects whose name includes aString, ignoring case; all of them when aString is empty"

	| typed |
	repository ifNil: [ ^ #(  ) ].
	typed := aString asString trimBoth.
	^ repository allProjects select: [ :each | typed isEmpty or: [ each includesSubstring: typed caseSensitive: false ] ]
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
	"Show the model again on the Text tab after it changed elsewhere (the List tab, a view), unless the tab holds an edit"

	self hasPendingText ifFalse: [ self showModelText ]
]

{ #category : 'accessing' }
NTTaskEditorPresenter >> renameButton [

	^ renameButton
]

{ #category : 'actions' }
NTTaskEditorPresenter >> renameList [
	"Ask a new name for the task list shown and rename it"

	| name |
	self model ifNil: [ ^ self ].
	name := self application newRequest
		        title: 'Rename task list';
		        label: 'New name';
		        text: self model title;
		        openModal.
	name ifNotNil: [ self renameTo: name ]
]

{ #category : 'actions' }
NTTaskEditorPresenter >> renameTo: aString [
	"Rename the task list shown and save it. An empty name is ignored"

	| title |
	self model ifNil: [ ^ self ].
	title := aString trimBoth.
	(title isEmpty or: [ title = self model title ]) ifTrue: [ ^ self ].
	self model title: title.
	titleInput text: title.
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
NTTaskEditorPresenter >> save [
	"Save what was typed: the name, project and id changed without Enter, and the text of the Text tab (Save button, Cmd+S, menu of the text).
	Without task list shown, create one from what was typed"

	self model ifNil: [ ^ self createTaskFromFields ].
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
	self updateStatus.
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
	textPresenter text: shownText
]

{ #category : 'actions' }
NTTaskEditorPresenter >> showTextPage [

	notebook selectPage: textPage
]

{ #category : 'actions' }
NTTaskEditorPresenter >> startNewList [
	"Empty the editor for a new task list, created when it is saved. The edit of the task list shown is saved first; when its text cannot be read, the editor stays on it"

	self applyPendingText = #invalid ifTrue: [ ^ self ].
	self model: nil.
	titleInput takeKeyboardFocus
]

{ #category : 'accessing' }
NTTaskEditorPresenter >> statusLabel [

	^ statusLabel
]

{ #category : 'private - pages' }
NTTaskEditorPresenter >> switchToPage: aPage [
	"Select aPage without reacting to the change."

	isSwitchingPage := true.
	[ notebook selectPage: aPage ] ensure: [ isSwitchingPage := false ].
	isShowingText := aPage = textPage
]

{ #category : 'private' }
NTTaskEditorPresenter >> takeTypedFields [
	"Put the project and the id typed in their fields into the model, without saving it; answer whether one of them changed. The name is not taken: it is read only, Rename changes it.
	An empty id gives back the title as id; an id of another task list is refused and said in the error line"

	| project changed |
	changed := false.
	project := projectInput text asString trimBoth ifEmpty: [ nil ].
	project ~= self model project ifTrue: [
			self model project: project.
			changed := true ].
	self takeTypedId ifTrue: [ changed := true ].
	^ changed
]

{ #category : 'private' }
NTTaskEditorPresenter >> takeTypedId [
	"Put the id typed in its field into the model; answer whether it changed. An empty id gives back the title as id. An id of another task list is refused: the field shows the id of the model again and the error line says why"

	| typed |
	typed := idInput text asString trimBoth ifEmpty: [ self model title ].
	typed = self model id ifTrue: [ ^ false ].
	(repository isNotNil and: [ repository isId: typed takenBy: self model ]) ifTrue: [
			errorLabel label: ('Another task list has the id {1}' format: { typed printString }).
			idInput text: self model id.
			^ false ].
	self model id: typed.
	idInput text: typed.
	^ true
]

{ #category : 'accessing' }
NTTaskEditorPresenter >> textPresenter [

	^ textPresenter
]

{ #category : 'accessing' }
NTTaskEditorPresenter >> titleInput [

	^ titleInput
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
	"Show the title, project, id, items and status of the model.
	With a model, its name is read only: Rename changes it, so that saving never renames. Without model the editor is a new task list: the name is editable, the mode line says so, and Save creates the list"

	| task |
	task := self model.
	titleInput text: (task ifNil: [ '' ] ifNotNil: [ task title ]).
	titleInput editable: task isNil.
	renameButton enabled: task isNotNil.
	modeLabel label:
		(task ifNil: [ 'New task list, not saved yet: type its name, project and text, then Save (Cmd+S) creates it' ] ifNotNil: [ '' ]).
	projectInput text: ((task ifNotNil: [ task project ]) ifNil: [ '' ]).
	idInput text: (task ifNil: [ '' ] ifNotNil: [ task id ]).
	itemsPresenter model: task.
	errorLabel label: ''.
	self updateStatus
]

{ #category : 'updating' }
NTTaskEditorPresenter >> updatePresenter [
	"Show the model on the Text tab, the default one. Pending Text edits are applied by my owner before it changes my model: see applyPendingText"

	self updateFields.
	self switchToPage: textPage.
	self showModelText
]

{ #category : 'updating' }
NTTaskEditorPresenter >> updateStatus [
	"The status label only says when the task list is no longer open: Finished (all its items are done) or Abandoned"

	| task |
	task := self model.
	statusLabel label: ((task isNil or: [ task isOpen ])
			 ifTrue: [ '' ]
			 ifFalse: [ task status asString capitalized ])
]

{ #category : 'initialization' }
NTTaskEditorPresenter >> whenNewListRequestedDo: aBlock [
	"aBlock is run by New list and Cmd+N, instead of emptying the editor myself: my owner also unselects the task list"

	newListBlock := aBlock
]

{ #category : 'actions' }
NTTaskEditorPresenter >> whenTaskSavedDo: aBlock [

	savedBlock := aBlock
]
