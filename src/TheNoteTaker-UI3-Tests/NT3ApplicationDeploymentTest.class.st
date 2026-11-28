"
I check the deployment state of `NT3Application`: the flag that the release build (`NTDeploymentScript`) sets when it turns the image into the packaged note taker application.

## Design Rationale

- The deployment state is shared by the whole image, so I save it in `setUp` and restore it in `tearDown` through `NT3Application class>>beDeployed` and `NT3Application class>>beUndeployed`.
"
Class {
	#name : 'NT3ApplicationDeploymentTest',
	#superclass : 'TestCase',
	#instVars : [
		'wasDeployed'
	],
	#category : 'TheNoteTaker-UI3-Tests',
	#package : 'TheNoteTaker-UI3-Tests'
}

{ #category : 'running' }
NT3ApplicationDeploymentTest >> setUp [

	super setUp.
	wasDeployed := NT3Application isDeployed
]

{ #category : 'running' }
NT3ApplicationDeploymentTest >> tearDown [

	wasDeployed
		ifTrue: [ NT3Application beDeployed ]
		ifFalse: [ NT3Application beUndeployed ].
	super tearDown
]

{ #category : 'tests' }
NT3ApplicationDeploymentTest >> testBeDeployedMakesTheApplicationDeployed [

	NT3Application beUndeployed.
	NT3Application beDeployed.
	self assert: NT3Application isDeployed
]

{ #category : 'tests' }
NT3ApplicationDeploymentTest >> testBeUndeployedMakesTheApplicationNotDeployed [

	NT3Application beDeployed.
	NT3Application beUndeployed.
	self deny: NT3Application isDeployed
]
