#!/usr/bin/env bash
# Print the steps of the flow for a run that takes a request through them: what
# `flow.sh show` prints, with its exit code. Run it from the root folder of the
# project.
#
# A run that takes a request through the flow reads the flow with this script
# and not with flow.sh, so that the hooks can tell it from a run that shows or
# changes the flow. See lines.sh.
exec bash "$(dirname "$0")/flow.sh" show
