"
I am a row of a postal address: its label and street on a first line, its postal code, city and country below (`address`, an `NTPostalAddress`). See `NTContactRowPresenter`.

## Examples

```
NTPostalAddressRowPresenter instanceWorkAddress
```
"
Class {
	#name : 'NTPostalAddressRowPresenter',
	#superclass : 'NTContactRowPresenter',
	#instVars : [
		'streetInput',
		'postalCodeInput',
		'cityInput',
		'countryInput'
	],
	#category : 'TheNoteTaker-Contacts-UI',
	#package : 'TheNoteTaker-Contacts-UI'
}

{ #category : 'instances' }
NTPostalAddressRowPresenter class >> instanceWorkAddress [

	<sampleInstance>
	^ self new
		  labels: NTContactEditorPresenter addressLabels;
		  address: NTPostalAddress instanceWorkAddress;
		  yourself
]

{ #category : 'accessing' }
NTPostalAddressRowPresenter >> address [

	^ NTPostalAddress new
		  label: self label;
		  street: streetInput text asString trimBoth;
		  postalCode: postalCodeInput text asString trimBoth;
		  city: cityInput text asString trimBoth;
		  country: countryInput text asString trimBoth;
		  yourself
]

{ #category : 'accessing' }
NTPostalAddressRowPresenter >> address: aPostalAddress [

	self label: aPostalAddress label.
	streetInput text: (aPostalAddress street ifNil: [ '' ]).
	postalCodeInput text: (aPostalAddress postalCode ifNil: [ '' ]).
	cityInput text: (aPostalAddress city ifNil: [ '' ]).
	countryInput text: (aPostalAddress country ifNil: [ '' ])
]

{ #category : 'accessing' }
NTPostalAddressRowPresenter >> cityInput [

	^ cityInput
]

{ #category : 'accessing' }
NTPostalAddressRowPresenter >> countryInput [

	^ countryInput
]

{ #category : 'layout' }
NTPostalAddressRowPresenter >> defaultLayout [
	"The street on its own line, the postal code, city and country below it"

	^ SpBoxLayout newTopToBottom
		  spacing: 2;
		  add: (SpBoxLayout newLeftToRight
				   spacing: 4;
				   add: labelList width: 90;
				   add: streetInput;
				   add: removeButton width: 28;
				   yourself)
		  height: 28;
		  add: (SpBoxLayout newLeftToRight
				   spacing: 4;
				   add: self newNullPresenter width: 90;
				   add: postalCodeInput width: 90;
				   add: cityInput;
				   add: countryInput;
				   add: self newNullPresenter width: 28;
				   yourself)
		  height: 28;
		  yourself
]

{ #category : 'initialization' }
NTPostalAddressRowPresenter >> initializeInputs [

	streetInput := self newTextInput placeholder: 'Street'; yourself.
	postalCodeInput := self newTextInput placeholder: 'Postal code'; yourself.
	cityInput := self newTextInput placeholder: 'City'; yourself.
	countryInput := self newTextInput placeholder: 'Country'; yourself
]

{ #category : 'accessing' }
NTPostalAddressRowPresenter >> inputs [

	^ {
		  streetInput.
		  postalCodeInput.
		  cityInput.
		  countryInput }
]

{ #category : 'accessing' }
NTPostalAddressRowPresenter >> postalCodeInput [

	^ postalCodeInput
]

{ #category : 'layout' }
NTPostalAddressRowPresenter >> rowHeight [
	"The street, then the postal code, city and country"

	^ 58
]

{ #category : 'accessing' }
NTPostalAddressRowPresenter >> streetInput [

	^ streetInput
]
