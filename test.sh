#!/bin/bash
# Local macOS test targets. Each executable and its temporary data stay out of Git.
set -euo pipefail
cd "$(dirname "$0")"
build=$(mktemp -d "${TMPDIR:-/tmp}/practice-tests.XXXXXXXX")
trap 'find "$build" -depth -delete' EXIT
reader=(Practice/{CardReferences,LiveReader,TableReview,ReviewMatcher,ReviewFeatures,SessionAnalysis}.swift)
run() {
    local source=$1
    shift
    xcrun swiftc -O "${reader[@]}" "$source" -o "$build/test"
    "$build/test" "$@"
}
if [[ $# == 0 ]]; then
    xcrun swiftc Practice/Drill.swift Tests/main.swift -o "$build/shoe"
    "$build/shoe"
    run Tests/Pattern/main.swift
    exit 0
fi
target=$1
shift
case "$target" in
    Distance) count=2 ;;
    Review|Live|Sequence) count=3 ;;
    Photos|Sparse|Detail|Lighting|Recording) count=1 ;;
    ReviewPhoto|Deal) count=2 ;;
    *) echo "Unknown test. See Tests/README.md." >&2; exit 2 ;;
esac
if [[ $# != "$count" ]]; then
    echo "$target requires $count arguments. See Tests/README.md." >&2
    exit 2
fi
file="Tests/$target/main.swift"
if [[ ! -f "$file" ]]; then file="Tests/$target/${target}Test.swift"; fi
run "$file" "$@"
