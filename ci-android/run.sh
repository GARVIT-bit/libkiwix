#!/bin/bash
adb shell 'getprop ro.build.version.release; uname -r; id'
for i in $(seq 30); do
  SD=$(adb shell ls /storage | tr -d '\r' | grep -E '^[0-9A-F]{4}-[0-9A-F]{4}$' | head -1)
  [ -n "$SD" ] && break; sleep 2
done
adb shell sm list-volumes all
adb shell mount | grep -E "vfat|/storage|/data " 
[ -n "$SD" ] || { echo "FAIL: no SD card volume"; exit 1; }
adb push probe-x86_64 probe-i686 /data/local/tmp/
adb shell chmod 755 /data/local/tmp/probe-x86_64 /data/local/tmp/probe-i686
adb shell mkdir -p /storage/$SD/Download /data/local/tmp/work
rc=0
for p in probe-x86_64 probe-i686; do
  # run <dir> <expected>; the exit code is echoed as old adb versions lose it
  run() {
    out=$(adb shell "/data/local/tmp/$p $1 $2" 2>&1 | tr -d '\r'); echo "$out"
    case "$out" in PASS*) ;; *) rc=1;; esac
  }
  run /storage/$SD/Download false
  run /sdcard/Download true
  run /data/local/tmp/work true
done
echo "--- left on the card"; adb shell ls -lA /storage/$SD/Download
exit $rc
