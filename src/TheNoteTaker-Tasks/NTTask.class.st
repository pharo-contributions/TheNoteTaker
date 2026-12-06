"
I represent a task: a titled list of items, saved as one file.

```
{
  ""title"" : ""Pharo 14 release"",
  ""project"" : ""Pharo"",
  ""status"" : ""open"",
  ...
}

- [x] Freeze API @done(2026-11-02)
- [ ] Write release notes @due(2026-11-15)
```

## Responsibility:

- I know my title, my project, my status (`#open`, `#finished` or `#abandoned`), my dates and my ordered items.
- I apply the status rules: I am finished when I have items and all are done; I go back to open when an item is added or unticked; `#abandoned` is only set by hand and never changed by me.
- I keep the metadata entries I do not understand, so they are written back unchanged.

## Collaborators: 

- `NTTaskItem`: my items.
- `NTTaskReader` / `NTTaskWriter`: read me from and write me to text.
- `NTTaskRepository`: loads, saves and names my file.

## Public API and Key Messages

- `NTTask title: 'Pharo 14 release'`
- `addItem:`, `addItemTitled:on:` (adds `@created`), `removeItem:`, `moveItem:to:`
- `updateStatusOn: aDate` (also `updateStatus`), `abandon`, `reopen`
- `isOpen`, `isFinished`, `isAbandoned`, `isClosed`, `projectName` ('No project' when no project)
- `doneCount`, `itemCount`

```
| task |
task := NTTask title: 'Move office'.
(task addItemTitled: 'Book movers' on: Date today) markDoneOn: Date today.
task updateStatus.
task isFinished  ""true""
```

See `NTTask class >> #examplePharoRelease`.

## Internal Representation

- `status`: a Symbol; `finishedDate`: a Date or nil.
- `creationDate`, `lastModificationDate`: DateAndTime or nil.
- `items`: an OrderedCollection of `NTTaskItem`.
- `otherMetadata`: an OrderedDictionary of metadata entries I do not interpret.
- `fileReference`: my file, set by the repository, nil for a task never saved.

`textAfter` is the free text written after the last item; the free text above an item belongs to it (`NTTaskItem>>#textBefore`). Removing an item keeps its free text in place.

`id` names the task list for links from notes. A new task list gets its title (made unique by its repository); a task list without one uses its title until it is saved, then keeps it (`fixId`) so that links stay valid when the title changes.
"
Class {
	#name : 'NTTask',
	#superclass : 'Object',
	#instVars : [
		'title',
		'status',
		'finishedDate',
		'creationDate',
		'lastModificationDate',
		'items',
		'otherMetadata',
		'fileReference',
		'textAfter',
		'project',
		'id'
	],
	#category : 'TheNoteTaker-Tasks-Model',
	#package : 'TheNoteTaker-Tasks',
	#tag : 'Model'
}

