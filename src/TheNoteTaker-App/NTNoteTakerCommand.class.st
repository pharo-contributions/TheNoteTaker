"
I am the `noteTaker` command line entry point of the packaged TheNoteTaker application.

In Pharo 14, command lines are handled by Clap: I declare my specification with a `<commandline>` pragma, so `./pharo NoteTaker.image noteTaker` launches the note taker. The launcher made by PharoApplicationGenerator always adds `--embedded`.

## Examples

```
NTNoteTakerCommand commandSpecification
```

## Design Rationale

- I only parse the command line: `NTPackagedApplication>>launch` does the launch, so it can be used without a command line.
- I keep the image running once the command line is processed (`doNotQuitImage`): the note taker lives in the image.

## Usage

Clap creates me when the image starts with `noteTaker` as first argument (see `ClapCommandSpec`), and sends me `execute`.
`NTPackagedApplication` gives my `commandName` to PharoApplicationGenerator, which writes it in the launcher parameters.
"
Class {
	#name : 'NTNoteTakerCommand',
	#superclass : 'ClapPharoApplication',
	#category : 'TheNoteTaker-App',
	#package : 'TheNoteTaker-App'
}

{ #category : 'command line' }
NTNoteTakerCommand class >> commandName [
	"The command name given to PharoApplicationGenerator, which the launcher passes to the image"

	^ 'noteTaker'
]

{ #category : 'command line' }
NTNoteTakerCommand class >> commandSpecification [

	<commandline>
	^ (ClapCommandSpec id: self commandName asSymbol)
		  description: 'Launch TheNoteTaker, a note taking application developed in Pharo';
		  commandClass: self;
		  addHelp;
		  addFlag: #embedded description: 'run as a packaged application (passed by the PharoApplicationGenerator launcher)';
		  yourself
]

{ #category : 'execution' }
NTNoteTakerCommand >> execute [

	self doNotQuitImage.
	NTPackagedApplication new launch
]
