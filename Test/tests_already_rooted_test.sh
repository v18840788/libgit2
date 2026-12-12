#!/bin/bash
set -eu

repo_root="$(cd "$(dirname "$0")/.." && pwd)"
tmpdir="$(mktemp -d)"
trap 'rm -rf "$tmpdir"' EXIT

mkdir "$tmpdir/bin"
cat > "$tmpdir/bin/adb" <<'EOF'
#!/bin/sh
printf '%s\n' "$*" >> "$ADB_CALL_LOG"
if [ "$1" = "shell" ] && [ "$2" = "su" ]; then
    printf 'uid=0(root) gid=0(root)\n'
fi
EOF
chmod +x "$tmpdir/bin/adb"

if PATH="$tmpdir/bin:$PATH" ADB_CALL_LOG="$tmpdir/adb-calls" \
    "$repo_root/run_to_root_your_droid3.sh" > "$tmpdir/output" 2>&1; then
    status=0
else
    status=$?
fi

if [ "$status" -eq 0 ]; then
    echo "Expected the script to exit when the device is already rooted." >&2
    exit 1
fi
if ! grep -q "already rooted" "$tmpdir/output"; then
    echo "Expected the already-rooted message." >&2
    cat "$tmpdir/output" >&2
    exit 1
fi

printf 'kill-server\nshell su -c id\n' > "$tmpdir/expected-calls"
if ! cmp -s "$tmpdir/expected-calls" "$tmpdir/adb-calls"; then
    echo "Expected the script to stop before starting the rooting sequence." >&2
    cat "$tmpdir/adb-calls" >&2
    exit 1
fi