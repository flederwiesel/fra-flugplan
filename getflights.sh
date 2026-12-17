#!/bin/bash

readonly SCRIPTDIR=$(realpath "$(dirname "${BASH_SOURCE[0]}")")
readonly DATADIR="${SCRIPTDIR%/vault*}"

date=$(date --rfc-3339=seconds)
result=$(curl -Ls https://fra-flugplan.de/getflights.php 2>&1)
status=$?

if [ $status -eq 0 ]; then
	if [ -n "$result" ]; then
		echo "$date $result" | tee >(sed ':a N; s/\n//g; ta' >> "$DATADIR/var/log/getflights")
		status=1
	fi
fi

echo "$date $status" > "$DATADIR/var/log/getflights.lastrun"

exit $status
