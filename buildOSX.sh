#!/bin/bash
# Build the TheNoteTaker macOS application (build/NoteTaker-Installer.dmg).
# Run from the repository root: the icons are read from ressources/.

set -x
set -e

# In GitHub Actions, load the checked out sources; locally, load from GitHub
if [ -n "$GITHUB_WORKSPACE" ]
then
	REPOSITORY="gitlocal://$GITHUB_WORKSPACE/src"
else
	REPOSITORY="github://pharo-contributions/TheNoteTaker:master/src"
fi

wget -O - get.pharo.org/64/140+vm | bash
./pharo Pharo.image save NoteTaker

# Pharo comes with a Microdown version; unload it so that the baseline loads the one it needs
./pharo NoteTaker.image --no-default-preferences st scripts/preLoading.st --save --quit

./pharo NoteTaker.image --no-default-preferences eval --save "Metacello new
	baseline: 'TheNoteTaker';
	repository: '$REPOSITORY';
	onUpgradeUseLoaded;
	onConflictUseLoaded;
	load: #( 'default' 'App' )"

# NTPackagedApplication finds the icons in ressources/ of the repository Metacello registered in Iceberg
./pharo NoteTaker.image --no-default-preferences eval "NTPackagedApplication generateOSXPackage"

# Since 2026-11-28, the VM headers (include/latest12.zip) keep sq.h and assert.h in pharovm/common and
# sqPlatformSpecific.h in pharovm/osx, which the generated CMakeLists.txt does not search yet
if ! grep -q 'build/include/pharovm/common' build/CMakeLists.txt
then
	perl -0pi -e 's#(\t\$\{CMAKE_CURRENT_BINARY_DIR\}/build/include/pharovm\n)#$1\t\$\{CMAKE_CURRENT_BINARY_DIR\}/build/include/pharovm/common\n\t\$\{CMAKE_CURRENT_BINARY_DIR\}/build/include/pharovm/osx\n#' build/CMakeLists.txt
	grep -q 'build/include/pharovm/common' build/CMakeLists.txt
fi

cd build
chmod +x build.sh
./build.sh
