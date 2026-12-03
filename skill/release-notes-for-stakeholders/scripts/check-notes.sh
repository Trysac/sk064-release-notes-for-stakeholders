#!/bin/sh
# Lite checks on a release notes file: R01 jargon, R03 breaking without action, R07 empty.
# Prints file:line: RULE message. Exit 0 no findings, 1 findings, 2 usage error.
if [ "$#" -ne 1 ] || [ ! -r "$1" ]; then
  echo "usage: check-notes.sh <notes.md>" >&2
  exit 2
fi
file=$1
awk -v file="$file" '
BEGIN {
  found = 0
  bullets = 0
  total = split("refactor refactoring regex mutex npe orm dto linter lint monorepo deadlock middleware deserialize serializer rebase cherry-pick", jargon, " ")
}
/^[ \t]*[-*][ \t]+/ {
  bullets++
  low = tolower($0)
  for (i = 1; i <= total; i++) {
    if (match(low, "(^|[^a-z0-9])" jargon[i] "([^a-z0-9]|$)")) {
      print file ":" NR ": SK064-R01 internal jargon: " jargon[i]
      found = 1
    }
  }
  if (low ~ /(^|[^a-z0-9])breaking([^a-z0-9]|$)/ && low !~ /(^|[^a-z0-9])action( required)?:/) {
    print file ":" NR ": SK064-R03 breaking change without a required action"
    found = 1
  }
}
END {
  if (bullets == 0) {
    print file ":1: SK064-R07 release notes are empty"
    found = 1
  }
  exit found
}
' "$file"
