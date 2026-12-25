#!/bin/bash
# After four minutes, say what every process is waiting for.
sleep 240
echo "=== WATCH $(date -u +%T)"
for p in /proc/[0-9]*; do
  [ -r $p/cmdline ] || continue
  c=$(tr '\0' ' ' < $p/cmdline | cut -c1-160); [ -n "$c" ] || continue
  echo "$(basename $p) ppid=$(awk '/PPid/{print $2}' $p/status) threads=$(ls $p/task | wc -l) $(awk '/^State/{print $2}' $p/status) :: $c"
  case "$c" in *swift-build*|*swift-package*) for t in $p/task/*; do cat $t/wchan 2>/dev/null; echo; done | sort | uniq -c; ls -l $p/fd 2>/dev/null | awk '{print $9,$10,$11}' | tail -25;; esac
done
