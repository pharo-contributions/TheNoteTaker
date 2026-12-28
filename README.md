[![license-badge](https://img.shields.io/badge/license-MIT-blue.svg)](https://img.shields.io/badge/license-MIT-blue.svg)
[![PRs Welcome](https://img.shields.io/badge/PRs-welcome-brightgreen.svg?style=flat-square)](http://makeapullrequest.com)
[![Project Status: Active – The project has reached a stable, usable state and is being actively developed.](http://www.repostatus.org/badges/latest/active.svg)](http://www.repostatus.org/#active)

TheNoteTaker is an application to manage notes, contact address, and todo list. 


# Usage

- If you install the application from an executable, the UI will be already displayed.
- If you install the application through the Metacello manager
	- You can open the application through the UI: **Library** -> **The Note Taker**
	- Or you can open the application with the following expression:

```smalltalk
NT3Application open.
```

# Screenshot

<img width="915" alt="Screenshot 2024-02-08 at 20 30 03" src="https://github.com/hernanmd/the-note-taker/assets/4825959/707d20ef-b67c-48b3-8e56-4092318a7746">

# Implementation notes

## MacOS

The application is built on Pharo 14 with [PharoApplicationGenerator](https://github.com/tesonep/PharoApplicationGenerator).
Each push to `master` builds it in GitHub Actions (`.github/workflows/packagingOSX.yml`) and publishes the DMG in the
[latest-macos](https://github.com/pharo-contributions/TheNoteTaker/releases/tag/latest-macos) prerelease.

To build it locally (needs CMake 4.0 or newer, and `brew install create-dmg imagemagick sdl2`), run from the repository root:

```bash
./buildOSX.sh
```

It loads the `default` and `App` groups in a fresh Pharo 14 image, generates the build project in `build/`
(`NTPackagedApplication generateOSXPackage`) and makes `build/NoteTaker-Installer.dmg`.
Before packaging, you can run the entry point of the image as the application launcher does:

```bash
./pharo NoteTaker.image noteTaker --embedded
```

The application is only signed ad hoc: the first time, macOS blocks it. Right-click it and choose *Open*,
or run `xattr -cr /Applications/NoteTaker.app`.


# Installation for Contributions

```smalltalk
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

Metacello new	
	baseline: 'TheNoteTaker';	
	repository: 'github://pharo-contributions/TheNoteTaker/';	
	load.
```



# License
	
This software is licensed under the MIT License.

Copyright Stéphane Ducasse 2024 - 2027 with contributions of Hernán Morales Durand and Quentin Moutte.

Permission is hereby granted, free of charge, to any person obtaining a copy of this software and associated documentation files (the "Software"), to deal in the Software without restriction, including without limitation the rights to use, copy, modify, merge, publish, distribute, sublicense, and/or sell copies of the Software, and to permit persons to whom the Software is furnished to do so, subject to the following conditions:

The above copyright notice and this permission notice shall be included in all copies or substantial portions of the Software.

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY, FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM, OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE SOFTWARE.

# Authors

Hernán Morales Durand
