"
I check `NTPackagedApplication`: the metadata given to PharoApplicationGenerator, and quitting, which saves the unsaved notes before running the quit block.

## Design Rationale

- I never launch the application nor open a window: the quit block is replaced so that quitting only records it, and the notes are in a memory file system.
"
Class {
	#name : 'NTPackagedApplicationTest',
	#superclass : 'TestCase',
	#instVars : [
		'packagedApplication',
		'noteTaker',
		'hasQuit'
	],
	#category : 'TheNoteTaker-App-Tests',
	#package : 'TheNoteTaker-App-Tests'
}

{ #category : 'running' }
NTPackagedApplicationTest >> setUp [

	super setUp.
	hasQuit := false.
	noteTaker := NT3Application new
		             notesFolder: FileSystem memory root / 'Notes';
		             autosaveTimer: NT3ManualTimer new;
		             yourself.
	noteTaker loadNotes.
	packagedApplication := NTPackagedApplication new
		                       noteTaker: noteTaker;
		                       quitBlock: [ hasQuit := true ];
		                       yourself
]

{ #category : 'tests' }
NTPackagedApplicationTest >> testIconFilesExist [
	"The generator copies them into the application; they are found through the repository of TheNoteTaker, whatever its name in Iceberg"

	self assert: packagedApplication iconSetFile exists.
	self assert: packagedApplication iconPngFile exists
]

{ #category : 'tests' }
NTPackagedApplicationTest >> testOSXPropertiesDescribeTheApplication [

	| properties |
	properties := packagedApplication osxProperties.
	self assert: (properties at: #AppName) equals: 'NoteTaker'.
	self assert: (properties at: #DisplayName) equals: 'Note Taker'.
	self assert: (properties at: #BundleIdentifier) equals: 'org.pharo.notetaker'.
	self assert: (properties at: #ShortVersion) equals: '1.0.0'
]

{ #category : 'tests' }
NTPackagedApplicationTest >> testOSXPropertiesLaunchTheNoteTakerCommand [

	self assert: (packagedApplication osxProperties at: #CommandLineHandler) equals: NTNoteTakerCommand commandName
]

{ #category : 'tests' }
NTPackagedApplicationTest >> testOSXPropertiesUseTheIconSet [

	self assert: (packagedApplication osxProperties at: #IconSetFile) equals: packagedApplication iconSetFile.
	self assert: packagedApplication iconSetFile basename equals: 'logo.icns'
]

{ #category : 'tests' }
NTPackagedApplicationTest >> testOSXPropertiesUseTheVMOfPharo14 [
	"get.pharo.org/64/140+vm installs the VM published as latest12.zip; the generator default is latest10.zip"

	| properties |
	properties := packagedApplication osxProperties.
	self assert: (properties at: #VMZipFile) equals: 'latest12.zip'.
	self assert: (properties at: #VMIncludeZipFile) equals: 'latest12.zip'
]

{ #category : 'tests' }
NTPackagedApplicationTest >> testQuitRunsTheQuitBlock [

	packagedApplication quit.
	self assert: hasQuit
]

{ #category : 'tests' }
NTPackagedApplicationTest >> testQuitSavesTheUnsavedNotes [

	| note |
	note := noteTaker newNoteTitled: 'Idea' tagNames: #(  ).
	note contents: 'Idea changed'.
	noteTaker noteEdited: note.
	packagedApplication quit.
	self deny: (noteTaker isUnsaved: note).
	self assert: note fileReferenceContents equals: 'Idea changed'
]

{ #category : 'tests' }
NTPackagedApplicationTest >> testResourcesDirectoryIsInTheRepositoryOfTheCode [

	self
		assert: packagedApplication resourcesDirectory
		equals: (IceRepository registeredRepositoryIncludingPackage: NTPackagedApplication package) location / 'ressources'
]
