"
I represent a postal address of an `NTContact`: a label (work, home, other), a street, a postal code, a city and a country. Each part may be empty.

## Examples

```
NTPostalAddress instanceWorkAddress
```

## Usage

`NTContact>>#addAddress:` adds me to a contact; `NTContactWriter` writes me as a JSON object of my non-empty parts and `NTContactReader` reads me back. Two addresses with the same parts are equal (`parts`).
"
Class {
	#name : 'NTPostalAddress',
	#superclass : 'Object',
	#instVars : [
		'label',
		'street',
		'postalCode',
		'city',
		'country'
	],
	#category : 'TheNoteTaker-Contacts-Model',
	#package : 'TheNoteTaker-Contacts',
	#tag : 'Model'
}

{ #category : 'instances' }
NTPostalAddress class >> instanceWorkAddress [

	<sampleInstance>
	^ self new
		  label: 'work';
		  street: '40 avenue Halley';
		  postalCode: '59650';
		  city: 'Villeneuve d''Ascq';
		  country: 'France';
		  yourself
]

{ #category : 'comparing' }
NTPostalAddress >> = anObject [

	self == anObject ifTrue: [ ^ true ].
	self class = anObject class ifFalse: [ ^ false ].
	^ self parts = anObject parts
]

{ #category : 'accessing' }
NTPostalAddress >> city [

	^ city
]

{ #category : 'accessing' }
NTPostalAddress >> city: aString [

	city := aString
]

{ #category : 'accessing' }
NTPostalAddress >> country [

	^ country
]

{ #category : 'accessing' }
NTPostalAddress >> country: aString [

	country := aString
]

{ #category : 'comparing' }
NTPostalAddress >> hash [

	^ self parts hash
]

{ #category : 'accessing' }
NTPostalAddress >> label [

	^ label
]

{ #category : 'accessing' }
NTPostalAddress >> label: aString [

	label := aString
]

{ #category : 'accessing' }
NTPostalAddress >> parts [
	"Answer my label, street, postal code, city and country, in that order"

	^ {
		  label.
		  street.
		  postalCode.
		  city.
		  country }
]

{ #category : 'accessing' }
NTPostalAddress >> postalCode [

	^ postalCode
]

{ #category : 'accessing' }
NTPostalAddress >> postalCode: aString [

	postalCode := aString
]

{ #category : 'printing' }
NTPostalAddress >> printOn: aStream [

	aStream nextPutAll: (', ' join: ({ street. postalCode. city. country } select: [ :each | each isNotNil and: [ each isNotEmpty ] ]))
]

{ #category : 'accessing' }
NTPostalAddress >> street [

	^ street
]

{ #category : 'accessing' }
NTPostalAddress >> street: aString [

	street := aString
]
