#!/bin/sh
set -eu

output="$1"
build="$(date +%Y%m%d.%H%M%S)"
commit="$(git -C "$SRCROOT" rev-parse --short HEAD 2>/dev/null || true)"
changes="$(git --no-optional-locks -C "$SRCROOT" status --porcelain 2>/dev/null || true)"

mkdir -p "$(dirname "$output")"

{
    cat <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
	<key>build</key>
	<string>$build</string>
PLIST
    if [ -n "$commit" ]; then
        printf '\t<key>commit</key>\n\t<string>%s</string>\n' "$commit"
    fi
    if [ -n "$changes" ]; then
        printf '\t<key>hasUncommittedChanges</key>\n\t<true/>\n'
    else
        printf '\t<key>hasUncommittedChanges</key>\n\t<false/>\n'
    fi
    printf '</dict>\n</plist>\n'
} > "$output"
