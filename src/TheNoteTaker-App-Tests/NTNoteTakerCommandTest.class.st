"
I check the command line specification of `NTNoteTakerCommand`: which command lines it accepts, without executing it.
"
Class {
	#name : 'NTNoteTakerCommandTest',
	#superclass : 'TestCase',
	#category : 'TheNoteTaker-App-Tests',
	#package : 'TheNoteTaker-App-Tests'
}

{ #category : 'helpers' }
NTNoteTakerCommandTest >> matches: arguments [

	^ (ClapContext withPragmaCommands
		   arguments: arguments;
		   yourself) match isValid
]

{ #category : 'tests' }
NTNoteTakerCommandTest >> testCommandLineOfTheLauncherIsValid [
	"The launcher of PharoApplicationGenerator passes the command name and --embedded"

	self assert: (self matches: {
				 NTNoteTakerCommand commandName.
				 '--embedded' })
]

{ #category : 'tests' }
NTNoteTakerCommandTest >> testCommandNameAloneIsValid [

	self assert: (self matches: { NTNoteTakerCommand commandName })
]

{ #category : 'tests' }
NTNoteTakerCommandTest >> testCommandNameIsNoteTaker [

	self assert: NTNoteTakerCommand commandName equals: 'noteTaker'
]

{ #category : 'tests' }
NTNoteTakerCommandTest >> testUnknownFlagIsInvalid [

	self deny: (self matches: {
				 NTNoteTakerCommand commandName.
				 '--unknown' })
]
