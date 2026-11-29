"
I am TheNoteTaker packaged as a macOS application: I know its metadata, I generate its build project with PharoApplicationGenerator, and I launch it when the packaged image starts.

The note taker is a Spec application on Morphic, so I show the Morphic world in the operating system window and open `NT3Application` as the world window.

## Examples

```
NTPackagedApplication instanceDefault
```

## Design Rationale

- The packaged application never opens the Pharo IDE: the note taker fills the world window, and closing that window quits.
- Closing the window or choosing Quit first saves the unsaved notes (`NT3Application>>saveAll`), since the autosave may not have run yet. Pharo 14 calls the `windowCloseAction` of the `OSWorldRenderer` when the operating system window is closed: I set it, the main world leaves it empty.
- My metadata are constants in methods rather than settings: they describe one application.
- PharoApplicationGenerator downloads the VM `latest10.zip` by default; Pharo 14 runs on `latest12.zip`, so I give it explicitly.

## Usage

1. `buildOSX.sh` sends `NTPackagedApplication class>>generateOSXPackage`: I write the build project in `build/`, then the script runs its `build.sh`, which makes the DMG.
2. When the packaged image starts, the launcher runs `noteTaker --embedded`: `NTNoteTakerCommand>>execute` creates me and sends `launch`.
3. I keep the `NT3Application` I opened, to save its notes when the application quits (`quit`).

## Implementation Notes

- The icons are read from `ressources/` of the Iceberg repository holding my code (Metacello registers it when loading with `gitlocal://` or `github://`), or of the working directory.
- `quitBlock` quits the image without saving it; it can be replaced, so that `quit` can be exercised without quitting.
"
Class {
	#name : 'NTPackagedApplication',
	#superclass : 'Object',
	#instVars : [
		'noteTaker',
		'quitBlock'
	],
	#category : 'TheNoteTaker-App',
	#package : 'TheNoteTaker-App'
}

