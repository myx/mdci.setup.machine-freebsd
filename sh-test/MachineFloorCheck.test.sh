#!/usr/bin/env bash
#
# A generic OS floor neither requires nor assumes myx.common: a service that
# wants it requires it. A floor step that uses it runs only where it is there.
# Read, never run: these fragments change the host they run on.

set -u

packageRoot="$( cd "$( dirname "$0" )/.." && pwd )"
failCount=0

check() {
	if eval "$2" ; then
		echo "ok   $1"
	else
		echo "FAIL $1"
		failCount=$(( failCount + 1 ))
	fi
}

check "does not require myx.common" '! grep -q "setup.feature-myx.common" "$packageRoot/project.inf"'
for fragmentFile in "$packageRoot"/host/install/*.txt ; do
	check "${fragmentFile##*/} parses" "bash -n '$fragmentFile'"
	check "${fragmentFile##*/} calls myx.common only where it is installed" "[ -z \"\$( awk '
		/^[[:space:]]*#/ { next }
		/if command -v myx[.]common/ { isGuarded = 1 ; nestDepth = 1 ; isElse = 0 ; next }
		isGuarded && /^[[:space:]]*if / { nestDepth++ }
		isGuarded && nestDepth == 1 && /^[[:space:]]*else[[:space:]]*\$/ { isElse = 1 }
		isGuarded && /^[[:space:]]*fi([[:space:]]|\$)/ { if (--nestDepth == 0) isGuarded = 0 }
		/(^|[[:space:];&|])myx[.]common [a-z]+\\// && (!isGuarded || isElse) { print FNR }
	' '$fragmentFile' )\" ]"
done

check "installs OS_PACKAGES where myx.common is not there" 'grep -q "OS_PACKAGES" "$packageRoot"/host/install/*.1.pkg.txt && grep -q "1.pkg.txt" "$packageRoot/project.inf"'

echo "$failCount failed"
[ "$failCount" = 0 ]
