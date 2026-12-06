"
It represents a single note. A note is composed of :

- A contents
- A fileReference
- A creationDate
- A modificationDate
- A tags list
- An id, created once, telling a note apart from a copy of its file

The note has a title representing the first contents line.
When we saved a note, we create metadata by Microdown with the id, the fingerprint of the contents (contentsHash), the modificationDate, creationDate and the tags list, and we put it in the start of the note file. Then we complete with the contents.

## Safe saving

`save` writes the note completely to a hidden temporary file next to it (`.<fileName>.saving`), moves the previous file into the history of the note, then gives the temporary file the name of the note. When a step fails, the previous version is still on disk; `NTContainer>>recoverInterruptedSavesIn:` finishes such a save at the next load.

The history of a note is the folder `.history/<fileName>/` next to it, holding `version.1.md`, `version.2.md`... numbered with `NewFileVersionner`. Only the last `maxHistoryVersions` are kept.

## Fingerprint

`contentsHash` is the first 16 hexadecimal digits of the SHA-256 of the contents. When a note is loaded, a fingerprint not matching the contents means the file was changed by another program or damaged: `hasChangedOutside` answers true.

"
Class {
	#name : 'NTNote',
	#superclass : 'Object',
	#instVars : [
		'title',
		'creationDate',
		'modificationDate',
		'tags',
		'contents',
		'folderReference',
		'fileName',
		'id',
		'storedContentsHash',
		'changedOutside'
	],
	#category : 'TheNoteTaker-Core',
	#package : 'TheNoteTaker',
	#tag : 'Core'
}

