# The parts for iOS live in a plugin of their own

## Status

Accepted

## Context

The atdd skill judges a test by the exit code of the command that runs it.
`xcodebuild` exits with 0 when no test matches the selection, so a project for an Apple platform needs a command that also reads the result of the run.
Such a command, and the parts for iOS that may follow it, only serve projects that use Xcode.

A user installs a plugin by its name, so a name is hard to change after people have installed it.
A project turns a plugin on or off as a whole.

These options were compared.

| Option | What it costs |
|---|---|
| A new plugin `atdd-kit-ios` | The repository distributes one more plugin, and a project for iOS installs it as well. |
| `atdd-kit-upstream` | The plugin holds the skills that a project uses before the implementation. Running tests belongs to the implementation. |
| `atdd-kit` | Each project gets the parts for iOS, also a project that never uses Xcode, and the plugin no longer holds the atdd skill alone. |

## Decision

The parts that depend on Xcode live in the plugin `atdd-kit-ios`.
`atdd-kit` and `atdd-kit-upstream` hold nothing that depends on Xcode.

## Consequences

- A project that does not use Xcode installs nothing new and sees no new skill.
- The atdd skill does not name the plugin. It works with it only through the command that a test is run with.
- A part for another platform, such as the web, can get its own plugin in the same way.
- A person who builds for iOS has to know that the plugin exists, so the README names it.
