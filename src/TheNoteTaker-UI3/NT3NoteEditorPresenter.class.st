"
I edit the text of one note, with an information line above it, and highlight the words searched.

## Responsibility:

- I show the whole contents of a note (its first line is the title) and put the edits into the note as they are typed; without a note I am empty and read-only.
- I save the note on Cmd+S and, on Cmd+L, bring it back to what it was when it was shown, and save it.
- I highlight the matches of an `NT3TextQuery`, put the cursor on the first one, and select the next or previous one (Cmd+G, Cmd+Shift+G).

## Collaborators:

- `NT3Application`: told of each edit (`noteEdited:`), saves the notes and knows which are unsaved.
- `NT3NotePreview`: gives my information line; `NT3TextQuery`: gives the ranges to highlight.
- `NT3NoteTakerPresenter`: sets my note and query, and listens to the edits.

## Public API and Key Messages

- `note:` (nil for none), `note`, `textQuery:`, `matchRanges`.
- `save`, `discardEdits`, `selectNextMatch`, `selectPreviousMatch`, `updateInfo`.
- `whenNoteEditedDo:` (the block receives the note).

```
NT3NoteEditorPresenter example open
```

## Internal Representation

- `infoLabel`: a label; `textEditor`: an `SpCodePresenter` without syntax highlight nor line numbers.
- `contentsWhenSelected`, `modificationDateWhenSelected`: what Cmd+L brings back.
- `isSettingText`: true while I set the text myself, so that it is not taken as an edit.

## Links to task lists

A note links to a task list with `@task(id)` (`NTTaskLink`), id being the id of the task list.
- Typing `@task(` opens a chooser of the task lists (`NT3TaskLinkChooser`); the one chosen completes the link.
- The menu has Link to task list… (insert a link at the cursor) and Open task list (the link under the cursor).
- Links are underlined; Cmd+click on one opens its task list. The text area gives Cmd+click to its menu, unless a text action under the click takes it: each link carries one (`updateLinkActions`).
- Opening a link gives its task list to the block of `whenTaskLinkOpenedDo:`; the note taker then shows it in the tasks pane. An unknown id is said, nothing opens.
"
Class {
	#name : 'NT3NoteEditorPresenter',
	#superclass : 'SpPresenter',
	#instVars : [
		'infoLabel',
		'textEditor',
		'note',
		'textQuery',
		'matchRanges',
		'contentsWhenSelected',
		'modificationDateWhenSelected',
		'isSettingText',
		'noteEditedBlocks',
		'taskLinkBlock'
	],
	#category : 'TheNoteTaker-UI3',
	#package : 'TheNoteTaker-UI3'
}

