"
I am the row above the text of a task list: its name, its project, the … button that changes its id, and its status, shown only once the list is Finished or Abandoned. My model is the `NTTask` shown. I belong to an `NTTaskEditorPresenter`, but I can be placed outside of it.

## Examples

```
NTTaskHeaderPresenter exampleFirstDemoTask
```

## Design Rationale

- I am a presenter of my own so that my owner chooses where I am shown: `NTTaskEditorPresenter` puts me above its tabs (`defaultLayout`), and `NTTasksPresenter` in its top row, giving the editor its other layout (`layoutWithoutHeader`).
- I change the name and the project of the task but never save it: I only tell `whenTaskChangedDo:`, and the editor, which knows the repository, saves.
- I only ask for another id (`whenIdRequestedDo:`): checking it needs the repository, and a refusal goes to the error line of the editor.
- An empty name is refused: the field shows the name again. An empty project puts the task list in Unsorted.

## Usage

`NTTaskEditorPresenter>>#initializePresenters` creates me and keeps me; it gives me each task shown (`updateFields`), or nil, and the projects to complete the one typed (`projects:`). Enter in a field applies it (`applyTitle`, `applyProject`). When the text is saved, the editor first takes what was typed without Enter (`takeTypedFields`).
"
Class {
	#name : 'NTTaskHeaderPresenter',
	#superclass : 'SpPresenterWithModel',
	#instVars : [
		'titleInput',
		'projectInput',
		'idButton',
		'statusLabel',
		'projectsBlock',
		'changedBlock',
		'idRequestedBlock'
	],
	#category : 'TheNoteTaker-Tasks-UI',
	#package : 'TheNoteTaker-Tasks-UI'
}

