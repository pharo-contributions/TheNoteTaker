"
I am the tasks pane: the views and the tree of projects and tasks on the left; on the right, the editor of the selected task or the items of the selected view.

```
Views
  Today  1                 │
Tasks                     │ Pharo 14 release   project: Pharo   open   [Abandon]
 ├─ Pharo                 │ [List | Text]
 │   ├─ Fix CI       0/4  │ ...
 │   └─ Release      2/3  │
 ├─ Unsorted              │
 └─ Finished / Abandoned  │
     ├─ ✓ Move office     │
     └─ ✗ Old grant       │
```

## Responsibility:

- I show the open tasks grouped by project (alphabetically, then Unsorted), then the special Finished / Abandoned project.
- I create, delete and reload tasks through my toolbar.
- I show the selected task in an `NTTaskEditorPresenter` and refresh the tree when the editor saves a task.
- I list the views with the number of items they select today, show the selected view in an `NTItemViewPresenter`, and create, edit and delete views with an `NTItemViewFormPresenter` (views.md is saved at once).
- Selecting a task unselects the view and the other way round; double-clicking an item of a view selects its task.
- Before another task or a view is selected, the pending Text edit of the editor is applied (`applyPendingText`); when its text cannot be read, the edited task is selected again and the editor shows the error.

## Collaborators: 

- `NTTaskRepository`: my model.
- `NTTaskEditorPresenter`: edits and saves the selected task.
- `NTItemViewPresenter`, `NTItemViewFormPresenter`: show and edit views.

## Public API and Key Messages

- `NTTasksPresenter newApplication: anApplication model: aRepository`
- `selectTask:`, `selectedTask`, `newTaskTitled:`, `deleteSelectedTask`, `refresh`
- `roots`, `childrenOf:`, `displayStringOf:` (what the tree shows)
- `selectView:`, `selectedView`, `viewFormOn:`, `deleteSelectedView`, `displayStringOfView:`, `detailPresenter`

See `NTTasksPresenter class >> #exampleInMemory`.

## Internal Representation

- `toolbar`: an `SpToolbarPresenter`; `taskTree`: an `SpTreePresenter` whose roots are project names (Strings) and whose children are `NTTask`s; `editor`: an `NTTaskEditorPresenter`.
- `viewsLabel`, `viewsList`: the views of the repository; `viewPresenter`: an `NTItemViewPresenter`.
- `detailLayout`: the box on the right, holding `editor` or `viewPresenter`.

## Toolbar, menu and search

- The toolbar starts with Notes, which runs the block given by `whenNotesRequestedDo:` (the note taker shows its notes).
- The context menu of the task lists (`taskListActions`): New task list empties the editor (`startNewTask`), and Save creates the list from what was typed; Abandon or Reopen the selected list (`toggleAbandonSelectedTask`).
- The search bar under the tree keeps the task lists whose name, project, id or text includes the searched text, ignoring case (`matchesSearch:`).
"
Class {
	#name : 'NTTasksPresenter',
	#superclass : 'SpPresenterWithModel',
	#instVars : [
		'toolbar',
		'viewsLabel',
		'viewsList',
		'taskTree',
		'editor',
		'viewPresenter',
		'detailLayout',
		'isApplyingText',
		'searchInput',
		'notesBlock',
		'newViewButton',
		'editViewButton',
		'deleteViewButton',
		'deleteTaskButton',
		'reloadButton',
		'headerHolder'
	],
	#category : 'TheNoteTaker-Tasks-UI',
	#package : 'TheNoteTaker-Tasks-UI'
}

