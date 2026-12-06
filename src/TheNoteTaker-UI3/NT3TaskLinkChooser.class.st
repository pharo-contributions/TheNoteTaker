"
I let the user choose a task list to link from a note: a filter field and the task lists whose id, title or project includes the filter, ignoring case (open lists first).

Enter in the filter or a double click chooses the selected task list; Up and Down in the filter move the selection. `whenChosenDo:` gets the task list chosen. The note editor opens me as a dialog, from its menu (Link to task list…) or when `@task(` is typed, with the id typed so far as filter (`filter:`).

	(NT3TaskLinkChooser newApplication: anApplication)
		repository: aTaskRepository;
		filter: 'not';
		whenChosenDo: [ :task | ... ];
		openDialog
"
Class {
	#name : 'NT3TaskLinkChooser',
	#superclass : 'SpPresenter',
	#instVars : [
		'repository',
		'filterInput',
		'taskList',
		'acceptBlock'
	],
	#category : 'TheNoteTaker-UI3',
	#package : 'TheNoteTaker-UI3'
}

{ #category : 'actions' }
NT3TaskLinkChooser >> choose [
	"Give the selected task list to the block of whenChosenDo: and close"

	| task |
	task := taskList selectedItem ifNil: [ ^ self ].
	self withWindowDo: [ :window | window close ].
	acceptBlock value: task
]

{ #category : 'initialization' }
NT3TaskLinkChooser >> connectPresenters [

	filterInput whenTextChangedDo: [ self refresh ].
	filterInput whenSubmitDo: [ :text | self choose ].
	filterInput
		addShortcutWith: [ :action |
				action
					shortcutKey: KeyboardKey down asKeyCombination;
					action: [ self moveSelectionBy: 1 ] ];
		addShortcutWith: [ :action |
				action
					shortcutKey: KeyboardKey up asKeyCombination;
					action: [ self moveSelectionBy: -1 ] ].
	taskList whenActivatedDo: [ :selection | self choose ]
]

{ #category : 'layout' }
NT3TaskLinkChooser >> defaultLayout [

	^ SpBoxLayout newTopToBottom
		  spacing: 4;
		  add: filterInput expand: false;
		  add: taskList;
		  yourself
]

{ #category : 'private' }
NT3TaskLinkChooser >> displayStringOf: aTask [

	| project |
	project := aTask project ifNil: [ '' ] ifNotNil: [ :name | '   ' , name ].
	^ (aTask id = aTask title
		   ifTrue: [ aTask title ]
		   ifFalse: [ aTask title , '  (' , aTask id , ')' ]) , project , (aTask isOpen
		   ifTrue: [ '' ]
		   ifFalse: [ '   [' , aTask status , ']' ])
]

{ #category : 'accessing' }
NT3TaskLinkChooser >> filter: aString [

	filterInput text: aString.
	self refresh
]

{ #category : 'accessing' }
NT3TaskLinkChooser >> filterInput [

	^ filterInput
]

{ #category : 'initialization' }
NT3TaskLinkChooser >> initializeDialogWindow: aDialog [

	aDialog
		title: 'Link to task list';
		initialExtent: 400 @ 320;
		addButton: 'Cancel' do: [ :presenter | presenter close ];
		addDefaultButton: 'Link' do: [ :presenter | self choose ]
]

{ #category : 'initialization' }
NT3TaskLinkChooser >> initializePresenters [

	acceptBlock := [ :task |  ].
	filterInput := self newTextInput
		               placeholder: 'Filter the task lists';
		               yourself.
	taskList := self newList
		            display: [ :task | self displayStringOf: task ];
		            yourself
]

{ #category : 'private' }
NT3TaskLinkChooser >> matchingTasks [
	"Answer the task lists whose id, title or project includes the filter, ignoring case: open ones first, then by title"

	| filter |
	repository ifNil: [ ^ #(  ) ].
	filter := filterInput text asString trimBoth.
	^ (repository tasks select: [ :task |
			   filter isEmpty or: [
					   {
						   task id.
						   task title.
						   task project } anySatisfy: [ :each | each isNotNil and: [ each includesSubstring: filter caseSensitive: false ] ] ] ])
		  asArray sort: [ :a :b |
			  a isOpen = b isOpen
				  ifTrue: [ a title asLowercase <= b title asLowercase ]
				  ifFalse: [ a isOpen ] ]
]

{ #category : 'private' }
NT3TaskLinkChooser >> moveSelectionBy: anInteger [

	| index |
	taskList items ifEmpty: [ ^ self ].
	index := taskList selection selectedIndex + anInteger max: 1.
	taskList selectIndex: (index min: taskList items size)
]

{ #category : 'private' }
NT3TaskLinkChooser >> refresh [

	taskList items: self matchingTasks.
	taskList items ifNotEmpty: [ taskList selectIndex: 1 ]
]

{ #category : 'accessing' }
NT3TaskLinkChooser >> repository: aTaskRepository [

	repository := aTaskRepository.
	self refresh
]

{ #category : 'accessing' }
NT3TaskLinkChooser >> taskList [

	^ taskList
]

{ #category : 'events' }
NT3TaskLinkChooser >> whenChosenDo: aBlock [
	"aBlock gets the task list chosen"

	acceptBlock := aBlock
]