{ #category : 'examples' }
NTTaskHeaderPresenter class >> exampleFirstDemoTask [
	"The name, project, id button and status of a task list, in a window"

	<example>
	^ self instanceFirstDemoTask open
]

{ #category : 'instances' }
NTTaskHeaderPresenter class >> instanceFirstDemoTask [

	<sampleInstance>
	^ self newApplication: NTTasksApplication new model: NTTasksApplication demoRepository tasks first
]

{ #category : 'actions' }
NTTaskHeaderPresenter >> applyProject [
	"An empty project removes the task from its project: it goes to Unsorted."

	self model ifNil: [ ^ self ].
	self model project: self typedProject.
	changedBlock value
]

{ #category : 'actions' }
NTTaskHeaderPresenter >> applyTitle [
	"Rename the task list shown to the name typed in its field (Enter). An empty name is refused: the field shows the name again"

	self model ifNil: [ ^ self ].
	self takeTypedTitle ifTrue: [ changedBlock value ]
]

{ #category : 'initialization' }
NTTaskHeaderPresenter >> connectPresenters [

	titleInput whenSubmitDo: [ :text | self applyTitle ].
	projectInput whenSubmitDo: [ :text | self applyProject ].
	idButton action: [ idRequestedBlock value ]
]

{ #category : 'layout' }
NTTaskHeaderPresenter >> defaultLayout [

	^ SpBoxLayout newLeftToRight
		  spacing: 4;
		  add: titleInput;
		  add: projectInput width: 150;
		  add: idButton width: 28;
		  add: statusLabel width: 80;
		  yourself
]

{ #category : 'accessing' }
NTTaskHeaderPresenter >> idButton [

	^ idButton
]

{ #category : 'initialization' }
NTTaskHeaderPresenter >> initializePresenters [

	projectsBlock := [ #(  ) ].
	changedBlock := [ ].
	idRequestedBlock := [ ].
	titleInput := self newTextInput
		              placeholder: 'Task list name';
		              help: 'The name of the task list shown: Enter renames it';
		              yourself.
	projectInput := self newTextInput
		                placeholder: 'Project';
		                help: 'The project of the task list; empty puts it in Unsorted';
		                entryCompletion: self projectCompletion;
		                yourself.
	"the id is rarely changed: a small button asks it"
	idButton := self newButton
		            label: '…';
		            yourself.
	statusLabel := self newLabel.
	self focusOrder
		add: titleInput;
		add: projectInput
]

{ #category : 'initialization' }
NTTaskHeaderPresenter >> modelChanged [

	self updatePresenter
]

{ #category : 'initialization' }
NTTaskHeaderPresenter >> projectCompletion [
	"Complete the project being typed with the existing projects, matching any part of their name, ignoring case"

	^ EntryCompletion new
		  dataSourceBlock: [ :text | self projectsMatching: text ];
		  filterBlock: [ :project :text | true ];
		  chooseBlock: [ :project | projectInput text: project ];
		  yourself
]

{ #category : 'accessing' }
NTTaskHeaderPresenter >> projectInput [

	^ projectInput
]

{ #category : 'accessing' }
NTTaskHeaderPresenter >> projects: aBlock [
	"aBlock answers the existing projects, to complete the one typed"

	projectsBlock := aBlock
]

{ #category : 'private' }
NTTaskHeaderPresenter >> projectsMatching: aString [
	"Answer the existing projects whose name includes aString, ignoring case; all of them when aString is empty"

	| typed |
	typed := aString asString trimBoth.
	^ projectsBlock value select: [ :each | typed isEmpty or: [ each includesSubstring: typed caseSensitive: false ] ]
]

{ #category : 'accessing' }
NTTaskHeaderPresenter >> statusLabel [

	^ statusLabel
]

{ #category : 'actions' }
NTTaskHeaderPresenter >> takeTypedFields [
	"Put the name and the project typed in their fields into the model, without announcing it; answer whether one of them changed. An empty name is refused"

	| project changed |
	changed := self takeTypedTitle.
	project := self typedProject.
	project ~= self model project ifTrue: [
			self model project: project.
			changed := true ].
	^ changed
]

{ #category : 'private' }
NTTaskHeaderPresenter >> takeTypedTitle [
	"Put the name typed in its field into the model, without announcing it; answer whether it changed. An empty name is refused: the field shows the name of the model again"

	| typed |
	typed := titleInput text asString trimBoth.
	typed ifEmpty: [
			self updateTitle.
			^ false ].
	typed = self model title ifTrue: [ ^ false ].
	self model title: typed.
	self updateTitle.
	^ true
]

{ #category : 'accessing' }
NTTaskHeaderPresenter >> titleInput [

	^ titleInput
]

{ #category : 'private' }
NTTaskHeaderPresenter >> typedProject [
	"Answer the project typed, or nil when its field is empty"

	^ projectInput text asString trimBoth ifEmpty: [ nil ]
]

{ #category : 'updating' }
NTTaskHeaderPresenter >> updateIdButton [
	"The id button says the id in its help"

	idButton
		enabled: self model isNotNil;
		help: (self model
				 ifNil: [ 'The id notes use to refer to the task list' ]
				 ifNotNil: [ :task | 'Id, to link from notes: {1}. Click to change it' format: { task id } ])
]

{ #category : 'updating' }
NTTaskHeaderPresenter >> updatePresenter [
	"Show the name, project, id and status of the model"

	self updateTitle.
	projectInput text: ((self model ifNotNil: [ :task | task project ]) ifNil: [ '' ]).
	self updateIdButton.
	self updateStatus
]

{ #category : 'updating' }
NTTaskHeaderPresenter >> updateStatus [
	"The status label only says when the task list is no longer open: Finished (all its items are done) or Abandoned"

	| task |
	task := self model.
	statusLabel label: ((task isNil or: [ task isOpen ])
			 ifTrue: [ '' ]
			 ifFalse: [ task status asString capitalized ])
]

{ #category : 'updating' }
NTTaskHeaderPresenter >> updateTitle [

	titleInput text: (self model ifNil: [ '' ] ifNotNil: [ :task | task title ])
]

{ #category : 'events' }
NTTaskHeaderPresenter >> whenIdRequestedDo: aBlock [
	"aBlock is run by the … button, to ask another id"

	idRequestedBlock := aBlock
]

{ #category : 'events' }
NTTaskHeaderPresenter >> whenTaskChangedDo: aBlock [
	"aBlock is run when Enter changed the name or the project of the task list, to save it"

	changedBlock := aBlock
]
