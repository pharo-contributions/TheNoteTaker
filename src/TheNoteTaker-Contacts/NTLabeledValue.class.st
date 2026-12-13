"
I represent a value with a label, such as an email or a phone number of an `NTContact` and its label (work, home, mobile, other).

## Examples

```
NTLabeledValue instanceWorkEmail
```

## Usage

`NTContact>>#addEmail:label:` and `NTContact>>#addPhone:label:` create me; `NTContactWriter` writes me as `{ ""label"" : …, ""value"" : … }` and `NTContactReader` reads me back. Two labeled values with the same label and value are equal.
"
Class {
	#name : 'NTLabeledValue',
	#superclass : 'Object',
	#instVars : [
		'label',
		'value'
	],
	#category : 'TheNoteTaker-Contacts-Model',
	#package : 'TheNoteTaker-Contacts',
	#tag : 'Model'
}

{ #category : 'instances' }
NTLabeledValue class >> instanceWorkEmail [

	<sampleInstance>
	^ self label: 'work' value: 'marcus@inria.fr'
]

{ #category : 'instance creation' }
NTLabeledValue class >> label: aLabel value: aString [

	^ self new
		  label: aLabel;
		  value: aString;
		  yourself
]

{ #category : 'comparing' }
NTLabeledValue >> = anObject [

	self == anObject ifTrue: [ ^ true ].
	self class = anObject class ifFalse: [ ^ false ].
	^ label = anObject label and: [ value = anObject value ]
]

{ #category : 'comparing' }
NTLabeledValue >> hash [

	^ label hash bitXor: value hash
]

{ #category : 'accessing' }
NTLabeledValue >> label [

	^ label
]

{ #category : 'accessing' }
NTLabeledValue >> label: aString [

	label := aString
]

{ #category : 'printing' }
NTLabeledValue >> printOn: aStream [

	aStream
		nextPutAll: value asString;
		nextPutAll: ' (';
		nextPutAll: label asString;
		nextPut: $)
]

{ #category : 'accessing' }
NTLabeledValue >> value [

	^ value
]

{ #category : 'accessing' }
NTLabeledValue >> value: aString [

	value := aString
]
