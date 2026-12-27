Class {
	#name : 'BaselineOfTheNoteTaker',
	#superclass : 'BaselineOf',
	#category : 'BaselineOfTheNoteTaker',
	#package : 'BaselineOfTheNoteTaker'
}

{ #category : 'baselines' }
BaselineOfTheNoteTaker >> applicationGenerator: spec [

	spec
		baseline: 'ApplicationGenerator'
		with: [ spec repository: 'github://tesonep/PharoApplicationGenerator:master/src' ]
]

{ #category : 'baselines' }
BaselineOfTheNoteTaker >> baseline: spec [

	<baseline>
	spec for: #( common ) do: [
			spec preLoadDoIt: #preload:package:.
			self microdown: spec.
			self toplo: spec.
			self applicationGenerator: spec.
			self objcbridge: spec.
			spec
				package: 'TheNoteTaker' with: [ spec requires: #( Microdown ) ];
				package: 'TheNoteTaker-Tests' with: [ spec requires: #( TheNoteTaker ) ];
				package: 'TheNoteTaker-UI3' with: [ spec requires: #( TheNoteTaker 'TheNoteTaker-Spec' 'TheNoteTaker-Tasks-UI' 'TheNoteTaker-Contacts-UI' ) ];
				package: 'TheNoteTaker-UI3-Tests' with: [ spec requires: #( 'TheNoteTaker-UI3' 'TheNoteTaker-Tasks-UI' ) ];
				package: 'TheNoteTaker-Tasks';
				package: 'TheNoteTaker-Tasks-Tests' with: [ spec requires: #( 'TheNoteTaker-Tasks' ) ];
				package: 'TheNoteTaker-Morphic';
				package: 'TheNoteTaker-Spec' with: [ spec requires: #( 'TheNoteTaker-Morphic' ) ];
				package: 'TheNoteTaker-Spec-Tests' with: [ spec requires: #( 'TheNoteTaker-Spec' ) ];
				package: 'TheNoteTaker-Links-UI' with: [ spec requires: #( TheNoteTaker 'TheNoteTaker-Morphic' ) ];
				package: 'TheNoteTaker-Links-UI-Tests' with: [ spec requires: #( 'TheNoteTaker-Links-UI' 'TheNoteTaker-Tasks' 'TheNoteTaker-Contacts' ) ];
				package: 'TheNoteTaker-Tasks-UI' with: [ spec requires: #( 'TheNoteTaker-Tasks' 'TheNoteTaker-Spec' 'TheNoteTaker-Links-UI' ) ];
				package: 'TheNoteTaker-Tasks-UI-Tests' with: [ spec requires: #( 'TheNoteTaker-Tasks-UI' 'TheNoteTaker-Tasks-Tests' 'TheNoteTaker-Contacts' ) ];
				package: 'TheNoteTaker-Contacts';
				package: 'TheNoteTaker-Contacts-Tests' with: [ spec requires: #( 'TheNoteTaker-Contacts' ) ];
				package: 'TheNoteTaker-VCard' with: [ spec requires: #( 'TheNoteTaker-Contacts' ) ];
				package: 'TheNoteTaker-VCard-Tests' with: [ spec requires: #( 'TheNoteTaker-VCard' ) ];
				package: 'TheNoteTaker-Contacts-UI' with: [ spec requires: #( 'TheNoteTaker-Contacts' 'TheNoteTaker-VCard' ) ];
				package: 'TheNoteTaker-Contacts-UI-Tests' with: [ spec requires: #( 'TheNoteTaker-Contacts-UI' ) ];
				package: 'TheNoteTaker-App' with: [ spec requires: #( 'TheNoteTaker-UI3' 'ApplicationGenerator' 'ObjCBridge' ) ];
				package: 'TheNoteTaker-App-Tests' with: [ spec requires: #( 'TheNoteTaker-App' 'TheNoteTaker-UI3-Tests' ) ].

			spec
				group: 'Core' with: #( 'TheNoteTaker' );
				group: 'UI' with: #( 'TheNoteTaker-UI3' );
				group: 'Tasks'
				with: #( 'TheNoteTaker-Tasks' 'TheNoteTaker-Tasks-Tests' 'TheNoteTaker-Tasks-UI' 'TheNoteTaker-Tasks-UI-Tests' );
				group: 'Contacts'
				with: #( 'TheNoteTaker-Contacts' 'TheNoteTaker-Contacts-Tests' 'TheNoteTaker-VCard' 'TheNoteTaker-VCard-Tests' 'TheNoteTaker-Contacts-UI' 'TheNoteTaker-Contacts-UI-Tests' );
				group: 'Tests'
				with: #( 'TheNoteTaker-Tests' 'TheNoteTaker-Spec-Tests' 'TheNoteTaker-UI3-Tests' 'TheNoteTaker-Tasks-Tests' 'TheNoteTaker-Tasks-UI-Tests' 'TheNoteTaker-Contacts-Tests' 'TheNoteTaker-VCard-Tests' 'TheNoteTaker-Contacts-UI-Tests' 'TheNoteTaker-Links-UI-Tests' );
				group: 'App' with: #( 'TheNoteTaker-App' 'TheNoteTaker-App-Tests' );
				group: 'default' with: #( 'Tests' 'UI' ) ]
]

{ #category : 'baselines' }
BaselineOfTheNoteTaker >> microdown: spec [

	spec
		baseline: 'Microdown'
		with: [ spec
			repository: 'github://pillar-markup/Microdown:dev/src';
			loads: 'Editor'
			].
]

{ #category : 'baselines' }
BaselineOfTheNoteTaker >> objcbridge: spec [

	spec baseline: 'ObjCBridge' with: [
		spec repository: 'github://tesonep/objcbridge:master/src' ].	
]

{ #category : 'baselines' }
BaselineOfTheNoteTaker >> preload: loader package: packageSpec [
	
	#( 'Microdown' ) do: [ :name |
		(IceRepository repositoryNamed: name)
			ifNil: [ self inform: 'Project not found: ' , name ]
			ifNotNil: [ :found |
				found
					unload;
					forget ] ].
	Smalltalk globals 
			at: #BaselineOfMicrodown 
			ifPresent: [ :c | c removeFromSystem ].
	
]

{ #category : 'baselines' }
BaselineOfTheNoteTaker >> toplo: spec [

	"spec
		baseline: 'Toplo'
		with: [ 
			spec baseline: 'Toplo' with: [ spec repository: 'github://pharo-graphics/Toplo:v0.6.0/src' ].
			]."
		
	"missing component for Spec on Toplo
	
	spec
		baseline: 'Toplo'
		with: [ 
			spec baseline: 'SpecToplo' with: [ spec repository: 'github://pharo-graphics/Spec-Toplo:master/src' ].
			].
	"
]
