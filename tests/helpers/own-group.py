"""Run a command as the leader of a new process group.

usage: own-group.py <file> <command> [argument]...

Writes the ID of the process group to <file>, then becomes the command. The
caller can list the processes of the group after the command has exited.
"""
import os
import sys

os.setpgid(0, 0)
with open(sys.argv[1], "w") as out:
    out.write(str(os.getpgrp()) + "\n")
os.execvp(sys.argv[2], sys.argv[2:])
