"
Tests of the task presenters (TheNoteTaker-Tasks-UI), on an in-memory task repository.
"
Class {
	#name : 'NTTaskEditorPresenterTest',
	#superclass : 'NTTaskUITestCase',
	#category : 'TheNoteTaker-Tasks-UI-Tests',
	#package : 'TheNoteTaker-Tasks-UI-Tests'
}

{ #category : 'helpers' }
NTTaskEditorPresenterTest >> cursorAfterSaving: aString in: anEditor [
	"Type aString, with a | where the cursor is, save, and answer the text with a | where the cursor is then"

	| index text |
	index := aString indexOf: $|.
	anEditor textPresenter text: (aString copyWithout: $|).
	anEditor textPresenter selectionInterval: (index to: index - 1).
	anEditor save.
	text := anEditor textPresenter text asString.
	index := anEditor textPresenter cursorPositionIndex.
	^ (text first: index - 1) , '|' , (text allButFirst: index - 1)
]

{ #category : 'helpers' }
NTTaskEditorPresenterTest >> editorOn: aTask [

	^ (NTTaskEditorPresenter newApplication: application model: aTask)
		  repository: repository;
		  yourself
]

{ #category : 'tests' }
NTTaskEditorPresenterTest >> testApplyProjectSaves [

	| task editor |
	task := self newTask: 'Fix CI' project: 'Pharo' items: #( 'a' ).
	editor := self editorOn: task.
	editor header projectInput text: '  Admin '.
	editor header applyProject.
	self assert: task project equals: 'Admin'.
	self assert: ((self fileOf: task) includesSubstring: '"project" : "Admin"')
]

{ #category : 'tests' }
NTTaskEditorPresenterTest >> testChangingTaskShowsTextPage [

	| task other editor |
	task := self newTask: 'Fix CI' project: 'Pharo' items: #( 'a' ).
	other := self newTask: 'Write paper' project: 'Research' items: #( 'b' ).
	editor := self editorOn: task.
	editor showListPage.
	editor model: other.
	self deny: editor isOnListPage.
	self assert: editor isEditingText.
	self assert: editor header titleInput text equals: 'Write paper'.
	self assert: editor textPresenter text asString equals: (NTTaskWriter writeItemsOf: other)
]

{ #category : 'tests - id' }
NTTaskEditorPresenterTest >> testChangingTheIdSavesIt [

	| task editor |
	task := self newTask: 'Fix CI' project: 'Pharo' items: #( 'a' ).
	editor := self editorOn: task.
	editor changeIdTo: 'ci'.
	self assert: task id equals: 'ci'.
	self assert: ((self fileOf: task) includesSubstring: '"id" : "ci"')
]

{ #category : 'tests' }
NTTaskEditorPresenterTest >> testCorrectingInvalidTextApplies [

	| task editor |
	task := self newTask: 'Fix CI' project: 'Pharo' items: #( 'a' ).
	editor := self editorOn: task.
	editor showTextPage.
	editor textPresenter text: (self text: '- [ ] a
- [ ] b @due(2026
').
	editor showListPage.
	editor showTextPage.
	editor textPresenter text: (self text: '- [ ] a
- [ ] an item
').
	editor showListPage.
	self deny: editor isEditingText.
	self assert: task items size equals: 2
]

{ #category : 'tests - id' }
NTTaskEditorPresenterTest >> testEmptyIdGivesBackTheTitle [

	| task editor |
	task := self newTask: 'Fix CI' project: 'Pharo' items: #( 'a' ).
	task id: 'ci'.
	editor := self editorOn: task.
	editor changeIdTo: ''.
	self assert: task id equals: 'Fix CI'
]

{ #category : 'tests' }
NTTaskEditorPresenterTest >> testEmptyNameIsNotApplied [

	| task editor |
	task := self newTask: 'Fix CI' project: 'Pharo' items: #( 'a' ).
	editor := self editorOn: task.
	editor header titleInput text: '  '.
	editor header applyTitle.
	self assert: task title equals: 'Fix CI'.
	self assert: editor header titleInput text equals: 'Fix CI'
]

{ #category : 'tests' }
NTTaskEditorPresenterTest >> testEmptyProjectRemovesProject [

	| task editor |
	task := self newTask: 'Fix CI' project: 'Pharo' items: #( 'a' ).
	editor := self editorOn: task.
	editor header projectInput text: ''.
	editor header applyProject.
	self assert: task project isNil.
	self deny: ((self fileOf: task) includesSubstring: '"project"')
]

{ #category : 'tests' }
NTTaskEditorPresenterTest >> testEnterInTheNameRenamesTheList [

	| task editor |
	task := self newTask: 'Fix CI' project: 'Pharo' items: #( 'a' ).
	editor := self editorOn: task.
	editor header titleInput text: 'Fix the CI'.
	editor header applyTitle.
	self assert: task title equals: 'Fix the CI'.
	self assert: ((self fileOf: task) includesSubstring: '"title" : "Fix the CI"')
]

{ #category : 'tests - project' }
NTTaskEditorPresenterTest >> testFittingClosedChooserDoesNothing [
	"The chooser can be closed between its opening and its fitting, by a change of focus: fitting it then does nothing"

	| completion |
	completion := EntryCompletion new.
	self assert: (completion fitChooserNextTo: RubTextFieldMorph new) identicalTo: completion
]

{ #category : 'tests' }
NTTaskEditorPresenterTest >> testFreeTextIsKeptAroundTheItems [

	| task editor |
	task := self newTask: 'Comp' project: 'Pharo' items: #(  ).
	editor := self editorOn: task.
	editor textPresenter text: '### Compleshion
Some context.
- pass on server
- sketch the paper JOT
Final remark.
' withUnixLineEndings.
	self assert: editor applyPendingText equals: #saved.
	self assert: task title equals: 'Comp'.
	self assert: (task items collect: [ :each | each title ] as: Array) equals: #( 'pass on server' 'sketch the paper JOT' ).
	self assert: ((self fileOf: task) includesSubstring: 'Some context.').
	self assert: editor textPresenter text asString equals: '### Compleshion
Some context.
- [ ] pass on server
- [ ] sketch the paper JOT
Final remark.
' withUnixLineEndings
]

{ #category : 'tests - id' }
NTTaskEditorPresenterTest >> testIdButtonAsksTheIdStartingWithTheCurrentOne [

	| editor request |
	editor := self editorOn: (self newTask: 'Fix CI' project: 'Pharo' items: #( 'a' )).
	request := self requestOpenedBy: [ editor header idButton click ].
	self assert: request text equals: 'Fix CI'
]

{ #category : 'tests - id' }
NTTaskEditorPresenterTest >> testIdButtonSaysTheId [

	| editor |
	editor := self editorOn: (self newTask: 'Fix CI' project: 'Pharo' items: #( 'a' )).
	self assert: (editor header idButton help includesSubstring: 'Fix CI')
]

{ #category : 'tests - id' }
NTTaskEditorPresenterTest >> testIdOfAnotherTaskIsRefused [

	| task editor |
	task := self newTask: 'Fix CI' project: 'Pharo' items: #( 'a' ).
	self newTask: 'Write paper' project: 'Research' items: #( 'b' ).
	editor := self editorOn: task.
	editor changeIdTo: 'write paper'.
	self assert: task id equals: 'Fix CI'.
	self assert: (editor errorLabel label includesSubstring: 'Another task list')
]

{ #category : 'tests' }
NTTaskEditorPresenterTest >> testInvalidTextDoesNotChangeTask [

	| task editor before |
	task := self newTask: 'Fix CI' project: 'Pharo' items: #( 'a' ).
	before := self fileOf: task.
	editor := self editorOn: task.
	editor showTextPage.
	editor textPresenter text: (self text: '- [ ] a
- [ ] b @due(2026
').
	editor showListPage.
	self assert: task items size equals: 1.
	self assert: (self fileOf: task) equals: before
]

{ #category : 'tests' }
NTTaskEditorPresenterTest >> testInvalidTextIsNotApplied [

	| task editor |
	task := self newTask: 'Fix CI' project: 'Pharo' items: #( 'a' ).
	editor := self editorOn: task.
	editor textPresenter text: '- [ ] a
- [ ] b @due(2026
'.
	self assert: editor applyPendingText equals: #invalid.
	self assert: (editor errorLabel label includesSubstring: 'Line 2').
	self assert: task items size equals: 1
]

{ #category : 'tests' }
NTTaskEditorPresenterTest >> testInvalidTextStaysOnTextPage [

	| task editor |
	task := self newTask: 'Fix CI' project: 'Pharo' items: #( 'a' ).
	editor := self editorOn: task.
	editor showTextPage.
	editor textPresenter text: (self text: '- [ ] a
- [ ] b @due(2026
').
	editor showListPage.
	self assert: editor isEditingText.
	self assert: (editor errorLabel label includesSubstring: 'Line 2').
	self assert: editor textPresenter selectionInterval equals: (9 to: 25)
]

{ #category : 'tests' }
NTTaskEditorPresenterTest >> testItemChangeSavesTask [

	| task editor |
	task := self newTask: 'Fix CI' project: 'Pharo' items: #( 'a' ).
	editor := self editorOn: task.
	editor itemsPresenter addItemTitled: 'Update the image'.
	self assert: ((self fileOf: task) includesSubstring: '- [ ] Update the image')
]

{ #category : 'tests - links' }
NTTaskEditorPresenterTest >> testLinksOfTheSelectedItemAreUnderlined [
	"The links of the description of the item selected in the List tab"

	| editor items task |
	self useContacts.
	task := self newTask: 'Week' project: nil items: #( 'Call Marcus' 'Mail Bob' ).
	task items first description: 'Ask @contact(marcus-denker) about @task(week)'.
	task items second description: 'Mail @waitingOthers(Bob)'.
	editor := self editorOn: task.
	editor showListPage.
	items := editor itemsPresenter.
	items selectItem: task items first.
	self assert: (items itemLinks shownLinks collect: [ :each | each key id ] as: Array) equals: #( 'marcus-denker' 'week' ).
	items selectItem: task items second.
	self assertEmpty: items itemLinks shownLinks
]

{ #category : 'tests - links' }
NTTaskEditorPresenterTest >> testLinksOfTheTextAreUnderlined [
	"@waitingOthers(Bob) is not a link: Bob is no contact"

	| editor |
	self useContacts.
	editor := self editorOn: (self newTask: 'Week' project: nil items: #( 'Call @contact(marcus-denker)' 'Mail @waitingOthers(Bob)' 'Plan @task(week)' )).
	self assert: (editor links shownLinks collect: [ :each | each key id ] as: Array) equals: #( 'marcus-denker' 'week' )
]

{ #category : 'tests' }
NTTaskEditorPresenterTest >> testListChangeRefreshesTheText [

	| task editor |
	task := self newTask: 'Fix CI' project: 'Pharo' items: #( 'a' ).
	editor := self editorOn: task.
	editor itemsPresenter toggle: task items first.
	self assert: editor textPresenter text asString equals: (NTTaskWriter writeItemsOf: task).
	self assert: editor applyPendingText equals: #unchanged.
	self assert: task items first isDone
]

{ #category : 'tests' }
NTTaskEditorPresenterTest >> testNameIsEditable [

	| editor |
	editor := self editorOn: (self newTask: 'Fix CI' project: 'Pharo' items: #( 'a' )).
	self assert: editor header titleInput isEditable
]

{ #category : 'tests - links' }
NTTaskEditorPresenterTest >> testOpenedContactLinkIsPassedOn [

	| editor opened contacts |
	contacts := self useContacts.
	editor := self editorOn: (self newTask: 'Week' project: nil items: #( 'Call @contact(marcus-denker)' )).
	editor whenContactLinkOpenedDo: [ :contact | opened := contact ].
	editor links openLink: (NTContactLink id: 'marcus-denker' interval: (1 to: 23)).
	self assert: opened identicalTo: (contacts contactWithId: 'marcus-denker')
]

{ #category : 'tests - links' }
NTTaskEditorPresenterTest >> testOpenedContactLinkOfAnItemIsPassedOn [

	| editor opened contacts |
	contacts := self useContacts.
	editor := self editorOn: (self newTask: 'Week' project: nil items: #( 'Call Marcus' )).
	opened := nil.
	editor whenContactLinkOpenedDo: [ :contact | opened := contact ].
	editor itemsPresenter itemLinks openLink: (NTContactLink id: 'marcus-denker' interval: (1 to: 23)).
	self assert: opened identicalTo: (contacts contactWithId: 'marcus-denker')
]

{ #category : 'tests' }
NTTaskEditorPresenterTest >> testProjectCompletionProposesExistingProjects [

	| task editor |
	task := self newTask: 'Fix CI' project: 'Pharo' items: #( 'a' ).
	self newTask: 'Write paper' project: 'Research' items: #( 'b' ).
	self newTask: 'Buy cables' project: nil items: #( 'c' ).
	editor := self editorOn: task.
	self assert: (editor header projectsMatching: '') asArray equals: #( 'Pharo' 'Research' ).
	self assert: (editor header projectsMatching: 'res') asArray equals: #( 'Research' ).
	self assert: (editor header projectsMatching: 'HAR') asArray equals: #( 'Pharo' )
]

{ #category : 'tests' }
NTTaskEditorPresenterTest >> testRenameToSaves [

	| task editor |
	task := self newTask: 'Fix CI' project: 'Pharo' items: #( 'a' ).
	editor := self editorOn: task.
	editor renameTo: 'Fix the CI'.
	self assert: task title equals: 'Fix the CI'.
	self assert: editor header titleInput text equals: 'Fix the CI'.
	self assert: ((self fileOf: task) includesSubstring: '"title" : "Fix the CI"')
]

{ #category : 'tests' }
NTTaskEditorPresenterTest >> testReopenFinishedTaskIsNotPossible [
	"A finished task reopens by itself when an item is added or unticked."

	| task editor |
	task := self finishedTask: 'Move office' project: 'Admin'.
	editor := self editorOn: task.
	self assert: editor header statusLabel label equals: 'Finished'.
	self assert: editor header titleInput isEnabled
]

{ #category : 'tests' }
NTTaskEditorPresenterTest >> testSaveAppliesTheTypedName [

	| task editor |
	task := self newTask: 'Fix CI' project: 'Pharo' items: #( 'a' ).
	editor := self editorOn: task.
	editor header titleInput text: 'Fix the CI'.
	editor save.
	self assert: task title equals: 'Fix the CI'
]

{ #category : 'tests' }
NTTaskEditorPresenterTest >> testSaveWithoutListCreatesNothing [

	| editor |
	editor := self editorOn: nil.
	editor header titleInput text: 'Groceries'.
	editor textPresenter text: '- milk'.
	editor save.
	self assertEmpty: repository tasks
]

{ #category : 'tests' }
NTTaskEditorPresenterTest >> testSavedBlockIsCalled [

	| task editor saved |
	task := self newTask: 'Fix CI' project: 'Pharo' items: #( 'a' ).
	editor := self editorOn: task.
	saved := nil.
	editor whenTaskSavedDo: [ :each | saved := each ].
	editor renameTo: 'Fix the CI'.
	self assert: saved equals: task
]

{ #category : 'tests - cursor' }
NTTaskEditorPresenterTest >> testSavingACleanedTextKeepsTheCursorInTheTitle [
	"The checkboxes are written again, and the date of a new item is added"

	| editor saved |
	editor := self editorOn: (self newTask: 'Fix CI' project: 'Pharo' items: #( 'one' )).
	editor open.
	saved := (self cursorAfterSaving: '- [][] Call Bob|' , String cr , '- Call Anne' in: editor) lines.
	self assert: (saved first beginsWith: '- [ ] Call Bob|').
	saved := (self cursorAfterSaving: '- [][] Call Bob' , String cr , '- Call| Anne' in: editor) lines.
	self assert: (saved second beginsWith: '- [ ] Call| Anne')
]

{ #category : 'tests - cursor' }
NTTaskEditorPresenterTest >> testSavingAnUnchangedTextKeepsTheCursor [

	| editor text |
	editor := self editorOn: (self newTask: 'Fix CI' project: 'Pharo' items: #( 'one' 'two' )).
	editor open.
	text := editor textPresenter text asString.
	self
		assert: (self cursorAfterSaving: (text first: 9) , '|' , (text allButFirst: 9) in: editor)
		equals: (text first: 9) , '|' , (text allButFirst: 9)
]

{ #category : 'tests - cursor' }
NTTaskEditorPresenterTest >> testSavingKeepsTheCursorOnTheEmptyLastLine [

	| editor |
	editor := self editorOn: (self newTask: 'Fix CI' project: 'Pharo' items: #( 'one' )).
	editor open.
	self assert: ((self cursorAfterSaving: '- [][] Call Bob' , String cr , '|' in: editor) endsWith: '|')
]

{ #category : 'tests - cursor' }
NTTaskEditorPresenterTest >> testShowingAnotherTaskDoesNotKeepTheCursor [

	| editor |
	editor := self editorOn: (self newTask: 'Fix CI' project: 'Pharo' items: #( 'one' )).
	editor open.
	editor textPresenter selectionInterval: (4 to: 3).
	editor model: (self newTask: 'Other' project: 'Pharo' items: #( 'one' 'two' )).
	self deny: editor textPresenter cursorPositionIndex equals: 4
]

{ #category : 'tests - project' }
NTTaskEditorPresenterTest >> testShowingTaskOpensNoProjectCompletion [
	"Showing a task sets its project in the field: only typing in the field asks the completion"

	| asked editor |
	asked := OrderedCollection new.
	(repository newTaskTitled: 'Other') project: 'Pharo'.
	editor := NTTaskEditorPresenter newApplication: application model: nil.
	editor repository: repository.
	editor header projectInput completion: (SpTextCompletion items: [ :text |
				 asked add: text.
				 #(  ) ]).
	editor open.
	editor model: ((repository newTaskTitled: 'Release')
			 project: 'Ph';
			 yourself).
	self assertEmpty: asked
]

{ #category : 'tests' }
NTTaskEditorPresenterTest >> testShowsTask [

	| task editor |
	task := self newTask: 'Fix CI' project: 'Pharo' items: #( 'a' ).
	editor := self editorOn: task.
	self assert: editor header titleInput text equals: 'Fix CI'.
	self assert: editor header projectInput text equals: 'Pharo'.
	self assert: editor header statusLabel label equals: ''.
	self assert: editor itemsPresenter model equals: task
]

{ #category : 'tests' }
NTTaskEditorPresenterTest >> testTextEditKeepsTheMetadata [

	| task editor |
	task := self newTask: 'Fix CI' project: 'Pharo' items: #( 'a' ).
	editor := self editorOn: task.
	editor textPresenter text: '- [ ] a
- [ ] b
'.
	self assert: editor applyPendingText equals: #saved.
	self assert: task title equals: 'Fix CI'.
	self assert: task project equals: 'Pharo'.
	self assert: task items size equals: 2.
	self assert: ((self fileOf: task) includesSubstring: '"title" : "Fix CI"')
]

{ #category : 'tests' }
NTTaskEditorPresenterTest >> testTextPageHidesTheMetadata [

	| task editor |
	task := self newTask: 'Fix CI' project: 'Pharo' items: #( 'a' ).
	editor := self editorOn: task.
	self deny: (editor textPresenter text asString includesSubstring: '"title"').
	self assert: (editor textPresenter text asString beginsWith: '- [ ] a')
]

{ #category : 'tests' }
NTTaskEditorPresenterTest >> testTextPageShowsFile [

	| task editor |
	task := self newTask: 'Fix CI' project: 'Pharo' items: #( 'a' ).
	editor := self editorOn: task.
	editor showTextPage.
	self assert: editor textPresenter text asString equals: (NTTaskWriter writeItemsOf: task)
]

{ #category : 'tests' }
NTTaskEditorPresenterTest >> testTickingLastItemFinishesTask [

	| task editor |
	task := self newTask: 'Fix CI' project: 'Pharo' items: #( 'a' ).
	editor := self editorOn: task.
	editor itemsPresenter toggle: task items first.
	self assert: task isFinished.
	self assert: editor header statusLabel label equals: 'Finished'
]

{ #category : 'tests' }
NTTaskEditorPresenterTest >> testToggleAbandonAndReopen [

	| task editor |
	task := self newTask: 'Fix CI' project: 'Pharo' items: #( 'a' ).
	editor := self editorOn: task.
	editor toggleAbandon.
	self assert: task isAbandoned.
	self assert: editor header statusLabel label equals: 'Abandoned'.
	self assert: ((self fileOf: task) includesSubstring: '"status" : "abandoned"').
	editor toggleAbandon.
	self assert: task isOpen
]

{ #category : 'tests' }
NTTaskEditorPresenterTest >> testUneditedTextIsNotApplied [

	| task editor |
	task := self newTask: 'Fix CI' project: 'Pharo' items: #( 'a' ).
	editor := self editorOn: task.
	self assert: editor applyPendingText equals: #unchanged
]

{ #category : 'tests' }
NTTaskEditorPresenterTest >> testValidTextIsApplied [

	| task editor file |
	task := self newTask: 'Fix CI' project: 'Pharo' items: #( 'a' ).
	file := task fileReference.
	editor := self editorOn: task.
	editor showTextPage.
	editor textPresenter text: (self text: '{
  "title" : "Fix CI",
  "project" : "Pharo"
}

- [ ] a
- [ ] b @due(2026-11-20)
').
	editor showListPage.
	self deny: editor isEditingText.
	self assert: editor isOnListPage.
	self assert: task items size equals: 2.
	self assert: task items second due equals: (self nov: 20).
	self assert: task fileReference equals: file.
	self assert: ((self fileOf: task) includesSubstring: '- [ ] b @due(2026-11-20)').
	self assertEmpty: editor errorLabel label
]

{ #category : 'tests - links' }
NTTaskEditorPresenterTest >> testWithoutAddressBookContactLinksAreNotUnderlined [

	| editor |
	editor := self editorOn: (self newTask: 'Week' project: nil items: #( 'Call @contact(marcus-denker)' )).
	self assertEmpty: editor links shownLinks
]

{ #category : 'tests' }
NTTaskEditorPresenterTest >> testWithoutTask [

	| editor |
	editor := self editorOn: nil.
	self assertEmpty: editor header titleInput text.
	self assertEmpty: editor header projectInput text.
	self assertEmpty: editor header statusLabel label.
	self assert: editor header titleInput isEnabled
]

{ #category : 'helpers' }
NTTaskEditorPresenterTest >> useContacts [

	| contacts |
	contacts := NTContactRepository on: FileSystem memory root / 'contacts'.
	contacts newContactNamed: 'Marcus Denker'.
	application contactsRepository: contacts.
	^ contacts
]
