#!/usr/bin/env bash
# SPDX-FileCopyrightText: 2026 Hearth contributors
# SPDX-License-Identifier: AGPL-3.0-only
#
# Makes the public copy of this repository.
#
# The working repository keeps its own notes under private/ (decisions about
# one installation, test records, screenshots of test documents). Those never
# leave it. The public copy is a branch named "public" in which every commit
# is a snapshot of main without private/:
#
#   upstream history ... o---o---o        (unchanged, upstream's own commits)
#                                 \
#   public                         S1---S2---S3   (snapshots made here)
#
# A snapshot holds main's files at that moment, minus private/. Its parents
# are the previous snapshot and, when main has taken a newer upstream commit
# since, that upstream commit, so upstream's history stays intact and
# shareable while nothing of main's own history (which did contain private
# files) is ever published. Only the snapshot's tree is new content, so that
# tree is all a secret scan has to cover.
#
# Before refs/heads/public moves, the new snapshot is checked: every file's
# text, every file and folder path, and the commit's author, committer and
# message go through private/export/public-scan.py with the word list
# private/export/public-deny.txt and its narrow, upstream-only exceptions
# private/export/public-allow.txt (private hosts and accounts, the owner's
# private details, assistant and model names, their commit trailers). Any
# hit, and any failure of the check itself, leaves the branch where it was.
# The snapshot is made as the public identity (ifedan-ed's GitHub noreply
# address), never the machine's own git identity.
#
# Usage: hearth/export-public.sh            make a snapshot if main changed
#        hearth/export-public.sh --check    print what the snapshot would
#                                           leave out and stop
# It never pushes. Push refs/heads/public to the public remote's hearth
# branch after the scan:  git push github public:hearth
#
# HEARTH_MAIN_REF names the commit to snapshot (default: the local branch
# main). Work done in a worktree is pushed to origin's main, and the local
# main may be checked out elsewhere and behind: HEARTH_MAIN_REF=origin/main
# after a fetch snapshots what was pushed.
set -euo pipefail

cd "$(git rev-parse --show-toplevel)"
private_dir="private"
# The check's files live in private/, so they are never published.
check_dir="$private_dir/export"
# The identity of every snapshot: the public account's noreply address.
public_name="ifedan-ed"
public_email="ifedan-ed@users.noreply.github.com"
upstream_ref="${HEARTH_UPSTREAM_REF:-upstream/main}"
main_ref="${HEARTH_MAIN_REF:-main}"

if [ "${1:-}" = "--check" ]; then
    git ls-tree -r --name-only "$main_ref" -- "$private_dir" | sed 's/^/left out: /'
    exit 0
fi

# main's tree without private/, built in a throwaway index so the working
# folder and the real index are not touched.
work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT
index="$work/index"
GIT_INDEX_FILE="$index" git read-tree "$main_ref"
GIT_INDEX_FILE="$index" git rm -r -q --cached --ignore-unmatch -- "$private_dir"
tree="$(GIT_INDEX_FILE="$index" git write-tree)"

# Listed to a file first, then searched: `git ls-tree | grep -q` inside an
# `if` would read a git failure, or the SIGPIPE git gets when grep -q stops
# at its first match (pipefail), as "nothing found". grep's status 2 (it
# could not search) refuses too.
git ls-tree -r --name-only "$tree" > "$work/tree-names.txt"
found=0
grep -q "^$private_dir/" "$work/tree-names.txt" || found=$?
case "$found" in
    0) echo "private files are still in the snapshot; refusing" >&2
       exit 1 ;;
    1) ;;
    *) echo "refusing: the search for private files failed (status $found)" >&2
       exit 2 ;;
esac

# The upstream commit main is built on.
base="$(git merge-base "$main_ref" "$upstream_ref")"
parents=()
if prev="$(git rev-parse -q --verify refs/heads/public)"; then
    if [ "$(git rev-parse "$prev^{tree}")" = "$tree" ]; then
        echo "public is up to date ($prev)"
        exit 0
    fi
    parents+=(-p "$prev")
    git merge-base --is-ancestor "$base" "$prev" || parents+=(-p "$base")
else
    parents+=(-p "$base")
fi

commit="$(GIT_AUTHOR_NAME="$public_name" GIT_AUTHOR_EMAIL="$public_email" \
    GIT_COMMITTER_NAME="$public_name" GIT_COMMITTER_EMAIL="$public_email" \
    git commit-tree "$tree" "${parents[@]}" \
    -m "Hearth Office: snapshot of $(git rev-parse --short "$main_ref")" \
    -m "Built on upstream $(git rev-parse --short "$base")." )"

# The check. Its three inputs are written to files first (under set -e a
# failing git stops here, before anything is published), then scanned:
#   files/     the snapshot's files, checked out from the throwaway index
#              (every file read as text, binary ones too: a private word in
#              an image's metadata or a font is published all the same)
#              (checkout-index, not git archive: export-ignore attributes
#              would hide files from an archive that the tree still holds)
#   paths.txt  every path in the tree, folders and submodules included,
#              and each symbolic link with its target
#   commit.txt the new commit's author, committer and message
mkdir "$work/files"
GIT_INDEX_FILE="$index" git checkout-index -a --prefix="$work/files/"
# quotepath off: names outside ASCII are scanned as they are, not as octal.
git -c core.quotepath=off ls-tree -r -t --name-only "$tree" > "$work/paths.txt"
git -c core.quotepath=off ls-tree -r "$tree" \
    | awk -F '\t' '$1 ~ /^120000 / {split($1, m, " "); print m[3] "\t" $2}' > "$work/links.tsv"
while IFS=$'\t' read -r blob path; do
    # An assignment, so a failing cat-file stops the script under set -e.
    target="$(git cat-file blob "$blob")"
    printf '%s -> %s\n' "$path" "$target" >> "$work/paths.txt"
done < "$work/links.tsv"
# No colour codes whatever the user's settings; the scanner reads this
# file as "messages:" (every line is message text), so a message line that
# looks like "diff --git a/X b/X" cannot switch to file X's context and
# borrow its exceptions.
git -c core.quotepath=off log -1 --no-color --format='commit %H%n%an <%ae>%n%cn <%ce>%n%B' "$commit" \
    > "$work/commit.txt"

status=0
python3 -I "$check_dir/public-scan.py" \
    --deny "$check_dir/public-deny.txt" --allow "$check_dir/public-allow.txt" \
    messages:"$work/commit.txt" paths:"$work/paths.txt" tree:"$work/files" || status=$?
case "$status" in
    0) ;;
    1) echo "refusing: the snapshot $commit has the private words listed above; public not moved" >&2
       exit 1 ;;
    *) echo "refusing: the public-copy check failed (status $status); public not moved" >&2
       exit 2 ;;
esac

git update-ref refs/heads/public "$commit"
echo "public -> $commit"
