"
Tests of the task presenters (TheNoteTaker-Tasks-UI), on an in-memory task repository.
"
Class {
	#name : 'NTTasksPresenterTest',
	#superclass : 'NTTaskUITestCase',
	#category : 'TheNoteTaker-Tasks-UI-Tests',
	#package : 'TheNoteTaker-Tasks-UI-Tests'
}

{ #category : 'helpers' }
NTTasksPresenterTest >> actionNamed: aString of: aPresenter [
	"Answer the action of the context menu of the task lists named aString"

	^ aPresenter taskTree actions allCommands detect: [ :each | each name = aString ]
]

{ #category : 'helpers' }
NTTasksPresenterTest >> deleteActionOf: aPresenter [

	^ self actionNamed: 'Delete…' of: aPresenter
]

{ #category : 'tests - views' }
NTTasksPresenterTest >> presenter [

	^ NTTasksPresenter newApplication: application model: repository
]

{ #category : 'tests - new layout' }
NTTasksPresenterTest >> testAbandonAndReopenFromTheTree [

	| presenter task |
	presenter := self presenter.
	task := presenter newTaskTitled: 'Week'.
	presenter toggleAbandonSelectedTask.
	self assert: task isAbandoned.
	presenter toggleAbandonSelectedTask.
	self assert: task isOpen
]

{ #category : 'tests - renaming' }
NTTasksPresenterTest >> testCancelledRenameKeepsTheName [

	| presenter task |
	task := self newTask: 'Fix CI' project: 'Pharo' items: #( 'a' ).
	presenter := self presenter.
	presenter selectTask: task.
	self requestOpenedBy: [ presenter requestRenameSelectedTask ].
	self assert: task title equals: 'Fix CI'
]

{ #category : 'tests' }
NTTasksPresenterTest >> testChildrenOfClosedProject [

	| presenter office |
	self newTask: 'Fix CI' project: 'Pharo' items: #( 'a' ).
	office := self finishedTask: 'Move office' project: 'Admin'.
	presenter := NTTasksPresenter newApplication: application model: repository.
	self assert: (presenter childrenOf: 'Finished / Abandoned') asArray equals: { office }
]

{ #category : 'tests' }
NTTasksPresenterTest >> testChildrenOfProject [

	| presenter ci |
	ci := self newTask: 'Fix CI' project: 'Pharo' items: #( 'a' ).
	self newTask: 'Write paper' project: 'Research' items: #(  ).
	presenter := NTTasksPresenter newApplication: application model: repository.
	self assert: (presenter childrenOf: 'Pharo') asArray equals: { ci }
]

{ #category : 'tests - links' }
NTTasksPresenterTest >> testContactLinkOfATaskListIsPassedOn [

	| presenter requested contacts |
	contacts := NTContactRepository on: FileSystem memory root / 'contacts'.
	contacts newContactNamed: 'Marcus Denker'.
	application contactsRepository: contacts.
	presenter := self presenter.
	presenter whenContactRequestedDo: [ :contact | requested := contact ].
	presenter editor links openLink: (NTContactLink id: 'marcus-denker' interval: (1 to: 23)).
	self assert: requested identicalTo: (contacts contactWithId: 'marcus-denker')
]

{ #category : 'tests - deleting' }
NTTasksPresenterTest >> testContextMenuDoesNotOfferToDeleteAProject [

	| presenter |
	self newTask: 'Fix CI' project: 'Pharo' items: #( 'a' ).
	presenter := self presenter.
	presenter taskTree selectPath: #( 1 ).
	self deny: (self deleteActionOf: presenter) isVisible
]

{ #category : 'tests - renaming' }
NTTasksPresenterTest >> testContextMenuDoesNotOfferToRenameAProject [

	| presenter |
	self newTask: 'Fix CI' project: 'Pharo' items: #( 'a' ).
	presenter := self presenter.
	presenter taskTree selectPath: #( 1 ).
	self deny: (self actionNamed: 'Rename…' of: presenter) isVisible
]

{ #category : 'tests - deleting' }
NTTasksPresenterTest >> testContextMenuOffersToDeleteTheSelectedList [

	| presenter task |
	task := self newTask: 'Fix CI' project: 'Pharo' items: #( 'a' ).
	presenter := self presenter.
	presenter selectTask: task.
	self assert: (self deleteActionOf: presenter) isVisible
]

{ #category : 'tests' }
NTTasksPresenterTest >> testDeleteSelectedTask [

	| presenter ci |
	ci := self newTask: 'Fix CI' project: 'Pharo' items: #( 'a' ).
	presenter := NTTasksPresenter newApplication: application model: repository.
	presenter selectTask: ci.
	presenter deleteSelectedTask.
	self deny: ci fileReference exists.
	self assert: presenter roots isEmpty.
	self assert: presenter editor model isNil
]

{ #category : 'tests - views' }
NTTasksPresenterTest >> testDeleteSelectedView [

	| presenter today |
	presenter := self presenter.
	today := repository views viewNamed: 'Today'.
	presenter selectView: today.
	presenter deleteSelectedView.
	self deny: (presenter viewsList items includes: today).
	self assert: (repository views viewNamed: 'Today') isNil.
	self deny: ((repository folder / 'views.tasks.md') contents includesSubstring: '"Today"').
	self assert: presenter detailPresenter identicalTo: presenter noListHint
]

{ #category : 'tests - deleting' }
NTTasksPresenterTest >> testDeletingFromTheContextMenuAsksFirst [

	| presenter task |
	task := self newTask: 'Fix CI' project: 'Pharo' items: #( 'a' ).
	presenter := self presenter.
	presenter selectTask: task.
	self requestOpenedBy: [ (self deleteActionOf: presenter) execute ].
	self assert: task fileReference exists
]

{ #category : 'tests' }
NTTasksPresenterTest >> testDisplayOfClosedTasks [

	| presenter office grant |
	office := self finishedTask: 'Move office' project: 'Admin'.
	grant := self newTask: 'Old grant' project: 'Research' items: #(  ).
	grant abandon.
	presenter := NTTasksPresenter newApplication: application model: repository.
	self assert: (presenter displayStringOf: office) equals: '✓ Move office'.
	self assert: (presenter displayStringOf: grant) equals: '× Old grant'
]

{ #category : 'tests' }
NTTasksPresenterTest >> testDisplayOfProjectAndOpenTask [

	| presenter ci |
	ci := self newTask: 'Fix CI' project: 'Pharo' items: #( 'a' 'b' ).
	ci items first markDoneOn: (self nov: 5).
	presenter := NTTasksPresenter newApplication: application model: repository.
	self assert: (presenter displayStringOf: 'Pharo') equals: 'Pharo'.
	self assert: (presenter displayStringOf: ci) equals: 'Fix CI  1/2'
]

{ #category : 'tests - moving' }
NTTasksPresenterTest >> testDroppingAListOnAListMovesItToItsProject [

	| presenter task other |
	task := self newTask: 'Fix CI' project: 'Pharo' items: #( 'a' ).
	other := self newTask: 'Write paper' project: 'Research' items: #( 'b' ).
	presenter := self presenter.
	presenter taskTree acceptDrop value: (self transferOf: { task } to: other).
	self assert: task project equals: 'Research'
]

{ #category : 'tests - moving' }
NTTasksPresenterTest >> testDroppingAListOnAProjectMovesIt [

	| presenter task |
	task := self newTask: 'Fix CI' project: 'Pharo' items: #( 'a' ).
	self newTask: 'Write paper' project: 'Research' items: #( 'b' ).
	presenter := self presenter.
	presenter taskTree acceptDrop value: (self transferOf: { task } to: 'Research').
	self assert: task project equals: 'Research'.
	self assert: ((self fileOf: task) includesSubstring: '"project" : "Research"').
	self assert: ((presenter childrenOf: 'Research') includes: task).
	self assert: presenter selectedTask identicalTo: task
]

{ #category : 'tests - moving' }
NTTasksPresenterTest >> testDroppingAListOnNoProjectRemovesItsProject [

	| presenter task |
	task := self newTask: 'Fix CI' project: 'Pharo' items: #( 'a' ).
	presenter := self presenter.
	presenter taskTree acceptDrop value: (self transferOf: { task } to: NTTask unsortedProjectName).
	self assert: task project isNil
]

{ #category : 'tests - moving' }
NTTasksPresenterTest >> testDroppingAProjectIsRefused [

	| presenter |
	self newTask: 'Fix CI' project: 'Pharo' items: #( 'a' ).
	self newTask: 'Write paper' project: 'Research' items: #( 'b' ).
	presenter := self presenter.
	self deny: (presenter taskTree wantsDrop value: (self transferOf: #( 'Pharo' ) to: 'Research'))
]

{ #category : 'tests - moving' }
NTTasksPresenterTest >> testDroppingOnTheFinishedListsIsRefused [

	| presenter task |
	task := self newTask: 'Fix CI' project: 'Pharo' items: #( 'a' ).
	presenter := self presenter.
	self deny: (presenter taskTree wantsDrop value: (self transferOf: { task } to: NTTask closedProjectName))
]

{ #category : 'tests - moving' }
NTTasksPresenterTest >> testDroppingOutsideTheRowsIsRefused [

	| presenter task |
	task := self newTask: 'Fix CI' project: 'Pharo' items: #( 'a' ).
	presenter := self presenter.
	self deny: (presenter taskTree wantsDrop value: (self transferOf: { task } to: nil))
]

{ #category : 'tests - moving' }
NTTasksPresenterTest >> testDroppingTheShownListUpdatesItsProjectInTheEditor [

	| presenter task |
	task := self newTask: 'Fix CI' project: 'Pharo' items: #( 'a' ).
	self newTask: 'Write paper' project: 'Research' items: #( 'b' ).
	presenter := self presenter.
	presenter selectTask: task.
	presenter taskTree acceptDrop value: (self transferOf: { task } to: 'Research').
	self assert: presenter editor header projectInput text equals: 'Research'
]

{ #category : 'tests - views' }
NTTasksPresenterTest >> testEditViewFromForm [

	| presenter form today |
	presenter := self presenter.
	today := repository views viewNamed: 'Today'.
	presenter selectView: today.
	form := presenter viewFormOn: today.
	form nameInput text: 'Now'.
	self assert: form accept.
	self assert: (presenter displayStringOfView: today) equals: 'Now  0'.
	self assert: presenter viewPresenter titleLabel label equals: 'Now  (0)'.
	self assert: ((repository folder / 'views.tasks.md') contents includesSubstring: '"Now"')
]

{ #category : 'tests' }
NTTasksPresenterTest >> testEditorSaveRefreshesTreeAndKeepsSelection [

	| presenter ci |
	ci := self newTask: 'Fix CI' project: 'Pharo' items: #( 'a' ).
	presenter := NTTasksPresenter newApplication: application model: repository.
	presenter selectTask: ci.
	presenter editor header projectInput text: 'Admin'.
	presenter editor header applyProject.
	self assert: presenter roots asArray equals: #( 'Admin' ).
	self assert: presenter selectedTask equals: ci
]

{ #category : 'tests' }
NTTasksPresenterTest >> testInvalidTextEditKeepsTheTask [

	| presenter release paper |
	release := self task: 'Release' project: 'Pharo' lines: #( '- [ ] notes' ).
	paper := self task: 'Paper' project: 'Research' lines: #( '- [ ] draft' ).
	presenter := self presenter.
	presenter selectTask: release.
	presenter editor textPresenter text: '- [ ] b @due(2026'.

	presenter selectTask: paper.

	self assert: presenter editor model identicalTo: release.
	self assert: presenter editor textPresenter text asString equals: '- [ ] b @due(2026'.
	self assert: release items size equals: 1
]

{ #category : 'tests - moving' }
NTTasksPresenterTest >> testListCanBeDroppedOnAProjectOrAList [

	| presenter task other |
	task := self newTask: 'Fix CI' project: 'Pharo' items: #( 'a' ).
	other := self newTask: 'Write paper' project: 'Research' items: #( 'b' ).
	presenter := self presenter.
	self assert: (presenter taskTree wantsDrop value: (self transferOf: { task } to: 'Research')).
	self assert: (presenter taskTree wantsDrop value: (self transferOf: { task } to: other)).
	self assert: (presenter taskTree wantsDrop value: (self transferOf: { task } to: NTTask unsortedProjectName))
]

{ #category : 'tests' }
NTTasksPresenterTest >> testNameIsJustAboveTheTextOfTheSelectedList [

	| presenter task |
	task := self newTask: 'Fix CI' project: 'Pharo' items: #( 'a' ).
	presenter := self presenter.
	presenter selectTask: task.
	self assert: presenter detailPresenter identicalTo: presenter editor.
	self assert: presenter editor layout children first identicalTo: presenter editor header.
	self assert: presenter editor header titleInput text equals: 'Fix CI'
]

{ #category : 'tests - new list' }
NTTasksPresenterTest >> testNewListFieldCreatesAndSelectsTheList [

	| presenter task |
	presenter := self presenter.
	presenter newListInput text: 'Groceries'.
	presenter createListFromInput.
	task := repository taskWithId: 'Groceries'.
	self assert: task project isNil.
	self assert: presenter selectedTask identicalTo: task.
	self assert: presenter editor model identicalTo: task.
	self assertEmpty: presenter newListInput text
]

{ #category : 'tests - new list' }
NTTasksPresenterTest >> testNewListFieldDoesNotChangeTheSelectedList [

	| presenter first |
	first := self newTask: 'First' project: 'Pharo' items: #( 'a' ).
	presenter := self presenter.
	presenter selectTask: first.
	presenter newListInput text: 'Second'.
	presenter createListFromInput.
	self assert: first title equals: 'First'.
	self assert: first project equals: 'Pharo'.
	self assert: first items size equals: 1
]

{ #category : 'tests - new list' }
NTTasksPresenterTest >> testNewListFieldInAnOpenWindowShowsTheEditor [

	| presenter |
	presenter := self presenter.
	presenter open.
	presenter newListInput text: 'Groceries'.
	presenter createListFromInput.
	self assert: presenter detailPresenter identicalTo: presenter editor
]

{ #category : 'tests - new list' }
NTTasksPresenterTest >> testNewListFieldSavesTheTextOfTheSelectedList [

	| presenter first |
	first := self newTask: 'First' project: 'Pharo' items: #( 'a' ).
	presenter := self presenter.
	presenter selectTask: first.
	presenter editor textPresenter text: '- a
- b'.
	presenter newListInput text: 'Second'.
	presenter createListFromInput.
	self assert: first items size equals: 2
]

{ #category : 'tests - new list' }
NTTasksPresenterTest >> testNewListFieldTakesTheProjectOfTheSelectedList [

	| presenter task |
	task := self newTask: 'Fix CI' project: 'Pharo' items: #( 'a' ).
	presenter := self presenter.
	presenter selectTask: task.
	presenter newListInput text: 'Release'.
	presenter createListFromInput.
	self assert: (repository taskWithId: 'Release') project equals: 'Pharo'
]

{ #category : 'tests - new list' }
NTTasksPresenterTest >> testNewListFieldWithoutNameCreatesNothing [

	| presenter count |
	presenter := self presenter.
	count := repository tasks size.
	presenter newListInput text: '   '.
	presenter createListFromInput.
	self assert: repository tasks size equals: count
]

{ #category : 'tests - new list' }
NTTasksPresenterTest >> testNewTaskListCommandKeepsTheSelectedList [
	"New task list (menu, Cmd+N, the + button) only goes to the new list field: the list shown stays"

	| presenter task |
	task := self newTask: 'Fix CI' project: 'Pharo' items: #( 'a' ).
	presenter := self presenter.
	presenter selectTask: task.
	presenter startNewTask.
	self assert: presenter selectedTask identicalTo: task.
	self assert: presenter editor model identicalTo: task
]

{ #category : 'tests' }
NTTasksPresenterTest >> testNewTaskTitled [

	| presenter task |
	presenter := NTTasksPresenter newApplication: application model: repository.
	task := presenter newTaskTitled: 'Buy milk'.
	self assert: (repository tasks includes: task).
	self assert: task fileReference exists.
	self assert: presenter selectedTask equals: task.
	self assert: (presenter roots includes: 'No project')
]

{ #category : 'tests' }
NTTasksPresenterTest >> testNewTaskWithEmptyTitleDoesNothing [

	| presenter |
	presenter := NTTasksPresenter newApplication: application model: repository.
	self assert: (presenter newTaskTitled: '  ') isNil.
	self assert: repository tasks isEmpty
]

{ #category : 'tests - views' }
NTTasksPresenterTest >> testNewViewFromForm [

	| presenter form |
	presenter := self presenter.
	form := presenter viewFormOn: nil.
	form nameInput text: 'Pharo only'.
	form projectsList selectItems: #( 'No project' ).
	self assert: form accept.
	self assert: presenter viewsList items last name equals: 'Pharo only'.
	self assert: presenter viewsList selectedItem name equals: 'Pharo only'.
	self assert: ((repository folder / 'views.tasks.md') contents includesSubstring: '"Pharo only"')
]

{ #category : 'tests' }
NTTasksPresenterTest >> testNoClosedProjectWithoutClosedTasks [

	| presenter |
	self newTask: 'Fix CI' project: 'Pharo' items: #( 'a' ).
	presenter := NTTasksPresenter newApplication: application model: repository.
	self assert: presenter roots asArray equals: #( 'Pharo' )
]

{ #category : 'tests' }
NTTasksPresenterTest >> testNotesButtonIsFirstAndRunsTheBlock [

	| presenter asked row |
	presenter := self presenter.
	asked := false.
	presenter whenNotesRequestedDo: [ asked := true ].
	row := presenter layout children first.
	self assert: row children first identicalTo: presenter notesButton.
	self assert: presenter notesButton help equals: 'Switch to notes'.
	presenter notesButton performAction.
	self assert: asked
]

{ #category : 'tests' }
NTTasksPresenterTest >> testOpenAndClose [

	| presenter window |
	self newTask: 'Fix CI' project: 'Pharo' items: #( 'a' ).
	presenter := NTTasksPresenter newApplication: application model: repository.
	window := presenter open.
	self assert: window isOpen.
	window close.
	self deny: window isOpen
]

{ #category : 'tests' }
NTTasksPresenterTest >> testReloadReadsNewFiles [

	| presenter |
	presenter := NTTasksPresenter newApplication: application model: repository.
	repository folder ensureCreateDirectory.
	repository folder / '2026-11-07_call.tasks.md' writeStreamDo: [ :stream | stream nextPutAll: '- [ ] Call Bob' ].
	presenter reload.
	self assert: presenter roots asArray equals: #( 'No project' )
]

{ #category : 'tests - views' }
NTTasksPresenterTest >> testReloadRereadsViews [

	| presenter |
	presenter := self presenter.
	repository folder ensureCreateDirectory.
	repository folder / 'views.tasks.md' writeStreamDo: [ :s | s nextPutAll: '{ "views" : [ { "name" : "Mine" } ] }' ].
	presenter reload.
	self assert: (presenter viewsList items collect: [ :each | each name ] as: Array) equals: #( 'Mine' )
]

{ #category : 'tests - renaming' }
NTTasksPresenterTest >> testRenameFromTheContextMenu [
	"The dialog starts with the current name; the links of the notes keep the id"

	| presenter task proposed |
	task := self newTask: 'Fix CI' project: 'Pharo' items: #( 'a' ).
	presenter := self presenter.
	presenter selectTask: task.
	SpWindowSimulateOpenModal
		value: [ :aDialog |
				proposed := aDialog presenter text.
				aDialog presenter text: 'Fix the CI'.
				aDialog presenter accept ]
		during: [ (self actionNamed: 'Rename…' of: presenter) execute ].
	self assert: proposed equals: 'Fix CI'.
	self assert: task title equals: 'Fix the CI'.
	self assert: task id equals: 'Fix CI'.
	self assert: ((self fileOf: task) includesSubstring: '"title" : "Fix the CI"').
	self assert: presenter selectedTask identicalTo: task
]

{ #category : 'tests - views' }
NTTasksPresenterTest >> testRequestTaskFromViewSelectsIt [

	| presenter task |
	task := self task: 'Release' project: 'Pharo' lines: #( '- [ ] notes @due(2026-11-10)' ).
	presenter := self presenter.
	presenter selectView: (repository views viewNamed: 'Today').
	presenter viewPresenter requestTaskOf: presenter viewPresenter entries first.
	self assert: presenter selectedTask equals: task.
	self assert: presenter detailPresenter equals: presenter editor
]

{ #category : 'tests' }
NTTasksPresenterTest >> testRootsAreProjectsThenClosedProject [

	| presenter |
	self newTask: 'Write paper' project: 'Research' items: #(  ).
	self newTask: 'Buy cables' project: nil items: #(  ).
	self newTask: 'Fix CI' project: 'Pharo' items: #( 'a' ).
	self finishedTask: 'Move office' project: 'Admin'.
	presenter := NTTasksPresenter newApplication: application model: repository.
	self assert: presenter roots asArray equals: #( 'Pharo' 'Research' 'No project' 'Finished / Abandoned' )
]

{ #category : 'tests - saving' }
NTTasksPresenterTest >> testSavingLeavesTheEditorInPlace [
	"The tree is refreshed by the save: its selection changes meanwhile, but the editor must not be emptied, nor taken out and built again"

	| presenter task changes |
	task := self newTask: 'Fix CI' project: 'Pharo' items: #( 'a' 'b' ).
	self newTask: 'Other' project: 'Pharo' items: #( 'c' ).
	presenter := self presenter.
	presenter selectTask: task.
	changes := 0.
	presenter editor header titleInput whenTextChangedDo: [ changes := changes + 1 ].
	presenter editor save.
	self assert: changes equals: 0.
	self assert: presenter selectedTask identicalTo: task.
	self assert: presenter detailPresenter identicalTo: presenter editor
]

{ #category : 'tests - new layout' }
NTTasksPresenterTest >> testSearchFiltersTheTaskLists [

	| presenter |
	presenter := self presenter.
	self newTask: 'Groceries' project: 'Home' items: #( 'milk' ).
	self newTask: 'Paper' project: 'Research' items: #( 'intro' ).
	presenter searchInput text: 'MILK'.
	self assert: presenter roots asArray equals: #( 'Home' ).
	presenter searchInput text: ''.
	self assert: presenter roots size equals: 2
]

{ #category : 'tests' }
NTTasksPresenterTest >> testSelectProjectShowsNoTask [

	| presenter ci |
	ci := self newTask: 'Fix CI' project: 'Pharo' items: #( 'a' ).
	presenter := NTTasksPresenter newApplication: application model: repository.
	presenter selectTask: ci.
	presenter taskTree selectPath: #( 1 ).
	self assert: presenter selectedTask isNil.
	self assert: presenter editor model isNil
]

{ #category : 'tests - views' }
NTTasksPresenterTest >> testSelectTaskAfterViewShowsEditor [

	| presenter task |
	task := self task: 'Release' project: 'Pharo' lines: #( '- [ ] notes' ).
	presenter := self presenter.
	presenter selectView: (repository views viewNamed: 'Today').
	presenter selectTask: task.
	self assert: presenter detailPresenter equals: presenter editor.
	self assert: presenter editor model equals: task.
	self assert: presenter viewsList selectedItem isNil
]

{ #category : 'tests' }
NTTasksPresenterTest >> testSelectTaskShowsItInEditor [

	| presenter ci |
	ci := self newTask: 'Fix CI' project: 'Pharo' items: #( 'a' ).
	presenter := NTTasksPresenter newApplication: application model: repository.
	presenter selectTask: ci.
	self assert: presenter selectedTask equals: ci.
	self assert: presenter editor model equals: ci
]

{ #category : 'tests - views' }
NTTasksPresenterTest >> testSelectViewAfterTaskUnselectsTask [

	| presenter task |
	task := self task: 'Release' project: 'Pharo' lines: #( '- [ ] notes' ).
	presenter := self presenter.
	presenter selectTask: task.
	presenter selectView: (repository views viewNamed: 'Today').
	self assert: presenter selectedTask isNil.
	self assert: presenter detailPresenter equals: presenter viewPresenter
]

{ #category : 'tests - views' }
NTTasksPresenterTest >> testSelectViewShowsIt [

	| presenter today |
	presenter := self presenter.
	today := repository views viewNamed: 'Today'.
	presenter selectView: today.
	self assert: presenter detailPresenter equals: presenter viewPresenter.
	self assert: presenter viewPresenter model equals: today
]

{ #category : 'tests - new list' }
NTTasksPresenterTest >> testSelectingAProjectHidesTheEditor [

	| presenter task |
	task := self newTask: 'Fix CI' project: 'Pharo' items: #( 'a' ).
	presenter := self presenter.
	presenter selectTask: task.
	self assert: presenter detailPresenter identicalTo: presenter editor.
	presenter taskTree selectPath: #( 1 ).
	self assert: presenter detailPresenter identicalTo: presenter noListHint
]

{ #category : 'tests' }
NTTasksPresenterTest >> testSelectingAnotherTaskAppliesTheTextEdit [

	| presenter release paper |
	release := self task: 'Release' project: 'Pharo' lines: #( '- [ ] notes' ).
	paper := self task: 'Paper' project: 'Research' lines: #( '- [ ] draft' ).
	presenter := self presenter.
	presenter selectTask: release.
	presenter editor textPresenter text: '- [ ] notes
- [ ] slides
'.

	presenter selectTask: paper.

	self assert: presenter editor model identicalTo: paper.
	self assert: (release items collect: [ :each | each title ]) asArray equals: #( 'notes' 'slides' ).
	self assert: (release fileReference contents includesSubstring: '- [ ] slides')
]

{ #category : 'tests - links' }
NTTasksPresenterTest >> testTaskLinkOfATaskListSelectsIt [

	| presenter week paper |
	week := self newTask: 'Week' project: nil items: #( 'Read @task(paper)' ).
	paper := self newTask: 'Paper' project: nil items: #( 'a' ).
	presenter := self presenter.
	presenter selectTask: week.
	presenter editor links openLink: (NTTaskLink id: 'paper' interval: (1 to: 12)).
	self assert: presenter selectedTask identicalTo: paper
]

{ #category : 'tests' }
NTTasksPresenterTest >> testTaskListButtonsAreBelowTheSearch [

	| presenter children row |
	presenter := self presenter.
	children := presenter layout children second children first children.
	row := children at: (children indexOf: presenter searchInput) + 1.
	self assert: row children asArray equals: {
			presenter deleteTaskButton.
			presenter reloadButton }
]

{ #category : 'tests - moving' }
NTTasksPresenterTest >> testTaskListsCanBeDragged [

	| presenter |
	presenter := self presenter.
	self assert: presenter taskTree dragEnabled.
	self assert: presenter taskTree dropEnabled
]

{ #category : 'tests - views' }
NTTasksPresenterTest >> testTaskSavedRefreshesCounts [

	| presenter task |
	task := self task: 'Release' project: 'Pharo' lines: #( '- [ ] notes @due(2026-11-10)' ).
	presenter := self presenter.
	presenter selectTask: task.
	presenter editor itemsPresenter toggle: task items first.
	self assert: (presenter displayStringOfView: (repository views viewNamed: 'Today')) equals: 'Today  0'
]

{ #category : 'tests' }
NTTasksPresenterTest >> testTasksHaveNoChildren [

	| presenter ci |
	ci := self newTask: 'Fix CI' project: 'Pharo' items: #( 'a' ).
	presenter := NTTasksPresenter newApplication: application model: repository.
	self assert: (presenter childrenOf: ci) isEmpty
]

{ #category : 'tests - views' }
NTTasksPresenterTest >> testTickInViewRefreshesTreeAndCounts [

	| presenter task |
	task := self task: 'Release' project: 'Pharo' lines: #( '- [ ] notes @due(2026-11-10)' '- [ ] slides' ).
	presenter := self presenter.
	presenter selectView: (repository views viewNamed: 'Today').
	presenter viewPresenter toggle: presenter viewPresenter entries first.
	self assert: (presenter displayStringOf: task) equals: 'Release  1/2'.
	self assert: (presenter displayStringOfView: (repository views viewNamed: 'Today')) equals: 'Today  0'
]

{ #category : 'tests - errors' }
NTTasksPresenterTest >> testUnreadableViewsFileIsReported [

	| presenter |
	repository folder ensureCreateDirectory.
	repository folder / 'views.tasks.md' writeStreamDo: [ :s | s nextPutAll: '{ "views" : [ { "period" : "today" } ] }' ].
	repository reload.
	presenter := self presenter.
	self assert: presenter viewsLabel label equals: 'Views (views.tasks.md not read: a view has no name)'
]

{ #category : 'tests' }
NTTasksPresenterTest >> testViewsAreBelowTheTaskListsSearch [
	"The views and their buttons come after the task lists and their search, as the buttons below the notes list"

	| presenter children |
	presenter := self presenter.
	children := presenter layout children second children first children.
	self assert: (children indexOf: presenter viewsList) > (children indexOf: presenter searchInput).
	self
		assert: (children last children collect: [ :each | each help ]) asArray
		equals: #( 'New view' 'Edit the selected view' 'Delete the selected view' )
]

{ #category : 'tests - views' }
NTTasksPresenterTest >> testViewsLabel [

	self assert: self presenter viewsLabel label equals: 'Views'
]

{ #category : 'tests - views' }
NTTasksPresenterTest >> testViewsListShowsViewsWithCounts [

	| presenter |
	self task: 'Release' project: 'Pharo' lines: #( '- [ ] notes @due(2026-11-10)' '- [ ] slides @due(2026-11-12)' ).
	presenter := self presenter.
	self
		assert: (presenter viewsList items collect: [ :each | each name ] as: Array)
		equals: #( 'Today' 'This week' 'Monthly review' 'Late' 'Waiting for others' ).
	self assert: (presenter displayStringOfView: (repository views viewNamed: 'Today')) equals: 'Today  1'.
	self assert: (presenter displayStringOfView: (repository views viewNamed: 'This week')) equals: 'This week  2'
]

{ #category : 'tests - new list' }
NTTasksPresenterTest >> testWithoutSelectedListTheEditorIsHidden [

	| presenter |
	presenter := self presenter.
	self deny: presenter detailPresenter identicalTo: presenter editor.
	self assert: presenter detailPresenter identicalTo: presenter noListHint
]
