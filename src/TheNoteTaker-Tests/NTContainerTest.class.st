Class {
	#name : 'NTContainerTest',
	#superclass : 'TestCase',
	#instVars : [
		'noteTakerContainer',
		'ressources',
		'memoryFS'
	],
	#category : 'TheNoteTaker-Tests-Core',
	#package : 'TheNoteTaker-Tests',
	#tag : 'Core'
}

{ #category : 'accessing' }
NTContainerTest class >> resources [
	^ { NTTestResource }
]

{ #category : 'helpers' }
NTContainerTest >> noteFileWithTagsLine: aString [
	"Write a note file whose metadata has aString as tags value, as a person or another tool could write it"

	| file |
	file := memoryFS / 'hand.md'.
	file writeStreamDo: [ :stream |
			stream
				nextPutAll: '{';
				nextPutAll: String crlf;
				nextPutAll: '"tags" : "';
				nextPutAll: aString;
				nextPutAll: '"';
				nextPutAll: String crlf;
				nextPutAll: '}';
				nextPutAll: String crlf;
				nextPutAll: String crlf;
				nextPutAll: 'Hand' ].
	^ file
]

{ #category : 'helpers' }
NTContainerTest >> reloadedTagNamesOf: aNote [
	"Answer the tag names of aNote as read again from its file by a new container"

	| container |
	container := NTContainer new.
	container importFolder: memoryFS.
	^ (container notes detect: [ :each | each fileName = aNote fileName ]) tags collect: [ :each | each tagName ] as: Set
]

{ #category : 'tests - safety' }
NTContainerTest >> savedNote: aString named: aFileName [
	"Answer a note with contents aString saved in the file aFileName of the memory file system"

	^ (NTNote content: aString)
		  folderReference: memoryFS;
		  fileName: aFileName;
		  save;
		  yourself
]

{ #category : 'helpers' }
NTContainerTest >> savedNoteTagged: aCollectionOfNames [

	| note |
	note := NTNote content: 'Groceries'.
	note folderReference: memoryFS.
	aCollectionOfNames do: [ :each | note addTag: (NTTag newNamed: each) ].
	note save.
	^ note
]

{ #category : 'running' }
NTContainerTest >> setUp [

	super setUp.
	noteTakerContainer := NTContainer new.
	memoryFS := FileSystem memory workingDirectory.

	ressources := NTTestResource new
]

{ #category : 'tests - note' }
NTContainerTest >> testAddNewNote [

	noteTakerContainer addNote: (NTNote content: 'Test').
	self assert: noteTakerContainer notesCount equals: 1
]

{ #category : 'tests - note' }
NTContainerTest >> testAddNewNoteByName [

	noteTakerContainer addNoteNamed: 'Test'.
	self assert: noteTakerContainer notesCount equals: 1
]

{ #category : 'tests - note' }
NTContainerTest >> testAddNewNoteFromFileReference [

	| memory note |

	memory := FileSystem memory workingDirectory.
	note := NTNote content: 'TEST'.
	note folderReference: memory.
	note save.

	noteTakerContainer addNoteFromFileReference: note fileReference.

	self assert: noteTakerContainer notesCount equals: 1
]

{ #category : 'tests - tags' }
NTContainerTest >> testAddNewTag [

	noteTakerContainer addTagNamed: 'Tag'.
	self assert: noteTakerContainer tags size equals: 1
]

{ #category : 'tests - note' }
NTContainerTest >> testAddTwoNoteWithSameFileReference [

	| memory note |

	memory := FileSystem memory workingDirectory.
	note := NTNote content: 'TEST'.
	note folderReference: memory.
	note save.

	noteTakerContainer addNoteFromFileReference: note fileReference.
	self assert: noteTakerContainer notesCount equals: 1.
	
	noteTakerContainer addNoteFromFileReference: note fileReference.
	self assert: noteTakerContainer notesCount equals: 1
	
]

{ #category : 'tests - note' }
NTContainerTest >> testAddingNotesWithSameName [
	"Test adding notes with the same name"

	| noteName notes |
	noteName := 'Test'.

	noteName := (noteTakerContainer addNoteNamed: noteName) fileName.
	noteTakerContainer addNoteNamed: noteName.

	notes := noteTakerContainer notes.

	"Two notes should be added"
	self assert: notes size equals: 2
]

{ #category : 'tests' }
NTContainerTest >> testContactsAreNotNotes [

	| files folder |
	folder := FileSystem memory root / 'notes'.
	(folder / 'contacts') ensureCreateDirectory.
	folder / 'contacts' / 'marcus-denker.contact.md' writeStreamDo: [ :s | s nextPutAll: '{ "givenName" : "Marcus" }' ].
	folder / 'a.md' writeStreamDo: [ :s | s nextPutAll: '# A' ].
	files := OrderedCollection new.
	NTContainer new noteFilesIn: folder do: [ :each | files add: each basename ].
	self assert: files asArray equals: #( 'a.md' )
]

{ #category : 'tests - safety' }
NTContainerTest >> testGiveNewIdsToCopies [

	| original copies |
	original := self savedNote: 'first' named: 'note.md'.
	original contents: 'second'.
	original save.
	original fileReference copyTo: memoryFS / 'copy.md'.
	noteTakerContainer importFolder: memoryFS.

	copies := noteTakerContainer giveNewIdsToCopies.

	self assert: (copies collect: [ :each | each fileName ]) asArray equals: #( 'copy.md' ).
	self assert: (noteTakerContainer notes detect: [ :each | each fileName = 'note.md' ]) id equals: original id.
	self deny: copies first id equals: original id
]

{ #category : 'tests - tags' }
NTContainerTest >> testImportEmptyFolder [

	| folderReference |
	self assertEmpty: noteTakerContainer notes.

	folderReference := memoryFS / 'folder' / 'note'.
	folderReference ensureCreateDirectory.

	noteTakerContainer importFolder: folderReference.

	self assert: noteTakerContainer notesCount equals: 0
]

{ #category : 'tests - tags' }
NTContainerTest >> testImportFolder [

	| folderReference fileReference1 fileReference2 fileReference3 |
	self assertEmpty: noteTakerContainer notes.

	folderReference := memoryFS / 'folder' / 'note'.
	folderReference ensureCreateDirectory.

	fileReference1 := folderReference / 'aFileReference1.md'.
	fileReference1 ensureCreateFile.

	fileReference2 := folderReference / 'aFileReference2.md'.
	fileReference2 ensureCreateFile.

	fileReference3 := folderReference / 'aFileReference3.md'.
	fileReference3 ensureCreateFile.
	
	noteTakerContainer importFolder: folderReference.

	self assert: noteTakerContainer notesCount equals: 3.
]

{ #category : 'tests - tags' }
NTContainerTest >> testImportFolderIgnoresTrash [

	| folderReference |
	folderReference := memoryFS / 'folder' / 'note'.
	(folderReference / 'aFileReference1.md') ensureCreateFile.
	(folderReference / '.trash' / 'aTrashedNote.md') ensureCreateFile.

	noteTakerContainer importFolder: folderReference.

	self assert: noteTakerContainer notesCount equals: 1
]

{ #category : 'tests - note' }
NTContainerTest >> testImportFolderSkipsUnreadableFolder [
	| folder locked |
	folder := FileLocator temp asFileReference / ('NTContainerTest-' , UUID new asString).
	locked := folder / 'locked'.
	[
	locked ensureCreateDirectory.
	(folder / '2026-11-12_note.md') writeStreamDo: [ :stream | stream nextPutAll: 'A note' ].
	locked permissions: (FileSystemPermission posixPermissions: 0).
	noteTakerContainer importFolder: folder.
	self assert: noteTakerContainer notesCount equals: 1 ] ensure: [
		locked permissions: (FileSystemPermission posixPermissions: 8r755).
		folder deleteAll ]
]

{ #category : 'tests - tags' }
NTContainerTest >> testImportFolderTwice [

	| folderReference fileReference1 fileReference2 fileReference3 |
	self assertEmpty: noteTakerContainer notes.

	folderReference := memoryFS / 'folder' / 'note'.
	folderReference ensureCreateDirectory.

	fileReference1 := folderReference / 'aFileReference1.md'.
	fileReference1 ensureCreateFile.

	fileReference2 := folderReference / 'aFileReference2.md'.
	fileReference2 ensureCreateFile.

	fileReference3 := folderReference / 'aFileReference3.md'.
	fileReference3 ensureCreateFile.
	
	noteTakerContainer importFolder: folderReference.
	self assert: noteTakerContainer notesCount equals: 3.
	
	noteTakerContainer importFolder: folderReference.
	self assert: noteTakerContainer notesCount equals: 3.
]

{ #category : 'tests - tags' }
NTContainerTest >> testImportFolderTwiceWithMoreNoteAddThem [

	| folderReference fileReference1 fileReference2 fileReference3 fileReference4 |
	self assertEmpty: noteTakerContainer notes.

	folderReference := memoryFS / 'folder' / 'note'.
	folderReference ensureCreateDirectory.

	fileReference1 := folderReference / 'aFileReference1.md'.
	fileReference1 ensureCreateFile.

	fileReference2 := folderReference / 'aFileReference2.md'.
	fileReference2 ensureCreateFile.

	fileReference3 := folderReference / 'aFileReference3.md'.
	fileReference3 ensureCreateFile.
	
	noteTakerContainer importFolder: folderReference.
	self assert: noteTakerContainer notesCount equals: 3.
	
	fileReference4 := folderReference / 'aFileReference4.md'.
	fileReference4 ensureCreateFile.
	
	noteTakerContainer importFolder: folderReference.
	self assert: noteTakerContainer notesCount equals: 4.
]

{ #category : 'tests - tags' }
NTContainerTest >> testImportFolderWithFileWithoutAvailableExtensions [

	| folderReference fileReference1 fileReference2 fileReference3 |
	self assertEmpty: noteTakerContainer notes.

	folderReference := memoryFS / 'folder' / 'note'.
	folderReference ensureCreateDirectory.

	fileReference1 := folderReference / 'aFileReference1.png'.
	fileReference1 ensureCreateFile.

	fileReference2 := folderReference / 'aFileReference2.html'.
	fileReference2 ensureCreateFile.

	fileReference3 := folderReference / 'aFileReference3.css'.
	fileReference3 ensureCreateFile.

	noteTakerContainer importFolder: folderReference.

	self assert: noteTakerContainer notesCount equals: 0
]

{ #category : 'tests - safety' }
NTContainerTest >> testImportSkipsTheHistory [

	| note |
	note := self savedNote: 'first' named: 'note.md'.
	note contents: 'second'.
	note save.

	noteTakerContainer importFolder: memoryFS.

	self assert: (noteTakerContainer notes collect: [ :each | each contents ]) asArray equals: #( 'second' )
]

{ #category : 'tests - safety' }
NTContainerTest >> testLoadAcceptsAFileWithoutFingerprint [

	| loaded |
	memoryFS / 'note.md' writeStreamDo: [ :stream | stream nextPutAll: 'no metadata' ].

	loaded := noteTakerContainer addNoteFromFileReference: memoryFS / 'note.md'.

	self assert: loaded storedContentsHash isNil.
	self deny: loaded hasChangedOutside
]

{ #category : 'tests - safety' }
NTContainerTest >> testLoadDetectsAFileChangedOutside [

	| loaded |
	self savedNote: 'Ceci est un test' named: 'note.md'.
	memoryFS / 'note.md' writeStreamDo: [ :stream |
			stream
				setToEnd;
				nextPutAll: ' changed by another editor' ].

	loaded := noteTakerContainer addNoteFromFileReference: memoryFS / 'note.md'.

	self assert: loaded hasChangedOutside
]

{ #category : 'tests - note' }
NTContainerTest >> testLoadNoteWithAllMetadata [

	| noteFile metadata tags note |
	ressources addingNotesAndTagsTo: noteTakerContainer.
	noteFile := memoryFS / '2024-06-12_newNote.md'.
	tags := OrderedCollection new
		        add: ressources tag1;
		        add: ressources tag2;
		        yourself.
	metadata := NTNoteTest new
		            generateMetaDataWithCreationDate:
		            (DateAndTime fromString: '2025-01-01')
		            modificationDate: (DateAndTime fromString: '2024-01-01')
		            tags: tags.
	noteFile writeStreamDo: [ :stream |
			stream
				nextPutAll: metadata;
				nextPutAll: String crlf;
				nextPutAll: String crlf;
				nextPutAll: 'This is just a new note' ].

	note := noteTakerContainer addNoteFromFileReference: noteFile.

	self assert: note exists.
	self assert: note contents equals: 'This is just a new note'.
	self assert: note fileName equals: '2024-06-12_newNote.md'.
	self assert: note title equals: 'This is just a new note'.
	self assert: note creationDate equals: (DateAndTime fromString: '2025-01-01').
	self assert: note modificationDate equals: (DateAndTime fromString: '2024-01-01').
	self assert: (note tags includesAll: tags)
]

{ #category : 'tests - note' }
NTContainerTest >> testLoadNoteWithClosingBraceInContentsIsNotDirty [
	| note loadedNote |
	note := NTNote new
		folderReference: memoryFS;
		contents: (String streamContents: [ :stream |
			stream
				nextPutAll: 'A note with code'; cr;
				nextPutAll: '[ :x | x } value: 3' ]);
		yourself.
	note save.
	loadedNote := NTContainer new addNoteFromFileReference: note fileReference.
	self deny: loadedNote isDirty
]

{ #category : 'tests - note' }
NTContainerTest >> testLoadNoteWithClosingBraceInContentsKeepsAllContents [
	| contents note loadedNote |
	contents := String streamContents: [ :stream |
		stream
			nextPutAll: 'A note with code'; cr;
			nextPutAll: '[ :x | x } value: 3'; cr;
			nextPutAll: 'The last line' ].
	note := NTNote new
		folderReference: memoryFS;
		contents: contents;
		yourself.
	note save.
	loadedNote := NTContainer new addNoteFromFileReference: note fileReference.
	self assert: loadedNote contents equals: contents
]

{ #category : 'tests - note' }
NTContainerTest >> testLoadNoteWithExistingTagDontDuplicateIt [

	| note tag nbTags |
	tag := (noteTakerContainer ensureTagNamed: 'A').
	nbTags := noteTakerContainer tags size.
	note := NTNote new.
	note addTag: tag.
	note folderReference: memoryFS.
	note save.
	
noteTakerContainer importFolder: memoryFS.

self assert: nbTags equals: noteTakerContainer tags size
]

{ #category : 'tests - note' }
NTContainerTest >> testLoadNoteWithMetadataWithMissingTags [

	| noteFile metadata note |
	noteFile := memoryFS / '2024-06-12_newNote.md'.
	metadata := NTNoteTest new
		            generateMetaDataWithCreationDate:
		            (DateAndTime fromString: '2025-01-01')
		            modificationDate: (DateAndTime fromString: '2024-01-01').
	noteFile writeStreamDo: [ :stream |
			stream
				nextPutAll: metadata;
				nextPutAll: String crlf;
				nextPutAll: String crlf;
				nextPutAll: 'This is just a new note' ].

	note := noteTakerContainer addNoteFromFileReference: noteFile.

	self assert: note exists.
	self assert: note contents equals: 'This is just a new note'.
	self assert: note fileName equals: '2024-06-12_newNote.md'.
	self assert: note title equals: 'This is just a new note'.
	self assert: note creationDate equals: (DateAndTime fromString: '2025-01-01').
	self assert: note modificationDate equals: (DateAndTime fromString: '2024-01-01')
]

{ #category : 'tests - note' }
NTContainerTest >> testLoadNoteWithoutMetadata [

	| noteFile note |
	noteFile := memoryFS / '2024-06-12_newNote.md'.
	noteFile writeStreamDo: [ :stream |
		stream nextPutAll: 'This is just a new note' ].

	note := noteTakerContainer addNoteFromFileReference: noteFile.

	self assert: note exists.
	self assert: note contents equals: 'This is just a new note'.
	self assert: note fileName equals: '2024-06-12_newNote.md'.
	self assert: note title equals: 'This is just a new note'.
	self assert: note creationDate equals: noteFile creationTime asDateAndTime.
	self assert: note modificationDate equals: noteFile modificationTime asDateAndTime
]

{ #category : 'tests - safety' }
NTContainerTest >> testLoadReadsTheIdAndFingerprint [

	| saved loaded |
	saved := self savedNote: 'Ceci est un test' named: 'note.md'.

	loaded := noteTakerContainer addNoteFromFileReference: memoryFS / 'note.md'.

	self assert: loaded id equals: saved id.
	self assert: loaded storedContentsHash equals: saved contentsHash.
	self deny: loaded hasChangedOutside
]

{ #category : 'tests - tag persistence' }
NTContainerTest >> testLoadingIgnoresEmptyTagNames [

	self noteFileWithTagsLine: 'spec,, ,pharo,'.
	noteTakerContainer importFolder: memoryFS.
	self assert: (noteTakerContainer notes first tags collect: [ :each | each tagName ] as: Set) equals: #( 'pharo' 'spec' ) asSet
]

{ #category : 'tests - tag persistence' }
NTContainerTest >> testLoadingTrimsTagNames [

	self noteFileWithTagsLine: 'spec, pharo ,  books'.
	noteTakerContainer importFolder: memoryFS.
	self
		assert: (noteTakerContainer notes first tags collect: [ :each | each tagName ] as: Set)
		equals: #( 'books' 'pharo' 'spec' ) asSet
]

{ #category : 'tests - tag persistence' }
NTContainerTest >> testNoteWithoutTagsHasNoTagsInItsFile [

	| note |
	note := self savedNoteTagged: #( 'home' ).
	note removeTag: note tags anyOne.
	note save.
	self deny: (note fileReference contents includesSubstring: '"tags"').
	self assertEmpty: (self reloadedTagNamesOf: note)
]

{ #category : 'tests - scenarios' }
NTContainerTest >> testNotesContentMatching [

	| note |
	ressources addingNotesAndTagsTo: noteTakerContainer.
	note := NTNote content: 'TITLE', String crlf, 'note content'.
	noteTakerContainer addNote: note.

	self
		assert: (noteTakerContainer notesContentsMatching: '') size
		equals: 4.

	self
		assert: (noteTakerContainer notesContentsMatching: 'note') size
		equals: 4.

	self
		assert: (noteTakerContainer notesContentsMatching: 'TITLE') size
		equals: 1.
		
	self
		assert: (noteTakerContainer notesContentsMatching: 'content') size
		equals: 1
]

{ #category : 'tests - safety' }
NTContainerTest >> testNotesWithSameContents [

	| groups |
	self savedNote: 'same' named: 'a.md'.
	self savedNote: 'same' named: 'b.md'.
	self savedNote: 'other' named: 'c.md'.
	noteTakerContainer importFolder: memoryFS.

	groups := noteTakerContainer notesWithSameContents.

	self assert: groups size equals: 1.
	self assert: (groups first collect: [ :each | each fileName ]) asSet equals: #( 'a.md' 'b.md' ) asSet
]

{ #category : 'tests - safety' }
NTContainerTest >> testRecoverAnInterruptedSaveAfterTheArchive [

	| note recovered |
	note := self savedNote: 'first' named: 'note.md'.
	note fileReference copyTo: note temporaryFileReference.
	note fileReference moveTo: note historyFolder ensureCreateDirectory / 'version.1.md'.

	recovered := noteTakerContainer recoverInterruptedSavesIn: memoryFS.

	self assert: recovered asArray equals: { note fileReference }.
	self assert: note fileReference exists.
	self deny: note temporaryFileReference exists
]

{ #category : 'tests - safety' }
NTContainerTest >> testRecoverDeletesAnIncompleteTemporaryFile [

	| note |
	note := self savedNote: 'first' named: 'note.md'.
	note temporaryFileReference writeStreamDo: [ :stream | stream nextPutAll: 'half writ' ].

	self assertEmpty: (noteTakerContainer recoverInterruptedSavesIn: memoryFS).
	self deny: note temporaryFileReference exists.
	self assert: note fileReferenceContents equals: 'first'
]

{ #category : 'tests - note' }
NTContainerTest >> testRemoveNotes [

	ressources addingNotesAndTagsTo: noteTakerContainer.
	
	self assert: noteTakerContainer notesCount equals: 3.
	noteTakerContainer removeNotes: (OrderedCollection new
			 add: ressources note1;
			 add: ressources note2;
			 yourself).
	self assert: noteTakerContainer notesCount equals: 1
]

{ #category : 'tests - tags' }
NTContainerTest >> testRemoveTagFromNoteRemovesUnusedTag [

	| note other shared single |
	shared := noteTakerContainer ensureTagNamed: 'shared'.
	single := noteTakerContainer ensureTagNamed: 'single'.
	note := NTNote content: 'note'.
	other := NTNote content: 'other'.
	shared
		addNote: note;
		addNote: other.
	single addNote: note.
	noteTakerContainer
		addNote: note;
		addNote: other.

	noteTakerContainer removeTag: single fromNote: note.
	noteTakerContainer removeTag: shared fromNote: note.

	self assert: (noteTakerContainer tags collect: [ :t | t tagName ]) asArray equals: #( 'shared' ).
	self assertEmpty: note tags
]

{ #category : 'tests - tag persistence' }
NTContainerTest >> testRemovedTagsAreNotLoadedBack [

	| note |
	note := self savedNoteTagged: #( 'home' 'shopping' ).
	note removeTag: (note tags detect: [ :each | each tagName = 'home' ]).
	note save.
	self assert: (self reloadedTagNamesOf: note) equals: #( 'shopping' ) asSet
]

{ #category : 'tests - note' }
NTContainerTest >> testSaveNoteLoadedWithoutMetadata [

	| noteFile note |
	noteFile := memoryFS / '2024-06-12_newNote.md'.
	noteFile writeStreamDo: [ :stream | stream nextPutAll: 'This is just a new note' ].

	note := noteTakerContainer addNoteFromFileReference: noteFile.
	note folderReference: memoryFS.
	note save.

	NTNoteTest new assertFileOf: note hasContents: 'This is just a new note'
]

{ #category : 'tests - tag persistence' }
NTContainerTest >> testSavedTagsAreLoadedBack [

	| note |
	note := self savedNoteTagged: #( 'home' 'Shopping list' 'café' ).
	self assert: (self reloadedTagNamesOf: note) equals: #( 'home' 'Shopping list' 'café' ) asSet
]

{ #category : 'tests - scenarios' }
NTContainerTest >> testSelectNotesWithTags [

	| result |
	ressources addingNotesAndTagsTo: noteTakerContainer.

	result := noteTakerContainer
		          notes: noteTakerContainer notes
		          withTags: (OrderedCollection new
				           add: (noteTakerContainer ensureTagNamed: 'test');
				           yourself).
	self assert: result size equals: 0.

	result := noteTakerContainer
		          notes: noteTakerContainer notes
		          withTags: (OrderedCollection new
				           add: ressources tag1;
				           yourself).
	self assert: result size equals: 1.
	
	result := noteTakerContainer
		          notes: noteTakerContainer notes
		          withTags: (OrderedCollection new
				           add: ressources tag1;
							  add: ressources tag2;
				           yourself).
	self assert: result size equals: 0.
	
	result := noteTakerContainer
		          notes: noteTakerContainer notes
		          withTags: (OrderedCollection new
				           add: ressources tag1;
							  add: ressources tag3;
				           yourself).
	self assert: result size equals: 1
]

{ #category : 'tests - tags' }
NTContainerTest >> testTagNamed [

	ressources addingNotesAndTagsTo: noteTakerContainer.

	self
		assert: (noteTakerContainer ensureTagNamed: 'tag1')
		equals: ressources tag1.

	self
		assert: (noteTakerContainer ensureTagNamed: 'tag3')
		equals: ressources tag3
]

{ #category : 'tests - tags' }
NTContainerTest >> testTagNamedCreateTagWhenDoesntExist [

	noteTakerContainer ensureTagNamed: 'Tag'.

	self assert: noteTakerContainer tags size equals: 1.

	noteTakerContainer ensureTagNamed: 'Tag3'.

	self assert: noteTakerContainer tags size equals: 2
]

{ #category : 'tests - tag persistence' }
NTContainerTest >> testTagWithQuotesAndBackslashIsLoadedBackWithoutThem [
	"Quotes and backslashes would break the metadata of the file and lose all the tags of the note"

	| note |
	note := self savedNoteTagged: #( 'say "hi"' 'back\slash' 'home' ).
	self assert: (self reloadedTagNamesOf: note) equals: #( 'say hi' 'backslash' 'home' ) asSet
]

{ #category : 'tests - tag persistence' }
NTContainerTest >> testTagsAreWrittenInAStableOrder [
	"The same tags give the same file, whatever the order they were added in, so that versions of the file differ only by real changes"

	| first second |
	first := (self savedNoteTagged: #( 'spec' 'books' 'pharo' )) fileReference contents.
	second := (NTNote content: 'Groceries')
		          creationDate: (DateAndTime fromString: '2026-01-01T00:00:00');
		          modificationDate: (DateAndTime fromString: '2026-01-01T00:00:00');
		          yourself.
	#( 'pharo' 'spec' 'books' ) do: [ :each | second addTag: (NTTag newNamed: each) ].
	self assert: (first includesSubstring: '"tags" : "books,pharo,spec"').
	self assert: (second generateMetaDataElements includesSubstring: '"tags" : "books,pharo,spec"')
]

{ #category : 'tests - tags' }
NTContainerTest >> testTagsNameMatching [

	ressources addingNotesAndTagsTo: noteTakerContainer.

	self
		assert: (noteTakerContainer tagsNameMatching: 'tag') size
		equals: 3.

	self
		assert: (noteTakerContainer tagsNameMatching: '3') size
		equals: 1
]

{ #category : 'tests' }
NTContainerTest >> testTaskListsAreNotNotes [

	| files folder |
	folder := FileSystem memory root / 'notes'.
	folder ensureCreateDirectory.
	folder / '2026-12-06_week.tasks.md' writeStreamDo: [ :s | s nextPutAll: '{ "title" : "Week" }' ].
	folder / 'views.tasks.md' writeStreamDo: [ :s | s nextPutAll: '' ].
	folder / 'a.md' writeStreamDo: [ :s | s nextPutAll: '# A' ].
	files := OrderedCollection new.
	NTContainer new noteFilesIn: folder do: [ :each | files add: each basename ].
	self assert: files asArray equals: #( 'a.md' )
]

{ #category : 'tests - note' }
NTContainerTest >> testTrashNoteMovesFileToTrashFolder [

	| note trashedFile |
	note := NTNote content: 'Trash me'.
	note folderReference: memoryFS.
	note save.
	noteTakerContainer addNote: note.

	noteTakerContainer trashNote: note.

	trashedFile := memoryFS / '.trash' / note fileName.
	self assert: noteTakerContainer notesCount equals: 0.
	self deny: (memoryFS / note fileName) exists.
	self assert: trashedFile exists.
	self assert: (trashedFile contents endsWith: 'Trash me')
]

{ #category : 'tests - tags' }
NTContainerTest >> testTrashNoteRemovesUnusedTags [

	| note other shared single |
	shared := noteTakerContainer ensureTagNamed: 'shared'.
	single := noteTakerContainer ensureTagNamed: 'single'.
	note := NTNote content: 'note'.
	other := NTNote content: 'other'.
	note folderReference: memoryFS.
	other folderReference: memoryFS.
	shared
		addNote: note;
		addNote: other.
	single addNote: note.
	note save.
	noteTakerContainer
		addNote: note;
		addNote: other.

	noteTakerContainer trashNote: note.

	self assert: (noteTakerContainer tags collect: [ :t | t tagName ]) asArray equals: #( 'shared' ).
	self deny: (shared hasNote: note)
]

{ #category : 'tests - note' }
NTContainerTest >> testTrashNoteWithTakenNameInTrashAddsSuffix [

	| note1 note2 |
	note1 := NTNote content: 'Same'.
	note1 folderReference: memoryFS.
	note1 save.
	noteTakerContainer addNote: note1.
	noteTakerContainer trashNote: note1.

	note2 := NTNote content: 'Same'.
	note2 folderReference: memoryFS.
	note2 save.
	noteTakerContainer addNote: note2.
	noteTakerContainer trashNote: note2.

	self assert: (memoryFS / '.trash') children size equals: 2
]
