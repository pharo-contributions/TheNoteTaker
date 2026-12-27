"
I am the address book of the note taker: the contacts of one folder, one file per contact named after its id and ending with `.contact.md`. I create, save, remove and find contacts, and give each a unique id.

## Examples

```
NTContactRepository instanceInMemory
```

## Design Rationale

- One file per contact: each person has their own history in git, and a broken file only loses that contact. Files that cannot be read are skipped and listed in `unreadableFiles`.
- A new contact gets an id made from its name, made unique with -2, -3… (`uniqueIdFor:`), and a file named after that id. The file never changes afterwards, even when the id or the name does: links refer to the id, not to the file.
- Ids are compared ignoring case (`contactWithId:`, `isId:takenBy:`), as the ids of the task lists.
- Importing contacts (`import:`) compares names, not emails: a couple or a team may share an email. Two people of the same name become one contact.
- The contacts folder is a subfolder of the notes folder; the notes skip the contact files (`NTContainer>>#isNoteFile:`).

## Usage

1. The note taker creates me on its contacts folder (`NTContactRepository class>>#on:`).
2. `newContactNamed:` creates and saves a contact; `save:` writes a changed contact; `remove:` deletes one and its file; `reload` reads the folder again.
3. `contacts` answers the contacts sorted by name, ignoring case; `contactWithId:` finds the contact of a link.

Saving a contact whose file belongs to another folder raises `NTContactFolderError`.
"
Class {
	#name : 'NTContactRepository',
	#superclass : 'Object',
	#instVars : [
		'folder',
		'contacts',
		'unreadableFiles'
	],
	#category : 'TheNoteTaker-Contacts-Model',
	#package : 'TheNoteTaker-Contacts',
	#tag : 'Model'
}

