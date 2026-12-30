# phone.sh - drives the app on a connected phone or the emulator (adb): source it.
#   shot NAME   the screen -> logs/android/shots/NAME.png      log NAME   a program's log (launcher, retro8 ...)
export MSYS_NO_PATHCONV=1
ADB=${ADB:-/c/Android/sdk/platform-tools/adb.exe}
APP=${APP:-org.llamasoftmuseum}   # (the test copy: org.llamasoftmuseum.test)
DATA=/sdcard/Android/data/$APP/files
shot() { mkdir -p logs/android/shots; "$ADB" exec-out screencap -p > "logs/android/shots/$1.png"; }
tap() { "$ADB" shell input tap "$1" "$2"; }
key() { "$ADB" shell input keyevent "$1"; }
log() { "$ADB" shell "cat $DATA/userdata/logs/$1*.log"; }
crashes() { "$ADB" logcat -d -b crash | tail -40; }
fresh() { "$ADB" shell am force-stop $APP; "$ADB" logcat -c; "$ADB" shell am start -n $APP/org.llamasoftmuseum.SetupActivity > /dev/null; }
