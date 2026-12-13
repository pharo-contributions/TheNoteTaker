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

# Since 2026-11-28, the VM core (latest12.zip) is named @rpath/libPharoVMCore.dylib: the launcher needs the
# run path @executable_path/Plugins (where build.sh copies the VM), as the Pharo executable of the VM has
if ! grep -q 'executable_path/Plugins' build/CMakeLists.txt
then
	perl -pi -e 's#^(target_link_libraries\((\S+) PharoVMCore\)\n)#$1set_target_properties($2 PROPERTIES BUILD_RPATH "\@executable_path/Plugins")\n#' build/CMakeLists.txt
	grep -q 'executable_path/Plugins' build/CMakeLists.txt
fi

# The VM plugins include symbolic links (libz.dylib -> libz.1.dylib...). The bundle is signed with them, but the
# DMG holds plain files instead, so its signature is invalid ("a sealed resource is missing or invalid").
# Copy the plugins with the links resolved, before build.sh signs the bundle.
perl -pi -e 's#^cp -Rf (build/vm/Pharo\.app/Contents/MacOS/Plugins/)#cp -RLf $1#' build/build.sh
grep -q '^cp -RLf build/vm/Pharo.app/Contents/MacOS/Plugins/' build/build.sh

# Render the world with the SDL2 window driver, as Pharo Launcher does for its Morphic application
# (pharo-project/pharo-launcher, build.sh): otherwise the note taker opens with its text mangled.
# The variable is set by macOS when it launches the application, before the image starts.
PLIST=build/NoteTaker.app/Contents/Info.plist
/usr/libexec/PlistBuddy \
	-c "Add :LSEnvironment dict" \
	-c "Add :LSEnvironment:PHARO_WINDOW_DRIVER string OSSDL2Driver" \
	"$PLIST"

cd build
chmod +x build.sh
./build.sh