{ #category : 'examples' }
NT3NoteEditorPresenter class >> example [
	"An editor showing the first sample note"

	<sampleInstance>
	| application |
	application := NT3Application example.
	^ (self newApplication: application)
		  note: application container notes first;
		  yourself
]

{ #category : 'examples' }
NT3NoteEditorPresenter class >> scriptOpen [
	"Open an editor on the first sample note"

	<example>
	^ self example open
]

{ #category : 'task links' }
NT3NoteEditorPresenter >> completeLinkWith: aTask [
	"The cursor is after @task( and the id being typed: replace that id with the one of aTask and close the link"

	| position partial |
	position := textEditor cursorPositionIndex.
	partial := (NTTaskLink partialIdBefore: position in: textEditor text asString) ifNil: [ ^ self insertLinkTo: aTask ].
	self insertText: aTask id , ')' replacingFrom: position - partial size to: position - 1
]

{ #category : 'initialization' }
NT3NoteEditorPresenter >> connectPresenters [

	textEditor
		whenTextChangedDo: [ :newText | self textChanged: newText ];
		whenSubmitDo: [ :text | self save ];
		whenResetDo: [ self discardEdits ];
		addShortcutWith: [ :action |
				action
					shortcutKey: $g actionModifier;
					action: [ self selectNextMatch ] ];
		addShortcutWith: [ :action |
				action
					shortcutKey: $g shift actionModifier;
					action: [ self selectPreviousMatch ] ].
	textEditor addActionGroup: self taskLinkActions.
	"Cmd+click on a @task(id) link opens its task list: the click has put the cursor in it"
	textEditor eventHandler whenMouseUpDo: [ :event |
		(event commandKeyPressed or: [ event controlKeyPressed ]) ifTrue: [
			self application defer: [ self openLinkAtCursor ] ] ]
]

{ #category : 'layout' }
NT3NoteEditorPresenter >> defaultLayout [

	^ SpBoxLayout newTopToBottom
		  spacing: 4;
		  add: infoLabel expand: false;
		  add: textEditor;
		  yourself
]

{ #category : 'actions' }
NT3NoteEditorPresenter >> discardEdits [
	"Bring the note back to its contents and modification date when it was selected, and save it"

	note ifNil: [ ^ self ].
	note
		contents: contentsWhenSelected;
		modificationDate: modificationDateWhenSelected.
	self application
		noteEdited: note;
		saveNote: note.
	self showNote.
	noteEditedBlocks do: [ :each | each value: note ]
]

{ #category : 'accessing' }
NT3NoteEditorPresenter >> infoText [

	^ infoLabel label
]

{ #category : 'initialization' }
NT3NoteEditorPresenter >> initializePresenters [

	isSettingText := false.
	textQuery := NT3TextQuery text: ''.
	matchRanges := #(  ).
	noteEditedBlocks := OrderedCollection new.
	infoLabel := self newLabel
		             addStyle: 'ntDetail';
		             addStyle: 'dim';
		             yourself.
	textEditor := self newCode
		              withoutSyntaxHighlight;
		              withoutLineNumbers;
		              beWrapWord;
		              yourself.
	self showNote
]

{ #category : 'task links' }
NT3NoteEditorPresenter >> insertLinkTo: aTask [
	"Insert @task(id of aTask) at the cursor"

	| position |
	position := textEditor cursorPositionIndex ifNil: [ textEditor text size + 1 ].
	self insertText: (NTTaskLink writeId: aTask id) replacingFrom: position to: position - 1
]

{ #category : 'task links' }
NT3NoteEditorPresenter >> insertText: aString replacingFrom: start to: stop [
	"Replace the characters start to stop of the note text (none when stop < start) with aString, as an edit of the user, and put the cursor after it"

	| text |
	text := textEditor text asString.
	textEditor text: (text copyReplaceFrom: start to: stop with: aString).
	textEditor cursorPositionIndex: start + aString size
]

{ #category : 'task links' }
NT3NoteEditorPresenter >> linkAtCursor [
	"Answer the @task(id) link under the cursor, or nil"

	note ifNil: [ ^ nil ].
	^ NTTaskLink in: textEditor text asString at: textEditor cursorPositionIndex
]

{ #category : 'task links' }
NT3NoteEditorPresenter >> linkClickActionFor: aTaskLink [
	"A Cmd+click on the link opens its task list. The text area looks at the actions of the text before using Cmd+click for its menu: a plain click still places the cursor"

	^ TextAction new
		  actOnClickBlock: [ :attribute :event |
				  (event commandKeyPressed or: [ event controlKeyPressed ])
					  ifTrue: [
							  self application defer: [ self openTaskLink: aTaskLink ].
							  true ]
					  ifFalse: [ false ] ];
		  yourself
]

{ #category : 'task links' }
NT3NoteEditorPresenter >> linkPrefixJustTyped: newContents after: oldContents [
	"Answer whether the edit from oldContents to newContents typed the ( of @task(.
	The typed position is found by comparing the texts: the editor announces the change before it moves its cursor"

	| index |
	newContents size = (oldContents size + 1) ifFalse: [ ^ false ].
	index := (1 to: oldContents size) detect: [ :i | (oldContents at: i) ~= (newContents at: i) ] ifNone: [ newContents size ].
	^ (newContents at: index) = $( and: [ (NTTaskLink partialIdBefore: index + 1 in: newContents) = '' ]
]

{ #category : 'accessing' }
NT3NoteEditorPresenter >> matchRanges [
	"Answer the intervals of the text where the words of the text query occur"

	^ matchRanges
]

{ #category : 'matches' }
NT3NoteEditorPresenter >> moveToFirstMatch [
	"Put the cursor at the start of the first match, without selecting it, so that the editor shows it"

	matchRanges ifEmpty: [ ^ self ].
	textEditor selectionInterval: (matchRanges first first to: matchRanges first first - 1)
]

{ #category : 'task links' }
NT3NoteEditorPresenter >> newTaskLinkChooser [

	^ (NT3TaskLinkChooser newApplication: self application)
		  repository: self tasksRepository;
		  yourself
]

{ #category : 'accessing' }
NT3NoteEditorPresenter >> note [

	^ note
]

{ #category : 'accessing' }
NT3NoteEditorPresenter >> note: aNote [
	"Show aNote, or nothing when aNote is nil. Discarding edits brings back aNote as it is now"

	note := aNote.
	note ifNotNil: [
		contentsWhenSelected := note contents.
		modificationDateWhenSelected := note modificationDate ].
	self showNote.
	self moveToFirstMatch
]

{ #category : 'task links' }
NT3NoteEditorPresenter >> openLinkAtCursor [
	"Open the task list of the link under the cursor (menu Open task list, Cmd+click)"

	self linkAtCursor ifNotNil: [ :link | self openTaskLink: link ]
]

{ #category : 'task links' }
NT3NoteEditorPresenter >> openTaskLink: aTaskLink [
	"Give the task list of aTaskLink to the block of whenTaskLinkOpenedDo:; say so when no task list has its id"

	| task |
	task := self tasksRepository taskWithId: aTaskLink id.
	task ifNil: [ ^ self inform: ('No task list has the id {1}' format: { aTaskLink id printString }) ].
	taskLinkBlock ifNotNil: [ taskLinkBlock value: task ]
]

{ #category : 'task links' }
NT3NoteEditorPresenter >> requestLinkCompletion [
	"@task( was just typed: choose a task list to complete the link with"

	self newTaskLinkChooser
		whenChosenDo: [ :task | self completeLinkWith: task ];
		openDialog
]

{ #category : 'task links' }
NT3NoteEditorPresenter >> requestTaskLink [
	"Choose a task list and insert a link to it at the cursor (menu Link to task list…)"

	note ifNil: [ ^ self ].
	self newTaskLinkChooser
		whenChosenDo: [ :task | self insertLinkTo: task ];
		openDialog
]

{ #category : 'actions' }
NT3NoteEditorPresenter >> save [
	"Write the note at once"

	note ifNotNil: [ self application saveNote: note ].
	self updateInfo
]

{ #category : 'matches' }
NT3NoteEditorPresenter >> selectNextMatch [
	"Select the first match after the cursor, going back to the first match after the last one"

	| start |
	matchRanges ifEmpty: [ ^ self ].
	start := textEditor selectionInterval first.
	textEditor selectionInterval: (matchRanges detect: [ :each | each first > start ] ifNone: [ matchRanges first ])
]

{ #category : 'matches' }
NT3NoteEditorPresenter >> selectPreviousMatch [
	"Select the last match before the cursor, going to the last match before the first one"

	| start |
	matchRanges ifEmpty: [ ^ self ].
	start := textEditor selectionInterval first.
	textEditor selectionInterval: (matchRanges reverse detect: [ :each | each first < start ] ifNone: [ matchRanges last ])
]

{ #category : 'private' }
NT3NoteEditorPresenter >> settingTextDo: aBlock [
	"Change the text without taking it as an edit of the user"

	isSettingText := true.
	aBlock ensure: [ isSettingText := false ]
]

{ #category : 'private' }
NT3NoteEditorPresenter >> showNote [

	self settingTextDo: [ textEditor text: (note ifNil: [ '' ] ifNotNil: [ note contents ]) ].
	textEditor editable: note isNotNil.
	self updateInfo.
	self updateMatches
]

{ #category : 'task links' }
NT3NoteEditorPresenter >> taskLinkActions [
	"The items of the note editor menu about task links"

	^ SpActionGroup new
		  beDisplayedAsGroup;
		  add: (SpAction new
				   name: 'Link to task list…';
				   description: 'Insert @task(id) at the cursor, choosing the task list';
				   action: [ self requestTaskLink ];
				   actionEnabled: [ note isNotNil ];
				   yourself);
		  add: (SpAction new
				   name: 'Open task list';
				   description: 'Show the task list of the link under the cursor (Cmd+click)';
				   action: [ self openLinkAtCursor ];
				   actionEnabled: [ self linkAtCursor isNotNil ];
				   yourself);
		  yourself
]

{ #category : 'task links' }
NT3NoteEditorPresenter >> tasksRepository [

	^ self application tasksRepository
]

{ #category : 'private' }
NT3NoteEditorPresenter >> textChanged: aText [
	"The user changed the text: put it into the note, which the application then considers unsaved"

	| newContents oldContents |
	(isSettingText or: [ note isNil ]) ifTrue: [ ^ self ].
	newContents := aText asString.
	newContents = note contents ifTrue: [ ^ self ].
	oldContents := note contents.
	note contents: newContents.
	self application noteEdited: note.
	self updateInfo.
	self updateMatches.
	noteEditedBlocks do: [ :each | each value: note ].
	"typing @task( proposes the task lists to link to"
	(self linkPrefixJustTyped: newContents after: oldContents) ifTrue: [
		self application defer: [ self requestLinkCompletion ] ]
]

{ #category : 'accessing' }
NT3NoteEditorPresenter >> textEditor [

	^ textEditor
]

{ #category : 'accessing' }
NT3NoteEditorPresenter >> textQuery: aTextQuery [
	"Highlight the words of aTextQuery in the text"

	textQuery := aTextQuery.
	self updateMatches
]

{ #category : 'updating' }
NT3NoteEditorPresenter >> updateInfo [

	infoLabel label: (note
			 ifNil: [ '' ]
			 ifNotNil: [ (NT3NotePreview note: note today: Date today) infoLineUnsaved: (self application isUnsaved: note) ])
]

{ #category : 'task links' }
NT3NoteEditorPresenter >> updateLinkActions [
	"Put a click action on each @task(id) link of the text shown"

	textEditor withAdapterDo: [ :adapter |
			| area text |
			area := adapter widget textArea.
			text := area text.
			text removeAttributesThat: [ :each | each class == TextAction ] replaceAttributesThat: [ :each | false ] by: [ :each | each ].
			(NTTaskLink allIn: text asString) do: [ :each |
				text addAttribute: (self linkClickActionFor: each) from: each interval first to: each interval last ] ]
]

{ #category : 'private' }
NT3NoteEditorPresenter >> updateMatches [
	"Highlight the matches of the search and underline the @task(id) links"

	| text |
	text := textEditor text asString.
	matchRanges := textQuery rangesIn: text.
	textEditor removeAllTextSegmentDecorations.
	matchRanges do: [ :each |
		textEditor addTextSegmentDecoration: (SpTextPresenterDecorator forHighlight
				 interval: (each first to: each last + 1);
				 yourself) ].
	(NTTaskLink allIn: text) do: [ :each |
		textEditor addTextSegmentDecoration: (SpTextPresenterDecorator new
				 underline: true;
				 underlineColor: Color lightBlue;
				 title: 'Task list ' , each id , ' (Cmd+click to open)';
				 interval: (each interval first to: each interval last + 1);
				 yourself) ].
	self updateLinkActions
]

{ #category : 'events' }
NT3NoteEditorPresenter >> whenNoteEditedDo: aBlock [
	"aBlock receives the note each time the user changes its text"

	noteEditedBlocks add: aBlock
]

{ #category : 'events' }
NT3NoteEditorPresenter >> whenTaskLinkOpenedDo: aBlock [
	"aBlock gets the task list of a link opened from the note"

	taskLinkBlock := aBlock
]
