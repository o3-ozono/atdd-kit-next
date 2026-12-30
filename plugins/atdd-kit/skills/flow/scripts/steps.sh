#!/usr/bin/env bash
# Print the steps of the flow for a run of the flow skill: what `flow.sh show`
# of the setup skill prints, with its exit code. Run it from the root folder of
# the project.
#
# The flow skill reads the flow with this script and not with flow.sh, so that
# the hooks of the flow skill can tell a run of the flow skill from the setup
# skill, which reads the flow too. See lines.sh.
exec bash "$(dirname "$0")/../../setup/scripts/flow.sh" show
