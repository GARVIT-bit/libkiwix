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
for i in $(seq 60); do
  w=$(adb shell "touch /storage/$SD/Download/w && rm /storage/$SD/Download/w && echo WRITABLE" 2>&1 | tr -d '\r')
  echo "card check $i: $w"
  [ "$w" = WRITABLE ] && break; sleep 2
done
rc=0
PROBES="probe-x86_64 probe-i686"
adb shell getprop ro.product.cpu.abilist | grep -q ',x86' || { PROBES=probe-x86_64; echo "64-bit only image"; }
for p in $PROBES; do
  # run <dir> <expected>; the exit code is echoed as old adb versions lose it
  run() {
    out=$(adb shell "/data/local/tmp/$p $1 $2" 2>&1 | tr -d '\r'); echo "$out"
    case "$out" in *"PASS "*) ;; *) rc=1;; esac
  }
  run /storage/$SD/Download false
  run /sdcard/Download true
  run /data/local/tmp/work true
done
for d in /storage/$SD/Download /sdcard/Download /data/local/tmp/work; do echo "--- left in $d"; adb shell ls -lA $d; done
exit $rc
