#!/bin/sh
# Runs GUT headless. Fails if any test fails OR any script has an error
# (GUT silently skips scripts that fail to parse).
godot --headless -s addons/gut/gut_cmdln.gd -gconfig=.gutconfig.json > test_output.log 2>&1
status=$?
grep -E "SCRIPT ERROR|Parse Error" test_output.log && { echo "Script errors found"; exit 1; }
tail -12 test_output.log
exit $status