{ #category : 'instance creation' }
NTNote class >> content: aString [
	"Answer a new instance of the receiver with title aString"

	| note |
	note := self new.

	^ note
		  contents: aString;
		  modificationDate: note creationDate;
		  yourself
]

{ #category : 'fingerprint' }
NTNote class >> fingerprintOf: aString [
	"Answer a short fingerprint of aString: the first 16 hexadecimal digits of its SHA-256"

	^ (SHA256 hashMessage: aString utf8Encoded) hex first: 16
]

{ #category : 'history' }
NTNote class >> historyFolderName [
	"Answer the name of the folder, next to the notes, keeping their previous versions"

	^ '.history'
]

{ #category : 'history' }
NTNote class >> maxHistoryVersions [
	"Answer how many previous versions of a note are kept"

	^ 10
]

{ #category : 'instance creation' }
NTNote class >> newFromFileReference: aFileReference [

	^ self new
		  folderReference: aFileReference parent;
		  fileName: aFileReference basename;
		contents: aFileReference contents;
		  creationDate: aFileReference creationTime;
		  modificationDate: aFileReference modificationTime;
		  yourself
]

{ #category : 'file format' }
NTNote class >> splitFileContents: aString into: aBlock [
	"Separate the metadata block that starts a note file from the note contents.
	Evaluate aBlock with the metadata string (nil when there is none) and the contents.
	The metadata block ends at the first line ending with a closing brace, so braces in the contents are kept."

	(aString beginsWith: '{') ifFalse: [ ^ aBlock value: nil value: aString ].
	aString lineIndicesDo: [ :start :endWithoutDelimiters :end |
		((aString copyFrom: start to: endWithoutDelimiters) trimRight endsWith: '}') ifTrue: [
			^ aBlock
				  value: (aString copyFrom: 1 to: endWithoutDelimiters)
				  value: (self withoutLeadingLineBreak: (aString allButFirst: end)) ] ].
	^ aBlock value: nil value: aString
]

{ #category : 'saving' }
NTNote class >> temporaryExtension [
	"Answer the extension of the file a note is written to before it replaces the note file"

	^ 'saving'
]

{ #category : 'private - file format' }
NTNote class >> withoutLeadingLineBreak: aString [
	"Remove the empty line written between the metadata block and the contents"

	(aString beginsWith: String crlf) ifTrue: [ ^ aString allButFirst: 2 ].
	((aString beginsWith: String cr) or: [ aString beginsWith: String lf ]) ifTrue: [ ^ aString allButFirst ].
	^ aString
]

{ #category : 'accessing - tags' }
NTNote >> addTag: aNTTag [

	self tags detect: [ :tag | tag tagName = aNTTag tagName ] ifNone: [
			self tags add: aNTTag.
			aNTTag addNote: self ]
]

{ #category : 'private - history' }
NTNote >> archive [
	"Move the file of the note into its history as the next version, keep the last versions only, and answer the version file"

	| version |
	version := self nextHistoryFile.
	self fileReference moveTo: version.
	self pruneHistory.
	^ version
]

{ #category : 'accessing' }
NTNote >> changedOutside: aBoolean [

	changedOutside := aBoolean
]

{ #category : 'accessing' }
NTNote >> contents [

	^ contents
]

{ #category : 'accessing' }
NTNote >> contents: aString [
	"Set the text of the note. The modification date only changes when the text really changes"

	aString = contents ifTrue: [ ^ self ].
	contents := aString.
	self modificationDate: DateAndTime now.
	self generateTitle
]

{ #category : 'fingerprint' }
NTNote >> contentsHash [
	"Answer the fingerprint of the contents, as written in the metadata"

	^ self class fingerprintOf: contents
]

{ #category : 'accessing' }
NTNote >> creationDate [

	^ creationDate
]

{ #category : 'accessing' }
NTNote >> creationDate: aDateAndTime [

	creationDate := aDateAndTime
]

{ #category : 'accessing' }
NTNote >> displayTitle [
	"Answer the title to show in lists: the first line without its leading Markdown heading marks, or 'unnamed' when nothing is left"

	| line |
	line := self title trimBoth.
	[ line beginsWith: '#' ] whileTrue: [ line := line allButFirst ].
	line := line trimBoth.
	^ line ifEmpty: [ 'unnamed' ]
]

{ #category : 'testing' }
NTNote >> exists [

	^ self fileReference exists
]

{ #category : 'accessing' }
NTNote >> fileName [

	fileName ifNil: [
			| namer |
			namer := NTISOFileNamer new date: creationDate asDate.
			self fileName: (namer uniqueName: (namer newNameBasedOn: self title) in: self folderReference) ].
	^ fileName
]

{ #category : 'accessing' }
NTNote >> fileName: aString [

	fileName := aString
]

{ #category : 'accessing' }
NTNote >> fileReference [

	^ self folderReference / self fileName
]

{ #category : 'accessing' }
NTNote >> fileReferenceContents [
	"Answer the contents of the note as saved in its file, without the metadata"

	^ self class
		  splitFileContents: self fileReference contents
		  into: [ :metaData :fileContents | fileContents ]
]

{ #category : 'accessing' }
NTNote >> folderReference [

	^ folderReference ifNil: [
		folderReference := FileSystem workingDirectory ].
]

{ #category : 'accessing' }
NTNote >> folderReference: aFileReference [

	folderReference := aFileReference.
]

{ #category : 'generate' }
NTNote >> generateMetaDataElements [

	| meta |
	meta := MicMetaDataBlock new.
	meta body: Dictionary new.
	meta
		atKey: 'id' put: self id;
		atKey: 'contentsHash' put: self contentsHash;
		atKey: 'creationDate' put: self creationDate asString;
		atKey: 'lastModificationDate' put: self modificationDate asString.
	self tags ifNotEmpty: [ meta atKey: 'tags' put: self tagsNameString ].

	^ (MicTextualMicrodownExporter new visit: meta) contents
]

{ #category : 'generate' }
NTNote >> generateTitle [
	"create a new title which corresponds to the first line of the contents"

	| collection |
	collection := (contents substrings: String crlf).
	collection isNotEmpty
		ifTrue: [ self title: collection first ]
		ifFalse: [ self title: 'unnamed' ]
]

{ #category : 'testing' }
NTNote >> hasChangedOutside [
	"Answer whether the contents read from the file did not match the fingerprint written with them: the file was changed by another program or damaged"

	^ changedOutside == true
]

{ #category : 'history' }
NTNote >> historyFolder [
	"Answer the folder keeping the previous versions of the note, named after its file"

	^ self folderReference / self class historyFolderName / self fileName
]

{ #category : 'history' }
NTNote >> historyVersions [
	"Answer the files of the previous versions of the note, oldest first"

	| folder |
	folder := self historyFolder.
	folder exists ifFalse: [ ^ #(  ) ].
	^ (folder childrenMatching: 'version.*.md') sorted: [ :a :b | (self versionNumberOf: a) < (self versionNumberOf: b) ]
]

{ #category : 'accessing' }
NTNote >> id [
	"Answer the identifier of the note, created once and kept in its metadata. A copy of the note file is told apart by its identifier"

	^ id ifNil: [ id := UUID new asString ]
]

{ #category : 'accessing' }
NTNote >> id: aString [

	id := aString
]

{ #category : 'initialization' }
NTNote >> initialize [

	super initialize.
	contents := String empty.
	creationDate := DateAndTime now.
	modificationDate := creationDate.
	tags := Set new
]

{ #category : 'testing' }
NTNote >> isDirty [

	self exists ifFalse: [ ^ true ].
	^ contents ~= self fileReferenceContents
]

{ #category : 'testing' }
NTNote >> isNote [

	^ true
]

{ #category : 'accessing' }
NTNote >> modificationDate [

	^ modificationDate
]

{ #category : 'accessing' }
NTNote >> modificationDate: aDateAndTime [

	modificationDate := aDateAndTime
]

{ #category : 'private - history' }
NTNote >> nextHistoryFile [
	"Answer the file of the next version in the history of the note: version.1.md, version.2.md..."

	| folder versionner |
	folder := self historyFolder ensureCreateDirectory.
	folder hasChildren ifFalse: [ ^ folder / 'version.1.md' ].
	versionner := NewFileVersionner from: folder.
	versionner useBasenameNumberExtension.
	versionner fileReference: (versionner lastFileFor: 'version' extension: 'md').
	^ versionner nextVersionFileReference
]

{ #category : 'printing' }
NTNote >> printOn: aStream [

	super printOn: aStream.
	aStream
		<< '[';
		<<  self title asString;
		<< ']'
]

{ #category : 'private - history' }
NTNote >> pruneHistory [
	"Delete the oldest versions of the note beyond the number kept"

	| versions |
	versions := self historyVersions.
	versions size > self class maxHistoryVersions ifTrue: [
		(versions first: versions size - self class maxHistoryVersions) do: [ :each | each delete ] ]
]

{ #category : 'accessing - tags' }
NTNote >> removeTag: aNTTag [

	self tags remove: aNTTag ifAbsent: [ ^ self ].
	aNTTag removeNote: self
]

{ #category : 'saving' }
NTNote >> save [
	"Write the note to its file and answer the file now holding the previous version, or nil when there was none.
	The note is first written completely to a temporary file next to it, the previous file is then moved into the history of the note and the temporary file takes its place: when a step fails, the previous version is still on disk"

	| file temporary previous |
	file := self fileReference.
	temporary := self temporaryFileReference.
	temporary ensureDelete.
	temporary writeStreamDo: [ :str |
			str << self generateMetaDataElements.
			str << String crlf.
			str << String crlf.
			str << contents ].
	previous := file exists ifTrue: [ self archive ].
	temporary moveTo: file.
	storedContentsHash := self contentsHash.
	changedOutside := false.
	^ previous
]

{ #category : 'fingerprint' }
NTNote >> storedContentsHash [
	"Answer the fingerprint written in the note file when it was read or saved last, or nil when the file has none"

	^ storedContentsHash
]

{ #category : 'fingerprint' }
NTNote >> storedContentsHash: aString [

	storedContentsHash := aString
]

{ #category : 'accessing - tags' }
NTNote >> tags [

	^ tags
]

{ #category : 'accessing - tags' }
NTNote >> tags: anObject [

	tags := anObject
]

{ #category : 'accessing - tags' }
NTNote >> tagsNameString [
	"Answer a <String> to be displayed"

	| tagsNameList |
	tagsNameList := self tags collect: [ :each | each tagName ].
	^ (tagsNameList asOrderedCollection sorted: [ :a :b | a < b ])
		  joinUsing: ','
]

{ #category : 'saving' }
NTNote >> temporaryFileReference [
	"Answer the hidden file the note is written to before it replaces the note file"

	^ self folderReference / ('.' , self fileName , '.' , self class temporaryExtension)
]

{ #category : 'accessing' }
NTNote >> title [

	title ifNil: [ self generateTitle].
	^ title
]

{ #category : 'accessing' }
NTNote >> title: aString [

	title := aString
]

{ #category : 'private - history' }
NTNote >> versionNumberOf: aFile [

	^ (NewFileVersionner from: aFile)
		  useBasenameNumberExtension;
		  extractVersionOrZero
]