{ #category : 'examples' }
NTTasksPresenter class >> exampleInMemory [

	<sampleInstance>
	| application |
	application := NTTasksApplication new.
	application repository: NTTasksApplication demoRepository.
	^ self newApplication: application model: application repository
]

{ #category : 'actions' }
NTTasksPresenter >> applyPendingText [
	"Apply the pending edit of the Text tab of the editor. Answer false when its text cannot be read: the editor then shows the error.
	When the edit is saved, the tree and the views are refreshed afterwards, keeping the selection then made"

	| result |
	isApplyingText := true.
	result := [ editor applyPendingText ] ensure: [ isApplyingText := false ].
	result = #saved ifTrue: [
			self application defer: [
					self refreshKeeping: self selectedTask.
					self refreshViews ] ].
	^ result ~= #invalid
]

{ #category : 'tree' }
NTTasksPresenter >> childrenOf: aNode [

	| tasks |
	aNode isString ifFalse: [ ^ #(  ) ].
	tasks := aNode = NTTask closedProjectName
		         ifTrue: [ self model closedTasks ]
		         ifFalse: [ self model openTasksInProject: aNode ].
	^ tasks select: [ :each | self matchesSearch: each ]
]

{ #category : 'initialization' }
NTTasksPresenter >> connectPresenters [

	taskTree whenSelectionChangedDo: [ :selection | self taskSelected: (self taskIn: selection selectedItem) ].
	viewsList whenSelectionChangedDo: [ :selection | self viewSelected: selection selectedItem ].
	editor whenTaskSavedDo: [ :task | "while a pending Text edit is applied, the selection is changing: the tree is refreshed afterwards"
			isApplyingText == true ifFalse: [
					self refreshKeeping: task.
					self refreshViews ] ].
	editor whenNewListRequestedDo: [ self startNewTask ].
	viewPresenter whenTaskRequestedDo: [ :task | self selectTask: task ].
	viewPresenter whenItemsChangedDo: [
			editor refreshText.
			self refreshKeeping: nil.
			self refreshViews ].
	searchInput whenTextChangedDo: [ self refreshKeeping: self selectedTask ]
]

{ #category : 'layout' }
NTTasksPresenter >> defaultLayout [

	^ SpBoxLayout newTopToBottom
		  add: (SpBoxLayout newLeftToRight
				   spacing: 4;
				   add: toolbar expand: false;
				   add: headerHolder;
				   yourself)
		  expand: false;
		  add: (SpPanedLayout newLeftToRight
				   positionOfSlider: 30 percent;
				   add: (SpBoxLayout newTopToBottom
						    spacing: 4;
						    add: 'Task lists' expand: false;
						    add: taskTree;
						    add: searchInput expand: false;
						    add: (self smallButtonsRow: { deleteTaskButton. reloadButton }) expand: false;
						    add: viewsLabel expand: false;
						    add: viewsList height: 140;
						    add: (self smallButtonsRow: { newViewButton. editViewButton. deleteViewButton }) expand: false;
						    yourself);
				   add: detailLayout;
				   yourself);
		  yourself
]

{ #category : 'actions' }
NTTasksPresenter >> deleteSelectedTask [

	self selectedTask ifNotNil: [ :task |
			self model remove: task.
			editor model: nil.
			self refreshKeeping: nil ]
]

{ #category : 'views' }
NTTasksPresenter >> deleteSelectedView [

	self selectedView ifNotNil: [ :view |
			self model views remove: view.
			self model saveViews.
			viewsList unselectAll.
			self refreshViews.
			self showDetail: editor ]
]

{ #category : 'accessing' }
NTTasksPresenter >> deleteTaskButton [

	^ deleteTaskButton
]

{ #category : 'accessing' }
NTTasksPresenter >> deleteViewButton [

	^ deleteViewButton
]

{ #category : 'accessing' }
NTTasksPresenter >> detailPresenter [
	"Answer the presenter shown on the right: the task editor or the view presenter."

	^ detailLayout presenters first
]

{ #category : 'tree' }
NTTasksPresenter >> displayStringOf: aNode [

	aNode isString ifTrue: [ ^ aNode ].
	aNode isFinished ifTrue: [ ^ '✓ ' , aNode title ].
	aNode isAbandoned ifTrue: [ ^ '× ' , aNode title ].
	^ '{1}  {2}/{3}' format: {
			  aNode title.
			  aNode doneCount.
			  aNode itemCount }
]

{ #category : 'views' }
NTTasksPresenter >> displayStringOfView: aView [
	"The name of the view and the number of items it selects today."

	^ '{1}  {2}' format: {
			  aView name.
			  (aView entriesIn: self model on: self application today) size }
]

{ #category : 'accessing' }
NTTasksPresenter >> editViewButton [

	^ editViewButton
]

{ #category : 'accessing' }
NTTasksPresenter >> editor [

	^ editor
]

{ #category : 'accessing' }
NTTasksPresenter >> headerHolder [

	^ headerHolder
]

{ #category : 'initialization' }
NTTasksPresenter >> initializePresenters [

	toolbar := self newTasksToolbar.
	viewsLabel := self newLabel.
	viewsList := self newList
		             display: [ :view | self displayStringOfView: view ];
		             yourself.
	taskTree := self newTree
		            children: [ :node | self childrenOf: node ];
		            display: [ :node | self displayStringOf: node ];
		            actions: self taskListActions;
		            yourself.
	deleteTaskButton := self viewButtonIcon: #remove help: 'Delete the selected task list' action: [ self requestDeleteSelectedTask ].
	reloadButton := self viewButtonIcon: #refresh help: 'Reload the task lists from their folder' action: [ self reload ].
	"small icon buttons below the views, like the buttons below the notes list"
	newViewButton := self viewButtonIcon: #add help: 'New view' action: [ self requestNewView ].
	editViewButton := self viewButtonIcon: #edit help: 'Edit the selected view' action: [ self requestEditSelectedView ].
	deleteViewButton := self viewButtonIcon: #remove help: 'Delete the selected view' action: [ self requestDeleteSelectedView ].
	searchInput := self newSearchInput
		               placeholder: 'Search the task lists';
		               yourself.
	editor := self instantiate: NTTaskEditorPresenter.
	"the first model: of a presenter without model does not update it: give it one, so that each task selected is shown"
	editor model: nil.
	"the header of the editor (New list, name, project, id) goes in my top row, after the Notes button; it is shown only while the editor is"
	editor beHeaderOutside.
	headerHolder := SpBoxLayout newLeftToRight
		                add: editor headerLayout;
		                yourself.
	viewPresenter := self instantiate: NTItemViewPresenter.
	"Tab goes through the task lists, their search, the views, then the editor (title, project, text)"
	self focusOrder
		add: taskTree;
		add: searchInput;
		add: viewsList;
		add: editor.
	detailLayout := SpBoxLayout newTopToBottom
		                add: editor;
		                yourself
]

{ #category : 'initialization' }
NTTasksPresenter >> initializeWindow: aWindowPresenter [

	super initializeWindow: aWindowPresenter.
	aWindowPresenter
		title: 'Tasks';
		initialExtent: 1000 @ 600
]

{ #category : 'tree' }
NTTasksPresenter >> matchesSearch: aTask [
	"Answer whether aTask has the searched text in its name, project, id or text, ignoring case"

	| searched |
	searched := self searchedText.
	searched ifEmpty: [ ^ true ].
	^ {
		  aTask title.
		  aTask project.
		  aTask id.
		  (NTTaskWriter writeItemsOf: aTask) } anySatisfy: [ :each |
		  each isNotNil and: [ each includesSubstring: searched caseSensitive: false ] ]
]

{ #category : 'initialization' }
NTTasksPresenter >> modelChanged [

	self updatePresenter
]

{ #category : 'actions' }
NTTasksPresenter >> newTaskTitled: aString [
	"Create a task, show it and select it. Answer it, or nil when the title is empty."

	| title task |
	title := aString asString trimBoth.
	title ifEmpty: [ ^ nil ].
	task := self model newTaskTitled: title.
	self refreshKeeping: task.
	^ task
]

{ #category : 'initialization' }
NTTasksPresenter >> newTasksToolbar [

	^ self newToolbar
		  add: (self newToolbarButton
				   icon: (self iconNamed: #page);
				   help: 'Switch to notes';
				   action: [ notesBlock ifNotNil: [ notesBlock value ] ];
				   yourself);
		  yourself
]

{ #category : 'accessing' }
NTTasksPresenter >> newViewButton [

	^ newViewButton
]

{ #category : 'tree' }
NTTasksPresenter >> refreshKeeping: aTask [
	"Rebuild the tree, for instance after a task moved to another project, and select aTask again."

	taskTree roots: self roots.
	taskTree expandAll.
	aTask ifNotNil: [ self selectTask: aTask ]
]

{ #category : 'views' }
NTTasksPresenter >> refreshViews [
	"Show the views and their counts again, keeping the selected view (found by name after a reload)."

	| selectedName |
	selectedName := viewsList selectedItem ifNotNil: [ :view | view name ].
	viewsList items: self model views views asArray.
	viewsLabel label: self viewsTitle.
	selectedName ifNotNil: [ (self model views viewNamed: selectedName) ifNotNil: [ :view | self selectView: view ] ]
]

{ #category : 'actions' }
NTTasksPresenter >> reload [
	"Read the task files and views.tasks.md again, for instance after a git pull."

	| selected |
	selected := self selectedTask.
	self model reload.
	editor model: nil.
	self refreshViews.
	self refreshKeeping:
		(selected ifNotNil: [ self model tasks detect: [ :each | each fileReference = selected fileReference ] ifNone: [ nil ] ])
]

{ #category : 'accessing' }
NTTasksPresenter >> reloadButton [

	^ reloadButton
]

{ #category : 'actions' }
NTTasksPresenter >> requestDeleteSelectedTask [

	self selectedTask ifNil: [ ^ self ] ifNotNil: [ :task |
			(self application newConfirm
				 title: 'Delete task list';
				 message: ('Delete the task list {1} and its file?' format: { task title printString });
				 openModal) ifTrue: [ self deleteSelectedTask ] ]
]

{ #category : 'views' }
NTTasksPresenter >> requestDeleteSelectedView [

	self selectedView ifNotNil: [ :view |
			(self application newConfirm
				 title: 'Delete view';
				 label: ('Delete the view {1}? Its items are not changed.' format: { view name printString });
				 openModal) ifTrue: [ self deleteSelectedView ] ]
]

{ #category : 'views' }
NTTasksPresenter >> requestEditSelectedView [

	self selectedView ifNotNil: [ :view | (self viewFormOn: view) openDialog ]
]

{ #category : 'views' }
NTTasksPresenter >> requestNewView [

	(self viewFormOn: nil) openDialog
]

{ #category : 'tree' }
NTTasksPresenter >> roots [
	"Answer the project names of the open tasks, then the special project when some tasks are closed; while searching, only those with a matching task list"

	| repository roots |
	repository := self model ifNil: [ ^ #(  ) ].
	roots := repository closedTasks
		         ifEmpty: [ repository projectNames ]
		         ifNotEmpty: [ repository projectNames copyWith: NTTask closedProjectName ].
	self searchedText ifEmpty: [ ^ roots ].
	^ roots select: [ :each | (self childrenOf: each) isNotEmpty ]
]

{ #category : 'accessing' }
NTTasksPresenter >> searchInput [

	^ searchInput
]

{ #category : 'tree' }
NTTasksPresenter >> searchedText [

	^ searchInput ifNil: [ '' ] ifNotNil: [ searchInput text asString trimBoth ]
]

{ #category : 'private' }
NTTasksPresenter >> selectAgainEditedTask [
	"The Text edit of the task shown cannot be read: select that task again and keep its editor on the right.
	The tree and the list ignore selection changes made while they announce one, so this is deferred"

	self application defer: [
			viewsList unselectAll.
			editor model ifNotNil: [ :task | self selectTask: task ].
			self showDetail: editor ]
]

{ #category : 'actions' }
NTTasksPresenter >> selectTask: aTask [
	"Select aTask in the tree, under its project or under the special project when it is closed. selectPath: is used because selectPathByItems: waits until the tree is displayed."

	| project path |
	project := aTask isClosed
		           ifTrue: [ NTTask closedProjectName ]
		           ifFalse: [ aTask projectName ].
	path := taskTree pathIndexOf: {
			        project.
			        aTask }.
	(path includes: 0) ifTrue: [ ^ self ].
	taskTree expandPath: path allButLast.
	taskTree selectPath: path
]

{ #category : 'views' }
NTTasksPresenter >> selectView: aView [

	viewsList selectItem: aView
]

{ #category : 'accessing' }
NTTasksPresenter >> selectedProject [
	"Answer the project of the task list selected, or the project selected, or nil (no project, or the closed task lists)"

	| node |
	node := taskTree selectedItem ifNil: [ ^ nil ].
	node isString ifFalse: [ ^ node project ].
	^ (node = NTTask unsortedProjectName or: [ node = NTTask closedProjectName ])
		  ifTrue: [ nil ]
		  ifFalse: [ node ]
]

{ #category : 'actions' }
NTTasksPresenter >> selectedTask [

	^ self taskIn: taskTree selectedItem
]

{ #category : 'views' }
NTTasksPresenter >> selectedView [

	^ viewsList selectedItem
]

{ #category : 'private' }
NTTasksPresenter >> showDetail: aPresenter [
	"Show aPresenter on the right; the header of the editor, in my top row, is shown only with the editor"

	self detailPresenter == aPresenter ifTrue: [ ^ self ].
	detailLayout
		removeAll;
		add: aPresenter.
	headerHolder removeAll.
	aPresenter == editor ifTrue: [ headerHolder add: editor headerLayout ]
]

{ #category : 'actions' }
NTTasksPresenter >> showTaskList: aTask [
	"Select aTask in the tree, clearing the search when it hides aTask"

	(self matchesSearch: aTask) ifFalse: [ searchInput text: '' ].
	self refreshKeeping: aTask
]

{ #category : 'layout' }
NTTasksPresenter >> smallButtonsRow: buttons [
	"Answer a row of small icon buttons, as below the notes list"

	| row |
	row := SpBoxLayout newLeftToRight
		       spacing: 2;
		       yourself.
	buttons do: [ :each |
		row add: each withConstraints: [ :constraints |
			constraints
				expand: false;
				width: 24 ] ].
	^ row
]

{ #category : 'actions' }
NTTasksPresenter >> startNewTask [
	"Empty the editor for a new task list, created when it is saved, in the project of the task list or project selected; the edit of the task list shown is applied first"

	| project |
	project := self selectedProject.
	self applyPendingText ifFalse: [ ^ self ].
	taskTree unselectAll.
	editor model: nil.
	editor projectInput text: (project ifNil: [ '' ]).
	self showDetail: editor.
	editor titleInput takeKeyboardFocus
]

{ #category : 'tree' }
NTTasksPresenter >> taskIn: aNode [

	^ (aNode isNil or: [ aNode isString ])
		  ifTrue: [ nil ]
		  ifFalse: [ aNode ]
]

{ #category : 'initialization' }
NTTasksPresenter >> taskListActions [
	"The context menu of the task lists: create one, abandon or reopen the selected one"

	^ SpActionGroup new
		  add: (SpAction new
				   name: 'New task list';
				   description: 'Empty the editor: type a name, a project and the text, then Save';
				   action: [ self startNewTask ];
				   yourself);
		  add: (SpAction new
				   name: 'Abandon';
				   action: [ self toggleAbandonSelectedTask ];
				   actionVisible: [ self selectedTask isNotNil and: [ self selectedTask isOpen ] ];
				   yourself);
		  add: (SpAction new
				   name: 'Reopen';
				   action: [ self toggleAbandonSelectedTask ];
				   actionVisible: [ self selectedTask isNotNil and: [ self selectedTask isAbandoned ] ];
				   yourself);
		  yourself
]

{ #category : 'actions' }
NTTasksPresenter >> taskSelected: aTaskOrNil [
	"Selecting a project shows no task but keeps a selected view on the right.
	The pending Text edit of the task shown is applied first; when its text cannot be read, that task is selected again.
	The focus stays in the tree, to move through it with the arrow keys: only New task list moves it to the name"

	aTaskOrNil == editor model ifFalse: [
			self applyPendingText ifFalse: [ ^ self selectAgainEditedTask ].
			editor model: aTaskOrNil ].
	aTaskOrNil ifNil: [ ^ self ].
	viewsList unselectAll.
	self showDetail: editor
]

{ #category : 'accessing' }
NTTasksPresenter >> taskTree [

	^ taskTree
]

{ #category : 'actions' }
NTTasksPresenter >> toggleAbandonSelectedTask [
	"Abandon the selected task list, or reopen it when it was abandoned"

	self selectedTask ifNil: [ ^ self ].
	editor model == self selectedTask ifFalse: [ editor model: self selectedTask ].
	editor toggleAbandon
]

{ #category : 'initialization' }
NTTasksPresenter >> toolbarButton: aLabel icon: anIconName action: aBlock [

	^ self newToolbarButton
		  label: aLabel;
		  icon: (self iconNamed: anIconName);
		  action: aBlock;
		  yourself
]

{ #category : 'updating' }
NTTasksPresenter >> updatePresenter [

	editor repository: self model.
	viewPresenter repository: self model.
	self refreshViews.
	self refreshKeeping: nil
]

{ #category : 'views' }
NTTasksPresenter >> viewAccepted: aView [

	self model saveViews.
	self refreshViews.
	self selectView: aView.
	viewPresenter refresh
]

{ #category : 'initialization' }
NTTasksPresenter >> viewButtonIcon: anIconName help: aString action: aBlock [
	"Answer a small icon button for the bar below the views"

	^ self newButton
		  icon: (self iconNamed: anIconName);
		  help: aString;
		  action: aBlock;
		  yourself
]

{ #category : 'views' }
NTTasksPresenter >> viewFormOn: aViewOrNil [
	"Answer the form that creates a view (nil) or edits aViewOrNil; once accepted, the views are saved."

	^ (NTItemViewFormPresenter newApplication: self application model: aViewOrNil)
		  viewSet: self model views projectNames: self model projectNames;
		  whenAcceptedDo: [ :view | self viewAccepted: view ];
		  yourself
]

{ #category : 'accessing' }
NTTasksPresenter >> viewPresenter [

	^ viewPresenter
]

{ #category : 'views' }
NTTasksPresenter >> viewSelected: aViewOrNil [

	aViewOrNil ifNotNil: [ self applyPendingText ifFalse: [ ^ self selectAgainEditedTask ] ].
	viewPresenter model: aViewOrNil.
	aViewOrNil ifNil: [ ^ self ].
	viewPresenter refresh.
	taskTree unselectAll.
	self showDetail: viewPresenter
]

{ #category : 'accessing' }
NTTasksPresenter >> viewsLabel [

	^ viewsLabel
]

{ #category : 'accessing' }
NTTasksPresenter >> viewsList [

	^ viewsList
]

{ #category : 'views' }
NTTasksPresenter >> viewsTitle [

	^ self model viewsError ifNil: [ 'Views' ] ifNotNil: [ :error | 'Views ({1} not read: {2})' format: { NTTaskRepository viewsFileName. error messageText } ]
]

{ #category : 'events' }
NTTasksPresenter >> whenNotesRequestedDo: aBlock [
	"aBlock is run by the Notes button, to go back to the notes"

	notesBlock := aBlock
]