{ #category : 'accessing' }
NTTask class >> closedProjectName [
	"The special project that lists finished and abandoned tasks."

	^ 'Finished / Abandoned'
]

{ #category : 'examples' }
NTTask class >> exampleFinished [

	<sampleInstance>
	| task day |
	day := Date year: 2026 month: 10 day: 12.
	task := self title: 'Move office'.
	task project: 'Admin'.
	(task addItemTitled: 'Book movers' on: day) markDoneOn: day.
	(task addItemTitled: 'Pack books' on: day) markDoneOn: day + 9 days.
	task updateStatusOn: day + 9 days.
	^ task
]

{ #category : 'examples' }
NTTask class >> examplePharoRelease [

	<sampleInstance>
	| task day |
	day := Date year: 2026 month: 11 day: 4.
	task := self title: 'Pharo 14 release'.
	task project: 'Pharo'.
	task creationDate: day asDateAndTime.
	(task addItemTitled: 'Freeze API' on: day) markDoneOn: day + 1 day.
	(task addItemTitled: 'Write release notes' on: day)
		due: day + 11 days;
		prio: 'high';
		addTag: 'release'.
	(task addItemTitled: 'Sign-off' on: day) waitingOthers: 'Marcus'.
	^ task
]

{ #category : 'accessing' }
NTTask class >> statuses [
	"Answer the statuses a task can have, as written in the file."

	^ #( #open #finished #abandoned )
]

{ #category : 'instance creation' }
NTTask class >> title: aString [

	^ self new
		  title: aString;
		  yourself
]

{ #category : 'accessing' }
NTTask class >> unsortedProjectName [

	^ 'No project'
]

{ #category : 'status' }
NTTask >> abandon [
	"Mark me as dropped. Only a person does this; status rules never change it."

	status := #abandoned.
	finishedDate := nil
]

{ #category : 'items' }
NTTask >> addItem: anItem [

	items add: anItem.
	^ anItem
]

{ #category : 'items' }
NTTask >> addItemTitled: aString [

	^ self addItemTitled: aString on: Date today
]

{ #category : 'items' }
NTTask >> addItemTitled: aString on: aDate [
	"Add a new item, recording its creation date with @created."

	^ self addItem: ((NTTaskItem title: aString)
			   createdDate: aDate;
			   yourself)
]

{ #category : 'accessing' }
NTTask >> allTags [

	^ (items flatCollect: [ :each | each tags ] as: OrderedCollection)
		  removeDuplicates;
		  yourself
]

{ #category : 'status' }
NTTask >> areAllItemsDone [

	^ items isNotEmpty and: [ items allSatisfy: [ :each | each isDone ] ]
]

{ #category : 'accessing' }
NTTask >> creationDate [

	^ creationDate
]

{ #category : 'accessing' }
NTTask >> creationDate: aDateAndTime [

	creationDate := aDateAndTime
]

{ #category : 'accessing' }
NTTask >> doneCount [

	^ items count: [ :each | each isDone ]
]

{ #category : 'accessing' }
NTTask >> fileReference [

	^ fileReference
]

{ #category : 'accessing' }
NTTask >> fileReference: aFileReference [

	fileReference := aFileReference
]

{ #category : 'accessing' }
NTTask >> finishedDate [

	^ finishedDate
]

{ #category : 'accessing' }
NTTask >> finishedDate: aDateOrNil [

	finishedDate := aDateOrNil ifNotNil: [ :date | date asDate ]
]

{ #category : 'accessing' }
NTTask >> fixId [
	"Keep my current id even when my title changes later, so that links from notes stay valid"

	id := self id
]

{ #category : 'testing' }
NTTask >> hasOwnId [
	"Answer whether my id was given, rather than taken from my title"

	^ id isNotNil and: [ id isNotEmpty ]
]

{ #category : 'accessing' }
NTTask >> id [
	"Answer the identifier notes use to refer to me. It is given when I am created, my title by default; a task list without one uses its title"

	^ (id isNil or: [ id isEmpty ])
		  ifTrue: [ title ]
		  ifFalse: [ id ]
]

{ #category : 'accessing' }
NTTask >> id: aString [

	id := aString
]

{ #category : 'initialization' }
NTTask >> initialize [

	super initialize.
	title := ''.
	status := #open.
	items := OrderedCollection new.
	otherMetadata := OrderedDictionary new
]

{ #category : 'testing' }
NTTask >> isAbandoned [

	^ status = #abandoned
]

{ #category : 'testing' }
NTTask >> isClosed [

	^ self isOpen not
]

{ #category : 'testing' }
NTTask >> isFinished [

	^ status = #finished
]

{ #category : 'testing' }
NTTask >> isOpen [

	^ status = #open
]

{ #category : 'accessing' }
NTTask >> itemCount [

	^ items size
]

{ #category : 'accessing' }
NTTask >> items [

	^ items
]

{ #category : 'private' }
NTTask >> join: aText with: anotherText [
	"Answer the lines of aText followed by those of anotherText"

	anotherText ifEmpty: [ ^ aText ].
	(aText isEmpty or: [ aText last = Character lf ]) ifTrue: [ ^ aText , anotherText ].
	^ aText , String lf , anotherText
]

{ #category : 'accessing' }
NTTask >> lastModificationDate [

	^ lastModificationDate
]

{ #category : 'accessing' }
NTTask >> lastModificationDate: aDateAndTime [

	lastModificationDate := aDateAndTime
]

{ #category : 'status' }
NTTask >> latestDoneDate [

	| dates |
	dates := items collect: [ :each | each doneDate ] thenSelect: [ :each | each isNotNil ].
	^ dates ifEmpty: [ nil ] ifNotEmpty: [ dates max ]
]

{ #category : 'items' }
NTTask >> moveItem: anItem to: anIndex [
	"Move anItem to position anIndex; the order of items is their order in the file."

	items remove: anItem.
	items add: anItem beforeIndex: anIndex
]

{ #category : 'accessing' }
NTTask >> otherMetadata [

	^ otherMetadata
]

{ #category : 'printing' }
NTTask >> printOn: aStream [

	super printOn: aStream.
	aStream
		nextPutAll: ' (';
		nextPutAll: title;
		space;
		print: self doneCount;
		nextPut: $/;
		print: self itemCount;
		space;
		nextPutAll: status;
		nextPut: $)
]

{ #category : 'accessing' }
NTTask >> project [

	^ project
]

{ #category : 'accessing' }
NTTask >> project: aStringOrNil [

	project := aStringOrNil
]

{ #category : 'accessing' }
NTTask >> projectName [
	"Answer the project shown in the UI: tasks without a project go to 'No project'."

	^ (project isNil or: [ project isEmpty ])
		  ifTrue: [ self class unsortedProjectName ]
		  ifFalse: [ project ]
]

{ #category : 'items' }
NTTask >> removeItem: anItem [
	"Remove anItem; the free text above it stays in place, above the next item or at the end"

	| index text |
	index := items indexOf: anItem.
	text := anItem textBefore.
	items remove: anItem.
	text ifNotEmpty: [
			index <= items size
				ifTrue: [ (items at: index) textBefore: (self join: text with: (items at: index) textBefore) ]
				ifFalse: [ textAfter := self join: text with: self textAfter ] ].
	anItem textBefore: ''.
	^ anItem
]

{ #category : 'status' }
NTTask >> reopen [

	status := #open.
	finishedDate := nil
]

{ #category : 'copying' }
NTTask >> replaceContentsFrom: aTask [
	"Take the contents of aTask (typically read back from the Text tab), keeping my identity and my file."

	title := aTask title.
	id := aTask id.
	project := aTask project.
	status := aTask status.
	finishedDate := aTask finishedDate.
	creationDate := aTask creationDate ifNil: [ creationDate ].
	lastModificationDate := aTask lastModificationDate ifNil: [ lastModificationDate ].
	items := aTask items copy.
	textAfter := aTask textAfter.
	otherMetadata := aTask otherMetadata copy
]

{ #category : 'copying' }
NTTask >> replaceItemsFrom: aTask [
	"Take the items and free text of aTask (typically read back from the Text tab, which hides the metadata), keeping my metadata, my identity and my file"

	items := aTask items copy.
	textAfter := aTask textAfter
]

{ #category : 'accessing' }
NTTask >> status [

	^ status
]

{ #category : 'accessing' }
NTTask >> status: aSymbol [

	status := aSymbol asSymbol
]

{ #category : 'accessing' }
NTTask >> textAfter [
	"Answer the free text written after the last item of the file, '' when there is none"

	^ textAfter ifNil: [ '' ]
]

{ #category : 'accessing' }
NTTask >> textAfter: aString [

	textAfter := aString
]

{ #category : 'accessing' }
NTTask >> title [

	^ title
]

{ #category : 'accessing' }
NTTask >> title: aString [

	title := aString
]

{ #category : 'status' }
NTTask >> updateStatus [

	self updateStatusOn: Date today
]

{ #category : 'status' }
NTTask >> updateStatusOn: aDate [
	"Apply the status rules: finished when there are items and all are done, open otherwise. An abandoned task is never changed. aDate is the finished date used when no item has a @done date."

	self isAbandoned ifTrue: [ ^ self ].
	self areAllItemsDone
		ifTrue: [
				status := #finished.
				finishedDate ifNil: [ finishedDate := (self latestDoneDate ifNil: [ aDate ]) asDate ] ]
		ifFalse: [
				status := #open.
				finishedDate := nil ]
]
