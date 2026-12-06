Class {
	#name : 'NTNoteTest',
	#superclass : 'TestCase',
	#instVars : [
		'memoryFS',
		'note',
		'tag1',
		'tag2'
	],
	#category : 'TheNoteTaker-Tests-Core',
	#package : 'TheNoteTaker-Tests',
	#tag : 'Core'
}

{ #category : 'asserting' }
NTNoteTest >> assertFileOf: aNote hasContents: aString [
	"Assert that the file of aNote holds the metadata of aNote, an empty line and aString"

	NTNote splitFileContents: aNote fileReference contents into: [ :metaData :contents |
			self assertMetadata: metaData of: aNote.
			self assert: contents equals: aString ]
]

{ #category : 'asserting' }
NTNoteTest >> assertMetadata: aString of: aNote [
	"Assert that aString, the metadata block of a note file, holds the identifier, fingerprint, dates and tags of aNote"

	| metaData |
	metaData := (MicrodownParser parse: aString) metaDataElement.
	self assert: (metaData at: 'id') equals: aNote id.
	self assert: (metaData at: 'contentsHash') equals: aNote contentsHash.
	self assert: (metaData at: 'creationDate') equals: aNote creationDate asString.
	self assert: (metaData at: 'lastModificationDate') equals: aNote modificationDate asString.
	aNote tags
		ifEmpty: [ self deny: (metaData includesKey: 'tags') ]
		ifNotEmpty: [ self assert: (metaData at: 'tags') equals: aNote tagsNameString ]
]

{ #category : 'accessing' }
NTNoteTest >> generateMetaDataCreationDateLine: creationDate [
	
	^ '"creationDate" : "',creationDate asString,'"'
]

{ #category : 'accessing' }
NTNoteTest >> generateMetaDataModificationDateLine: modificationDate [
	
	^ '"lastModificationDate" : "',modificationDate asString,'"'
]

{ #category : 'accessing' }
NTNoteTest >> generateMetaDataTagsCollectionLine: aTagCollection [

	| stream |
	stream := WriteStream with: '"tags" : "'.
	stream nextPutAll: (((aTagCollection collect: [ :each | each tagName ]) asArray sorted: [ :a :b | a < b ]) joinUsing:','). 
	stream nextPutAll: '"'.
	^ stream contents
]

{ #category : 'accessing' }
NTNoteTest >> generateMetaDataWithCreationDate: creationDate modificationDate: modificationDate [

	^ '{' , String cr
	  , (self generateMetaDataModificationDateLine: modificationDate)
	  , ',' , String cr
	  , (self generateMetaDataCreationDateLine: creationDate) , String cr
	  , '}'
]

{ #category : 'accessing' }
NTNoteTest >> generateMetaDataWithCreationDate: creationDate modificationDate: modificationDate tags: aTagCollection [

	^ '{' , String cr
	  , (self generateMetaDataModificationDateLine: modificationDate)
	  , ',' , String cr
	  , (self generateMetaDataCreationDateLine: creationDate) , ','
	  , String cr
	  , (self generateMetaDataTagsCollectionLine: aTagCollection)
	  , String cr , '}'
]

{ #category : 'running' }
NTNoteTest >> setUp [

	super setUp.
	memoryFS := FileSystem memory workingDirectory.
	note := NTNote new folderReference: memoryFS.
	tag1 := NTTag newNamed: 'tag1'.
	tag2 := NTTag newNamed: 'tag2'
]

{ #category : 'tests - saving' }
NTNoteTest >> testAddSameTagTwice [

	note
		addTag: tag1;
		addTag: tag1.

	self assert: note tags size equals: 1
]

{ #category : 'tests - saving' }
NTNoteTest >> testAddTwoTagsWithSameName [

	note
		addTag: tag1;
		addTag: (NTTag newNamed: tag1 tagName).

	self assert: note tags size equals: 1
]

{ #category : 'tests - title' }
NTNoteTest >> testDisplayTitleOfEmptyTitleIsUnnamed [

	note contents: (String cr join: #( '#   ' 'body' )).
	self assert: note displayTitle equals: 'unnamed'
]

{ #category : 'tests - title' }
NTNoteTest >> testDisplayTitleRemovesHeadingMarks [

	note contents: (String cr join: #( '## My title' 'body' )).
	self assert: note displayTitle equals: 'My title'
]

{ #category : 'tests - history' }
NTNoteTest >> testFingerprintDependsOnTheContentsOnly [

	self assert: (NTNote fingerprintOf: 'abc') equals: (NTNote fingerprintOf: 'abc').
	self deny: (NTNote fingerprintOf: 'abc') equals: (NTNote fingerprintOf: 'abd').
	self assert: (NTNote fingerprintOf: 'abc') size equals: 16
]

{ #category : 'tests - history' }
NTNoteTest >> testFirstSaveKeepsNoHistory [

	note contents: 'Ceci est un test'.

	self assert: note save isNil.
	self assertEmpty: note historyVersions
]

{ #category : 'tests -generate' }
NTNoteTest >> testGenerateMetaDataElementsWithTags [

	note := NTNote content: 'Ceci est un test'.
	note creationDate: (DateAndTime fromString: '2025-01-01').
	note modificationDate: (DateAndTime fromString: '2025-01-02').

	tag1 := NTTag newNamed: 'tag1'.
	tag2 := NTTag newNamed: 'tag2'.
	tag1 addNote: note.
	tag2 addNote: note.

	self assertMetadata: note generateMetaDataElements of: note.
	self assert: note tagsNameString equals: 'tag1,tag2'
]

{ #category : 'tests -generate' }
NTNoteTest >> testGenerateMetaDataElementsWithoutTags [

	note contents: 'Ceci est un test'.
	note creationDate: (DateAndTime fromString: '2025-01-01').
	note modificationDate: (DateAndTime fromString: '2025-01-02').

	self assertMetadata: note generateMetaDataElements of: note
]

{ #category : 'tests' }
NTNoteTest >> testGenerateNewFileName [

	note creationDate: (DateAndTime fromString: '2024-01-01').

	note contents: 'Test'.
	self assert: note fileName equals: '2024-01-01_Test.md'.

	note fileName: nil.
	note contents: '[!Te@st}='.
	self assert: note fileName equals: '2024-01-01_Test.md'.

	note fileName: nil.
	note contents: 'Test With Space'.
	self assert: note fileName equals: '2024-01-01_TestWithSpace.md'
]

{ #category : 'tests -generate' }
NTNoteTest >> testGenerateTitle [

	| note1 note2 note3 |
	note1 := NTNote content: 'test with only one line'.
	note2 := NTNote content:
		         'test with two line' , String crlf , 'Second Line'.
	note3 := NTNote content: ''.

	self
		assert: note1 title equals: 'test with only one line';
		assert: note2 title equals: 'test with two line';
		assert: note3 title equals: 'unnamed'
]

{ #category : 'tests - history' }
NTNoteTest >> testIdIsKept [

	| id |
	id := note id.

	self assert: note id equals: id.
	self deny: NTNote new id equals: id
]

{ #category : 'tests' }
NTNoteTest >> testImportExistingNoteSetFileName [

	| noteFile |
	noteFile := memoryFS / 'note.md'.
	noteFile  ensureCreateFile.
	note := NTNote newFromFileReference: noteFile.
	self assert: note fileName equals: 'note.md'
]

{ #category : 'tests' }
NTNoteTest >> testIsDirty [

	note contents: 'This is just a new note'.
	note save.

	self deny: note isDirty.

	note contents: 'Change the contents'.
	self assert: note isDirty.

	note save.
	self deny: note isDirty
]

{ #category : 'tests' }
NTNoteTest >> testNoteCreationAndModificationDates [
	"Test that creation and modification dates are correctly set for notes"

	| creationDate modificationDate |
	
	creationDate := note creationDate.
	modificationDate := note modificationDate.

	self assert: creationDate notNil.
	self assert: modificationDate notNil.
	self assert: creationDate equals: modificationDate
]

{ #category : 'tests' }
NTNoteTest >> testNoteModificationDoesNotUpdateCreationDate [
	"Test that modifying a note does not update the creation date"

	| creationDate initialModificationDate updatedCreationDate |
	creationDate := note creationDate.
	initialModificationDate := note modificationDate.

	"Simulate some modification after a delay"
	(Delay forSeconds: 0.1) wait.
	note contents: 'testMock Modified content'.

	updatedCreationDate := note creationDate.

	self assert: updatedCreationDate equals: creationDate
]

{ #category : 'tests' }
NTNoteTest >> testNoteModificationUpdatesModificationDate [
	"Test that modifying a note updates the modification date"

	| creationDate initialModificationDate updatedModificationDate |
	
	creationDate := note creationDate.
	initialModificationDate := note modificationDate.

	"Simulate some modification after a delay"
	(Delay forSeconds: 0.1) wait.
	note contents: 'testMock Modified content'.

	updatedModificationDate := note modificationDate.

	self assert: updatedModificationDate > initialModificationDate
]

{ #category : 'tests - saving' }
NTNoteTest >> testSaveExistingFileWithDifferentTitle [

	| fileName |
	note contents: 'Ceci est un test'.
	note save.
	fileName := note fileName.
	note contents: 'I change the title'.
	note save.

	self assertFileOf: note hasContents: 'I change the title'.
	self assert: note fileName equals: fileName
]

{ #category : 'tests - history' }
NTNoteTest >> testSaveKeepsTheLastVersionsOnly [

	NTNote maxHistoryVersions + 3 timesRepeat: [
			note contents: note contents , 'x'.
			note save ].

	self assert: note historyVersions size equals: NTNote maxHistoryVersions.
	self assert: note historyVersions first basename equals: 'version.3.md'
]

{ #category : 'tests - history' }
NTNoteTest >> testSaveKeepsThePreviousVersionInTheHistory [

	| previous |
	note contents: 'first'.
	note save.
	note contents: 'second'.
	previous := note save.

	self assert: previous equals: note historyFolder / 'version.1.md'.
	self assert: (NTNote splitFileContents: previous contents into: [ :metaData :contents | contents ]) equals: 'first'.
	self assertFileOf: note hasContents: 'second'
]

{ #category : 'tests - history' }
NTNoteTest >> testSaveLeavesNoTemporaryFile [

	note contents: 'first'.
	note save.
	note contents: 'second'.
	note save.

	self deny: note temporaryFileReference exists.
	self assert: (memoryFS children collect: [ :each | each basename ]) asSet equals: {
			note fileName.
			NTNote historyFolderName } asSet
]

{ #category : 'tests - saving' }
NTNoteTest >> testSaveNote [

	note contents: 'Ceci est un test'.
	note save.

	self assertFileOf: note hasContents: 'Ceci est un test'
]

{ #category : 'tests - saving' }
NTNoteTest >> testSaveNoteWithLessContents [

	note contents: 'Ceci est un test'.
	note save.

	note contents: 'Ceci'.
	note save.

	self assertFileOf: note hasContents: 'Ceci'
]

{ #category : 'tests - saving' }
NTNoteTest >> testSaveNoteWithTakenFileNameAddsSuffix [

	| other third |
	note creationDate: (DateAndTime fromString: '2024-01-01').
	note contents: 'Test'.
	note save.

	other := NTNote new folderReference: memoryFS.
	other creationDate: (DateAndTime fromString: '2024-01-01').
	other contents: 'Test'.
	other save.

	third := NTNote new folderReference: memoryFS.
	third creationDate: (DateAndTime fromString: '2024-01-01').
	third contents: 'Test'.
	third save.

	self assert: note fileName equals: '2024-01-01_Test.md'.
	self assert: other fileName equals: '2024-01-01_Test_2.md'.
	self assert: third fileName equals: '2024-01-01_Test_3.md'.
	self assert: (note fileReference contents endsWith: 'Test').
	self assert: (memoryFS / '2024-01-01_Test_2.md') exists
]

{ #category : 'tests - history' }
NTNoteTest >> testSaveNumbersTheVersions [

	#( 'first' 'second' 'third' ) do: [ :each |
			note contents: each.
			note save ].

	self assert: (note historyVersions collect: [ :each | each basename ]) asArray equals: #( 'version.1.md' 'version.2.md' )
]

{ #category : 'tests - history' }
NTNoteTest >> testSaveStoresTheFingerprint [

	note contents: 'Ceci est un test'.
	note save.

	self assert: note storedContentsHash equals: (NTNote fingerprintOf: 'Ceci est un test').
	self deny: note hasChangedOutside
]

{ #category : 'tests' }
NTNoteTest >> testSetFileNameDoesntChangeIt [

	note fileName: 'Toto'.
	self assert: note fileName equals: 'Toto'.

	
]

{ #category : 'tests' }
NTNoteTest >> testSettingNewContentsUpdatesModificationDate [
	| date |
	note contents: 'Old text'.
	date := DateAndTime fromString: '2025-01-01T10:00:00'.
	note modificationDate: date.
	note contents: 'New text'.
	self assert: note modificationDate > date
]

{ #category : 'tests' }
NTNoteTest >> testSettingSameContentsKeepsModificationDate [
	| date |
	note contents: 'Same text'.
	date := DateAndTime fromString: '2025-01-01T10:00:00'.
	note modificationDate: date.
	note contents: 'Same text'.
	self assert: note modificationDate equals: date
]

{ #category : 'tests - file format' }
NTNoteTest >> testSplitFileContentsWithMultiLineMetaData [
	| fileContents |
	fileContents := String streamContents: [ :stream |
		stream
			nextPutAll: '{'; cr;
			nextPutAll: '"tags" : "a"'; cr;
			nextPutAll: '}'; crlf; crlf;
			nextPutAll: 'Title'; cr;
			nextPutAll: '} not metadata' ].
	NTNote splitFileContents: fileContents into: [ :metaData :contents |
		self assert: metaData lines equals: #( '{' '"tags" : "a"' '}' ).
		self assert: contents lines equals: #( 'Title' '} not metadata' ) ]
]

{ #category : 'tests - file format' }
NTNoteTest >> testSplitFileContentsWithOneLineMetaData [
	| fileContents |
	fileContents := String streamContents: [ :stream |
		stream
			nextPutAll: '{"tags" : "a"}'; crlf; crlf;
			nextPutAll: 'Title } more' ].
	NTNote splitFileContents: fileContents into: [ :metaData :contents |
		self assert: metaData equals: '{"tags" : "a"}'.
		self assert: contents equals: 'Title } more' ]
]

{ #category : 'tests - file format' }
NTNoteTest >> testSplitFileContentsWithoutMetaData [
	NTNote
		splitFileContents: 'Just a note } with a brace'
		into: [ :metaData :contents |
			self assert: metaData isNil.
			self assert: contents equals: 'Just a note } with a brace' ]
]