{ #category : 'packaging' }
NTPackagedApplication class >> generateOSXPackage [
	"Called by buildOSX.sh"

	self new generateOSXPackage
]

{ #category : 'instances' }
NTPackagedApplication class >> instanceDefault [

	<sampleInstance>
	^ self new
]

{ #category : 'metadata' }
NTPackagedApplication >> appName [

	^ 'NoteTaker'
]

{ #category : 'metadata' }
NTPackagedApplication >> bundleIdentifier [

	^ 'org.pharo.notetaker'
]

{ #category : 'launching' }
NTPackagedApplication >> configureWorldWindow [
	"The operating system window shows the application name and icon, whatever the image"

	AppGeneratorSupport windowTitle: self displayName.
	AppGeneratorSupport whenWorldWindowTitleChangedDo: [ :driver :osWindow | "keep the application title" ].
	self iconForm ifNotNil: [ :form | AppGeneratorSupport worldIcon: form ]
]

{ #category : 'metadata' }
NTPackagedApplication >> displayName [

	^ 'Note Taker'
]

{ #category : 'packaging' }
NTPackagedApplication >> generateOSXPackage [
	"Generate the macOS build project (CMake, Info.plist, build.sh) in build/; the PNG icon goes next to the image, for the world window"

	AppGeneratorOSXGenerator new
		properties: self osxProperties;
		outputDirectory: self outputDirectory;
		addExternalFile: self iconPngFile;
		generate
]

{ #category : 'files' }
NTPackagedApplication >> iconForm [
	"Answer the icon of the world window, copied next to the image of the packaged application, or nil"

	| file |
	file := FileLocator imageDirectory / self iconPngFile basename.
	file exists ifFalse: [ ^ nil ].
	^ ImageReadWriter formFromFileNamed: file
]

{ #category : 'files' }
NTPackagedApplication >> iconPngFile [

	^ self resourcesDirectory / 'logo.png'
]

{ #category : 'files' }
NTPackagedApplication >> iconSetFile [

	^ self resourcesDirectory / 'logo.icns'
]

{ #category : 'metadata' }
NTPackagedApplication >> infoString [

	^ 'A note taking application written in Pharo'
]

{ #category : 'launching' }
NTPackagedApplication >> launch [
	"Start the packaged application: error handling, world window, native macOS menu, then the note taker.
	Closing the window or choosing Quit saves the notes and quits."

	AppGeneratorSupport isEmbedded ifTrue: [ AppGeneratorSupport errorHandler: AppGeneratorSDLMessageErrorHandler new ].
	self configureWorldWindow.
	OSPlatform current isMacOSX ifTrue: [ self macMenu beMainMenu ].
	self showInWorldWindow: [ self openNoteTaker ]
]

{ #category : 'menu' }
NTPackagedApplication >> macMenu [
	"Answer the native macOS menu bar. It is only described here: Cocoa is touched when it becomes the main menu."

	| menu |
	menu := CocoaMenu new.
	menu title: 'MainMenu'.
	menu addSubmenu: 'Application' with: [ :m | m addItemWithTitle: 'Quit' action: [ self quit ] shortcut: 'q' ].
	^ menu
]

{ #category : 'accessing' }
NTPackagedApplication >> noteTaker [

	^ noteTaker
]

{ #category : 'accessing' }
NTPackagedApplication >> noteTaker: aNT3Application [

	noteTaker := aNT3Application
]

{ #category : 'launching' }
NTPackagedApplication >> openNoteTaker [

	noteTaker := NT3Application onSettings: NTSettings default.
	noteTaker startFullScreen
]

{ #category : 'packaging' }
NTPackagedApplication >> osxProperties [
	"Answer the properties given to the macOS generator of PharoApplicationGenerator"

	^ Dictionary new
		  at: #AppName put: self appName;
		  at: #DisplayName put: self displayName;
		  at: #InfoString put: self infoString;
		  at: #BundleIdentifier put: self bundleIdentifier;
		  at: #ShortVersion put: self shortVersion;
		  at: #CommandLineHandler put: NTNoteTakerCommand commandName;
		  at: #VMZipFile put: self vmZipFile;
		  at: #VMIncludeZipFile put: self vmZipFile;
		  at: #IconSetFile put: self iconSetFile;
		  yourself
]

{ #category : 'packaging' }
NTPackagedApplication >> outputDirectory [

	^ FileLocator workingDirectory / 'build'
]

{ #category : 'launching' }
NTPackagedApplication >> quit [
	"Save the unsaved notes, then quit"

	noteTaker ifNotNil: [ :application | application saveAll ].
	self quitBlock value
]

{ #category : 'accessing' }
NTPackagedApplication >> quitBlock [

	^ quitBlock ifNil: [ quitBlock := [ Smalltalk snapshot: false andQuit: true ] ]
]

{ #category : 'accessing' }
NTPackagedApplication >> quitBlock: aBlock [

	quitBlock := aBlock
]

{ #category : 'files' }
NTPackagedApplication >> resourcesDirectory [
	"The icons are in ressources/ of the Iceberg repository holding my code, whatever its name, or of the working directory"

	^ (IceRepository registeredRepositoryIncludingPackage: self class package)
		  ifNil: [ FileLocator workingDirectory / 'ressources' ]
		  ifNotNil: [ :repository | repository location / 'ressources' ]
]

{ #category : 'metadata' }
NTPackagedApplication >> shortVersion [

	^ '1.0.0'
]

{ #category : 'launching' }
NTPackagedApplication >> showInWorldWindow: aBlock [
	"Run aBlock, which fills the world, while no Morphic UI process runs, then show the world in an operating system window whose closing quits"

	| world |
	MorphicUIManager uiProcess ifNotNil: [ :process | process terminate ].
	aBlock value.
	world := self currentWorld.
	world worldState
		worldRenderer: ((OSWorldRenderer forWorld: world)
				 windowCloseAction: [ self quit ];
				 yourself);
		doFullRepaint.
	MorphicUIManager new spawnNewProcess
]

{ #category : 'metadata' }
NTPackagedApplication >> vmZipFile [
	"The VM installed by get.pharo.org/64/140+vm, published as latest12.zip"

	^ 'latest12.zip'
]
