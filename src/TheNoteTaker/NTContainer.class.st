"
I am a container who hold notes and tags. Usually the list of tags does not have duplicates names.

I can load a folder of notes and generates all the notes and their tags. Loading skips the `.trash` and `.history` folders.

I have methods to create notes and tags, and for searching by their contents/names.

## Safety of the note files

- `recoverInterruptedSavesIn:` finishes the saves interrupted between the steps of `NTNote>>#save`: a temporary file whose note file is missing becomes the note file, a temporary file next to its note file may be incomplete and is deleted.
- When I load a note, I read its `id` and the fingerprint of its contents (`contentsHash`) from its metadata; a fingerprint not matching the contents marks the note as changed outside (`NTNote>>#hasChangedOutside`).
- `giveNewIdsToCopies` gives a new id to the notes having the id of another one, as a copied file has. The original keeps its id: the note having a history, else the note with the oldest file.
- `notesWithSameContents` answers the groups of notes having the same fingerprint, without comparing their contents.

"
Class {
	#name : 'NTContainer',
	#superclass : 'Object',
	#instVars : [
		'notes',
		'tags'
	],
	#category : 'TheNoteTaker-Core',
	#package : 'TheNoteTaker',
	#tag : 'Core'
}

{ #category : 'adding - notes' }
NTContainer >> addNote: aNTNoteObject [

	self notes add: aNTNoteObject
]

{ #category : 'adding - notes' }
NTContainer >> addNoteFromFileReference: aFileReference [
	"Add a new note with title aString to the receiver's notes"

	| newNote |
	self notes 
		detect: [ :note | note fileReference = aFileReference ] 
		ifFound: [ :note | ^ note]. 
	newNote := NTNote newFromFileReference: aFileReference.
	self loadFileContents: aFileReference contents for: newNote.
	self addNote: newNote.
	^ newNote
]

{ #category : 'adding - notes' }
NTContainer >> addNoteNamed: aString [
	"Add a new empty note with title aString to the receiver's notes."

	| note |
	note := NTNote content: aString.
	self addNote: note.
	^ note
]

{ #category : 'adding - tags' }
NTContainer >> addTagNamed: aString [

	| tag |
	tag := NTTag newNamed: aString.
	self tags add: tag.
	^ tag 
]

{ #category : 'loading - note' }
NTContainer >> dateAt: aKey in: aMetaData ifAbsent: aBlock [
	"Answer the <DateAndTime> stored under aKey in aMetaData, or the value of aBlock when missing"

	| value |
	self flag: #SD.
	"why can we have both a string or a date and time and all this logic 
	looks suspicious"
	value := aMetaData at: aKey ifAbsent: [ ^ aBlock value asDateAndTime ].
	^ value isString
		  ifTrue: [ DateAndTime fromString: value ]
		  ifFalse: [ value asDateAndTime ]
]

{ #category : 'accessing - tags' }
NTContainer >> ensureTagNamed: aString [
	"Answer the tag named aString, once cleaned (see NTTag class>>#cleanName:), adding it when not already present"

	| name |
	name := NTTag cleanName: aString.
	^ self tags detect: [ :each | each tagName = name ] ifNone: [ self addTagNamed: name ]
]

{ #category : 'checking' }
NTContainer >> giveNewIdsToCopies [
	"Give a new identifier to each note having the identifier of another one, as a copied note file has, and answer these notes.
	The original keeps its identifier: the note having a history, else the note with the oldest file"

	| copies |
	copies := OrderedCollection new.
	(self notes groupedBy: [ :each | each id ]) do: [ :group |
			group size > 1 ifTrue: [
					(group asArray sorted: [ :a :b | self isOriginal: a before: b ]) allButFirst do: [ :each |
							each id: nil.
							copies add: each ] ] ].
	^ copies
]

{ #category : 'loading - note' }
NTContainer >> importFolder: aFolder [
	aFolder ensureCreateDirectory.
	self noteFilesIn: aFolder do: [ :fileRef | self addNoteFromFileReference: fileRef ]
]

{ #category : 'initialization' }
NTContainer >> initialize [

	super initialize.
	self notes: OrderedCollection new.
	self rawTags: OrderedCollection new
]

{ #category : 'testing' }
NTContainer >> isNoteFile: aFileReference [
	"Text and Markdown files are notes, but the task lists that may share the folder (ending with .tasks.md, see NTTaskRepository class>>#taskFileSuffix) and the contacts (ending with .contact.md, see NTContactRepository class>>#contactFileSuffix)"

	| name |
	name := aFileReference basename asLowercase.
	((name endsWith: '.tasks.md') or: [ name endsWith: '.contact.md' ]) ifTrue: [ ^ false ].
	^ #( 'txt' 'md' 'text' ) includes: aFileReference extension asLowercase
]

{ #category : 'private - checking' }
NTContainer >> isOriginal: aNote before: anotherNote [
	"Answer whether aNote is more likely than anotherNote to be the original of two notes having the same identifier"

	| history anotherHistory |
	history := aNote historyFolder exists.
	anotherHistory := anotherNote historyFolder exists.
	history = anotherHistory ifFalse: [ ^ history ].
	^ aNote fileReference creationTime <= anotherNote fileReference creationTime
]

{ #category : 'loading - note' }
NTContainer >> loadFileContents: aString for: aNTNote [
	NTNote splitFileContents: aString into: [ :metaData :fileContents |
		metaData ifNil: [ ^ self ].
		aNTNote contents: fileContents.
		self loadMetaData: metaData for: aNTNote ]
]

{ #category : 'loading - note' }
NTContainer >> loadMetaData: aString for: aNTNote [

	| metaData tagsString |
	metaData := (MicrodownParser parse: aString) metaDataElement.
	aNTNote creationDate: (self dateAt: 'creationDate' in: metaData ifAbsent: [ aNTNote fileReference creationTime ]).
	aNTNote modificationDate: (self dateAt: 'lastModificationDate' in: metaData ifAbsent: [ aNTNote fileReference modificationTime ]).
	(metaData at: 'id' ifAbsent: [ nil ]) ifNotNil: [ :value | aNTNote id: value ].
	(metaData at: 'contentsHash' ifAbsent: [ nil ]) ifNotNil: [ :value |
			aNTNote
				storedContentsHash: value;
				changedOutside: value ~= aNTNote contentsHash ].
	tagsString := metaData at: 'tags' ifAbsent: [ ^ self ].
	tagsString ifNil: [ ^ self ].
	((tagsString substrings: ',') collect: [ :each | NTTag cleanName: each ] thenReject: [ :each | each isEmpty ]) do: [ :each |
		(self ensureTagNamed: each) addNote: aNTNote ]
]

{ #category : 'private' }
NTContainer >> noteFilesIn: aFolder do: aBlock [
	"Evaluate aBlock with each note file in aFolder and its subfolders.
	Trash and history folders and folders that cannot be read are skipped"

	| entries |
	entries := [ aFolder children ]
		           on: FileException
		           do: [ ^ self ].
	entries do: [ :each |
			each isDirectory
				ifTrue: [
						({
							 self trashFolderName.
							 NTNote historyFolderName } includes: each basename) ifFalse: [ self noteFilesIn: each do: aBlock ] ]
				ifFalse: [ (self isNoteFile: each) ifTrue: [ aBlock value: each ] ] ]
]

{ #category : 'accessing - notes' }
NTContainer >> notes [

	^ notes
]

{ #category : 'accessing - notes' }
NTContainer >> notes: aCollection [
    
	notes := aCollection
]

{ #category : 'accessing - tags' }
NTContainer >> notes: aNotesCollection withTags: aTagsCollection [
	"Select the notes which defines a given list of tags"
	
	| noteCollection |
	noteCollection := aNotesCollection.
	aTagsCollection do: [ :tag |
		noteCollection := noteCollection select: [ :n | n tags includes: tag ]].

	^ noteCollection
]

{ #category : 'accessing - notes' }
NTContainer >> notesContentsMatching: aString [
	"Answer a <Collection> with <Note> objects whose contents matched named aString"
	
	| pattern |
	pattern := '*' , aString , '*'.
	^ self notes select: [ :n | pattern match: n contents ]
]

{ #category : 'accessing - notes' }
NTContainer >> notesCount [
	"Answer an <Integer> representing how many notes the receiver includes"
	
	^ self notes size
]

{ #category : 'checking' }
NTContainer >> notesWithSameContents [
	"Answer the groups of notes having the same contents, found by their fingerprints"

	^ ((self notes groupedBy: [ :each | each contentsHash ]) values select: [ :each | each size > 1 ]) asArray
]

{ #category : 'private' }
NTContainer >> rawTags: aCollection [
	"Private use ensureTagNamed: to add tags."
	
	tags := aCollection
]

{ #category : 'loading - note' }
NTContainer >> recoverInterruptedSavesIn: aFolder [
	"Finish the saves of notes in aFolder that were interrupted, and answer the note files they recovered.
	A temporary file whose note file is missing was written completely before the note file was moved into the history: it becomes the note file. A temporary file next to its note file may be incomplete: it is deleted"

	| recovered |
	recovered := OrderedCollection new.
	aFolder exists ifFalse: [ ^ recovered ].
	(aFolder allChildrenMatching: '.*.' , NTNote temporaryExtension) do: [ :temporary |
			| file |
			file := temporary parent / (temporary basename allButFirst withoutSuffix: '.' , NTNote temporaryExtension).
			file exists
				ifTrue: [ temporary delete ]
				ifFalse: [
						temporary moveTo: file.
						recovered add: file ] ].
	^ recovered
]

{ #category : 'removing - notes' }
NTContainer >> removeNotes: aCollectionOfNTNoteObject [
	"Remove the notes from the receiver's notes. Answer the receiver"

	self notes removeAll: aCollectionOfNTNoteObject
]

{ #category : 'accessing - tags' }
NTContainer >> removeTag: aNTTag fromNote: aNTNote [
	"Remove aNTTag from aNTNote, and from the receiver when no note uses it anymore"

	aNTNote removeTag: aNTTag.
	aNTTag notes ifEmpty: [ self tags remove: aNTTag ifAbsent: [ ] ]
]

{ #category : 'loading - note' }
NTContainer >> replaceFolder: aFolder [

	self notes: OrderedCollection new.
	self rawTags: OrderedCollection new.
	self importFolder: aFolder
]

{ #category : 'accessing - tags' }
NTContainer >> tags [
	"Answer the receiver's <Collection> of <NTNoteObject>"

	^ tags
]

{ #category : 'accessing - tags' }
NTContainer >> tagsNameMatching: aString [
	"Answer a <Collection> with <NoteObject> objects whose title matched named aString"

	| pattern |
	pattern := '*' , aString , '*'.
	^ self tags select: [ :n | pattern match: n tagName ]
]

{ #category : 'removing - notes' }
NTContainer >> trashFolderName [
	"Answer the name of the folder, next to a note, in which the note is moved when trashed"

	^ '.trash'
]

{ #category : 'removing - notes' }
NTContainer >> trashNote: aNTNote [
	"Move the file of aNTNote in the trash folder next to it and remove the note from the receiver"

	| trashFolder |
	aNTNote exists ifTrue: [
			trashFolder := aNTNote folderReference / self trashFolderName.
			trashFolder ensureCreateDirectory.
			aNTNote fileReference moveTo: trashFolder / (NTISOFileNamer new uniqueName: aNTNote fileName in: trashFolder) ].
	aNTNote tags copy do: [ :tag | self removeTag: tag fromNote: aNTNote ].
	self removeNotes: { aNTNote }
]
