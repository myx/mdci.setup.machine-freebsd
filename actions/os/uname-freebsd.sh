#!/usr/bin/env bash

KEYWORD="$1"

if [ -z "${KEYWORD}" ]; then
    KEYWORD="freebsd"
fi

echo
{
cat - <<- 'EOF'
echo -n "$(freebsd-version -r | sed 's/-p[0-9]*$//') "
echo -n "$(freebsd-version -r | sed -E -e "s/.*-p([0-9]+)$/p\1/" -e 't' -e 's/.*/p0/') "
echo -n "$(sysctl -a | grep -q "machdep.bootmethod" && sysctl -n machdep.bootmethod || echo UEFI) "
echo -n "$(gpart show | head -n1 | awk "{print \$5;}") "
echo -n "$(gpart show | grep -q freebsd-zfs && echo "ZFS" || echo "UFS") "
echo -n "$(uname -m)"
echo
EOF
} | ExecuteParallel.fn.sh --select-merged-keywords freebsd --filter-merged-keywords "${KEYWORD}" --no-sleep --ssh-user root --execute-stdin bash 2>&1 | tr -d '\r' | grep -E '^[a-z]+' | awk 'NF >= 3 { gsub(/:/, "", $1); n = split($1, a, "."); rev = ""; for(i=n-1; i>0; i--) rev = rev "." a[i]; print rev "\t" $0; }' | sort | sed 's/^[^\t]*\t//' | column -t | awk '
BEGIN {
    for (i = 0; i < 256; i++) ord[sprintf("%c", i)] = i;
}

function get_color(val) {
    hash = 5381;
    len = length(val);
    for (j = 1; j <= len; j++) {
        hash = ((hash * 33) + ord[substr(val, j, 1)]) % 2147483647;
    }
    return 17 + (hash % 213);
}

{
    # 1. Print first column
    printf "%s", $1;
    tail = substr($0, length($1) + 1);

    # 2. Loop through and color all remaining columns
    for (i = 2; i <= NF; i++) {
        # Find whitespace leading to the current field
        match(tail, /[ \t]+/);
        spaces = substr(tail, RSTART, RLENGTH);

        # Print the spacing and the bold, colored field
        c = get_color($i);
        printf "%s\033[1;38;5;%dm%s\033[0m", spaces, c, $i;

        # Advance the tail pointer past the current spaces and field
        tail = substr(tail, RSTART + RLENGTH + length($i));
    }

    # 3. Print trailing spaces or final newline
    print tail;
}'
echo