"
I test `NTTextLinks` on a text presenter that is not opened, except for completion, which needs the cursor. The task lists and the contacts are in a memory file system.
"
Class {
	#name : 'NTTextLinksTest',
	#superclass : 'TestCase',
	#instVars : [
		'application',
		'text',
		'links',
		'tasks',
		'contacts'
	],
	#category : 'TheNoteTaker-Links-UI-Tests',
	#package : 'TheNoteTaker-Links-UI-Tests'
}

{ #category : 'running' }
NTTextLinksTest >> setUp [

	super setUp.
	application := SpApplication new.
	tasks := NTTaskRepository on: FileSystem memory root / 'tasks'.
	contacts := NTContactRepository on: FileSystem memory root / 'contacts'.
	text := SpTextPresenter newApplication: application.
	links := (NTTextLinks on: text)
		         tasksRepository: [ tasks ];
		         contactsRepository: [ contacts ];
		         yourself
]

{ #category : 'tests - completion' }
NTTextLinksTest >> testCompletingAContactLinkWritesTheIdOfTheContact [
	"The cursor is known only once the text is opened"

	| marcus window |
	marcus := contacts newContactNamed: 'Marcus Denker'.
	window := text open.
	[
		text text: 'Ask @contact(mar'.
		text cursorPositionIndex: 17.
		links completeLink: NTContactLink with: marcus.
		self assert: text text asString equals: 'Ask @contact(marcus-denker)' ] ensure: [ window close ]
]

{ #category : 'tests - completion' }
NTTextLinksTest >> testContactLinkChooserFiltersAndChooses [

	| chooser marcus |
	marcus := contacts newContactNamed: 'Marcus Denker'.
	marcus organisation: 'Inria'.
	contacts newContactNamed: 'Anne Dupont'.
	chooser := links newLinkChooserFor: NTContactLink.
	self assert: chooser listPresenter items size equals: 2.
	chooser applyFilter: 'inria'.
	self assert: chooser listPresenter items asArray equals: { marcus }.
	self assert: chooser selectedItem identicalTo: marcus
]

{ #category : 'tests' }
NTTextLinksTest >> testInstallAddsNoMouseHandler [
	"Each link takes its own click (see decorate): a mouse handler on the whole text opened it a second time"

	links install.
	self deny: text hasEventHandler
]

{ #category : 'tests - decorating' }
NTTextLinksTest >> testLinkToAMissingContactSaysSo [

	contacts newContactNamed: 'Marcus Denker'.
	self
		assert: (links decorationFor: (NTContactLink id: 'marcus-denker' interval: (1 to: 23))) title
		equals: 'Contact Marcus Denker (Cmd+click to open)'.
	self
		assert: (links decorationFor: (NTContactLink id: 'anne' interval: (1 to: 14))) title
		equals: 'No contact with id anne (Cmd+click to create it)'
]

{ #category : 'tests - decorating' }
NTTextLinksTest >> testLinkToAMissingTaskListSaysSo [

	self assert: (links decorationFor: (NTTaskLink id: 'week' interval: (1 to: 12))) title equals: 'No task list with id week'
]

{ #category : 'tests - opening' }
NTTextLinksTest >> testOpenContactLinkGivesTheContact [

	| opened marcus |
	marcus := contacts newContactNamed: 'Marcus Denker'.
	links whenContactOpenedDo: [ :contact | opened := contact ].
	links openLink: (NTContactLink id: 'Marcus-Denker' interval: (1 to: 23)).
	self assert: opened identicalTo: marcus
]

{ #category : 'tests - opening' }
NTTextLinksTest >> testOpenMissingContactLinkCreatesNothingWhenCancelled [

	| opened |
	opened := nil.
	links whenContactOpenedDo: [ :contact | opened := contact ].
	SpWindowSimulateOpenModal
		value: [ :dialog | dialog presenter cancel ]
		during: [ links openLink: (NTContactLink id: 'anne-dupont' interval: (1 to: 21)) ].
	self assert: opened isNil.
	self assertEmpty: contacts contacts
]

{ #category : 'tests - opening' }
NTTextLinksTest >> testOpenMissingContactLinkCreatesTheContactWhenConfirmed [

	| opened |
	links whenContactOpenedDo: [ :contact | opened := contact ].
	SpWindowSimulateOpenModal
		value: [ :dialog | dialog presenter accept ]
		during: [ links openLink: (NTContactLink id: 'anne-dupont' interval: (1 to: 21)) ].
	self assert: opened id equals: 'anne-dupont'.
	self assert: opened name equals: 'Anne Dupont'.
	self assert: (contacts contactWithId: 'anne-dupont') identicalTo: opened
]

{ #category : 'tests - opening' }
NTTextLinksTest >> testOpenTaskLinkGivesTheTaskList [

	| opened week |
	week := tasks newTaskTitled: 'Week'.
	links whenTaskOpenedDo: [ :task | opened := task ].
	links openLink: (NTTaskLink id: 'week' interval: (1 to: 12)).
	self assert: opened identicalTo: week
]

{ #category : 'tests - opening' }
NTTextLinksTest >> testOpenUnknownTaskLinkOpensNothing [

	| opened |
	opened := nil.
	links whenTaskOpenedDo: [ :task | opened := task ].
	SpWindowSimulateOpenModal
		value: [ :dialog | dialog presenter accept ]
		during: [ links openLink: (NTTaskLink id: 'nothing' interval: (1 to: 15)) ].
	self assert: opened isNil
]

{ #category : 'tests - opening' }
NTTextLinksTest >> testOpenWaitingLinkGivesTheContact [

	| opened marcus |
	marcus := contacts newContactNamed: 'Marcus Denker'.
	links whenContactOpenedDo: [ :contact | opened := contact ].
	links openLink: (NTWaitingLink id: 'marcus-denker' interval: (1 to: 29)).
	self assert: opened identicalTo: marcus
]

{ #category : 'tests - opening' }
NTTextLinksTest >> testOpenWaitingLinkOfSomeoneElseDoesNothing [
	"@waitingOthers(Bob) without contact Bob is plain text: no contact is offered to be created"

	| opened |
	opened := nil.
	links whenContactOpenedDo: [ :contact | opened := contact ].
	links openLink: (NTWaitingLink id: 'Bob' interval: (1 to: 19)).
	self assert: opened isNil.
	self assertEmpty: contacts contacts
]

{ #category : 'tests - completion' }
NTTextLinksTest >> testTaskLinkChooserFiltersAndChooses [

	| chooser week |
	week := tasks newTaskTitled: 'Week'.
	tasks newTaskTitled: 'Paper'.
	chooser := links newLinkChooserFor: NTTaskLink.
	chooser applyFilter: 'WE'.
	self assert: chooser listPresenter items asArray equals: { week }.
	self assert: chooser selectedItem identicalTo: week
]

{ #category : 'tests - completion' }
NTTextLinksTest >> testTypingTheParenthesisOfAContactLinkIsDetected [

	self assert: (links linkKindJustTyped: 'ask @contact(' after: 'ask @contact') equals: NTContactLink
]

{ #category : 'tests - completion' }
NTTextLinksTest >> testTypingTheParenthesisOfATaskLinkIsDetected [

	self assert: (links linkKindJustTyped: 'a @task(b' after: 'a @taskb') equals: NTTaskLink.
	self assert: (links linkKindJustTyped: 'a @task(' after: 'a @task') equals: NTTaskLink.
	self assert: (links linkKindJustTyped: 'a @task(x' after: 'a @task(') isNil.
	self assert: (links linkKindJustTyped: 'a (b' after: 'a b') isNil
]

{ #category : 'tests - decorating' }
NTTextLinksTest >> testWaitingLinkToAContactIsDecorated [

	contacts newContactNamed: 'Marcus Denker'.
	self
		assert: (links decorationFor: (NTWaitingLink id: 'marcus-denker' interval: (1 to: 29))) title
		equals: 'Waiting for Marcus Denker (Cmd+click to open)'
]

{ #category : 'tests - decorating' }
NTTextLinksTest >> testWaitingLinkToSomeoneElseIsNotDecorated [

	self assert: (links decorationFor: (NTWaitingLink id: 'Bob' interval: (1 to: 19))) isNil
]
