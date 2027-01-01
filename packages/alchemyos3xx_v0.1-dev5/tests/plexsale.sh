#!/bin/sh
# Needs aos.sh plex first.   plexsale.sh VOLUMES WORK sell GLOBAL sale    then   plexsale.sh VOLUMES WORK pull sale 1 5000-hold       What it does is said in plexsale.rex
AOS_PROGRAM=$(cd "$(dirname "$0")" && pwd)/plexsale.rex; export AOS_PROGRAM; exec sh "$(dirname "$0")/../aos.sh" sale "$@"