{ #category : 'files' }
NTContactRepository class >> contactFileSuffix [
	"Contact files end with .contact.md: the notes skip them (NTContainer>>#isNoteFile:)"

	^ '.contact.md'
]

{ #category : 'instances' }
NTContactRepository class >> instanceInMemory [
	"A repository of two contacts, in a memory file system"

	<sampleInstance>
	| repository marcus |
	repository := self on: FileSystem memory root / 'contacts'.
	marcus := repository newContactNamed: 'Marcus Denker'.
	marcus organisation: 'Inria'.
	marcus addEmail: 'marcus@inria.fr' label: 'work'.
	repository save: marcus.
	repository newContactNamed: 'Anne Dupont'.
	^ repository
]

{ #category : 'files' }
NTContactRepository class >> isContactFile: aFileReference [

	^ aFileReference basename asLowercase endsWith: self contactFileSuffix
]

{ #category : 'instance creation' }
NTContactRepository class >> on: aFolderReference [

	^ self new
		  folder: aFolderReference;
		  yourself
]

{ #category : 'contacts' }
NTContactRepository >> contactNamedAs: aContact [
	"Answer my contact with the name of aContact, or nil. When several have it, prefer one sharing a phone or an email with aContact"

	| homonyms |
	homonyms := self loadedContacts select: [ :each | each hasNameOf: aContact ].
	homonyms ifEmpty: [ ^ nil ].
	^ homonyms detect: [ :each | each sharesPhoneOrEmailWith: aContact ] ifNone: [ homonyms first ]
]

{ #category : 'ids' }
NTContactRepository >> contactWithId: aString [
	"Answer the contact whose id is aString, ignoring case, or nil"

	^ self loadedContacts detect: [ :each | each id sameAs: aString ] ifNone: [ nil ]
]

{ #category : 'contacts' }
NTContactRepository >> contacts [
	"Answer my contacts sorted by name, ignoring case"

	^ self loadedContacts asArray sort: [ :a :b | a name asLowercase <= b name asLowercase ]
]

{ #category : 'accessing' }
NTContactRepository >> folder [

	^ folder
]

{ #category : 'accessing' }
NTContactRepository >> folder: aFolderReference [

	folder := aFolderReference
]

{ #category : 'importing' }
NTContactRepository >> import: aCollection [
	"Add and save the contacts of aCollection, read from a vCard file; answer an NTContactImport telling what was done. A contact with the name of one already there gives it its missing phones and emails instead; one that only shares an email with another is somebody else, and is added"

	| now import |
	now := DateAndTime now.
	import := NTContactImport new.
	aCollection do: [ :each |
			(self contactNamedAs: each)
				ifNil: [
						each id: (self uniqueIdFor: each id).
						each creationDate: now.
						self save: each at: now.
						import addAdded: each ]
				ifNotNil: [ :known |
						| isCompleted |
						isCompleted := known completeFrom: each.
						isCompleted ifTrue: [ self save: known at: now ].
						import add: known completed: isCompleted ] ].
	^ import
]

{ #category : 'private' }
NTContactRepository >> isFileTaken: aFileReference [

	^ aFileReference exists or: [ self loadedContacts anySatisfy: [ :each | each fileReference = aFileReference ] ]
]

{ #category : 'ids' }
NTContactRepository >> isId: aString takenBy: aContact [
	"Answer whether another contact than aContact has the id aString"

	^ self loadedContacts anySatisfy: [ :each | each ~~ aContact and: [ each id sameAs: aString ] ]
]

{ #category : 'private' }
NTContactRepository >> loadContacts [
	"Read every contact file of the folder. Files that cannot be read are skipped and listed in unreadableFiles"

	contacts := OrderedCollection new.
	unreadableFiles := OrderedCollection new.
	folder exists ifFalse: [ ^ self ].
	folder files select: [ :each | self class isContactFile: each ] thenDo: [ :file |
			[
				contacts add: ((NTContactReader read: file contents)
						 fileReference: file;
						 yourself) ]
				on: NTContactParseError
				do: [ :error | unreadableFiles add: file -> error ] ]
]

{ #category : 'private' }
NTContactRepository >> loadedContacts [

	contacts ifNil: [ self loadContacts ].
	^ contacts
]

{ #category : 'contacts' }
NTContactRepository >> newContactNamed: aString [

	^ self newContactNamed: aString at: DateAndTime now
]

{ #category : 'contacts' }
NTContactRepository >> newContactNamed: aString at: aDateAndTime [
	"Create a contact named aString and save it. Its last word is its family name, the words before are its given name; one word is a given name. Its id is made from its name and is unique, and so is its file, named after the id"

	| words contact |
	words := aString substrings.
	contact := NTContact new.
	words size > 1
		ifTrue: [
				contact givenName: (' ' join: words allButLast).
				contact familyName: words last ]
		ifFalse: [ contact givenName: (' ' join: words) ].
	contact id: (self uniqueIdFor: (NTContact idFromName: aString)).
	contact creationDate: aDateAndTime.
	self save: contact at: aDateAndTime.
	^ contact
]

{ #category : 'contacts' }
NTContactRepository >> newContactWithId: aString [
	"Create the contact of a link to a missing contact: its id is aString and its name is made from it (marcus-denker gives Marcus Denker). When a contact has this id already, answer it"

	| contact |
	(self contactWithId: aString) ifNotNil: [ :existing | ^ existing ].
	contact := self newContactNamed: (' ' join: ((aString substrings: '-_ ') collect: [ :each | each capitalized ])).
	contact id: aString.
	self save: contact.
	^ contact
]

{ #category : 'private' }
NTContactRepository >> newFileFor: aContact [
	"Answer an unused file named after the id of aContact, adding -2, -3... when the name is taken"

	| file counter |
	file := folder / (aContact id , self class contactFileSuffix).
	counter := 1.
	[ self isFileTaken: file ] whileTrue: [
			counter := counter + 1.
			file := folder / ('{1}-{2}{3}' format: {
					         aContact id.
					         counter.
					         self class contactFileSuffix }) ].
	^ file
]

{ #category : 'contacts' }
NTContactRepository >> reload [
	"Read every contact file of the folder again, for instance after a git pull"

	self loadContacts
]

{ #category : 'contacts' }
NTContactRepository >> remove: aContact [
	"Delete aContact and its file"

	aContact fileReference ifNotNil: [ :file | file ensureDelete ].
	self loadedContacts remove: aContact ifAbsent: [ nil ]
]

{ #category : 'contacts' }
NTContactRepository >> save: aContact [

	self save: aContact at: DateAndTime now
]

{ #category : 'contacts' }
NTContactRepository >> save: aContact at: aDateAndTime [
	"Record the modification time and write the file of aContact. A new contact gets a file named after its id; the file never changes afterwards, even when the id does"

	aContact fileReference ifNil: [
			aContact fileReference: (self newFileFor: aContact).
			self loadedContacts add: aContact ].
	aContact fileReference parent = folder ifFalse: [
			^ NTContactFolderError signal: ('The contact {1} belongs to another folder' format: { aContact name printString }) ].
	aContact lastModificationDate: aDateAndTime.
	folder ensureCreateDirectory.
	aContact fileReference ensureDelete.
	aContact fileReference writeStreamDo: [ :stream | stream nextPutAll: (NTContactWriter write: aContact) ]
]

{ #category : 'ids' }
NTContactRepository >> uniqueIdFor: aString [
	"Answer aString, or aString followed by -2, -3... when another contact has this id"

	| candidate index |
	candidate := aString.
	index := 1.
	[ self contactWithId: candidate ] whileNotNil: [
			index := index + 1.
			candidate := String streamContents: [ :stream | stream << aString << '-' << index printString ] ].
	^ candidate
]

{ #category : 'contacts' }
NTContactRepository >> unreadableFiles [
	"Answer the contact files the last reading could not read, as file -> NTContactParseError"

	self loadedContacts.
	^ unreadableFiles
]
