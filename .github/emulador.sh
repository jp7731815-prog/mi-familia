#!/bin/bash
# Instala y abre la app en un Android simulado
mkdir -p salida
prueba(){
  adb install -r "$1"
  # Reintenta: en un emulador nuevo se actualizan los servicios de Google y Android cierra las apps que los usan
  for n in 1 2 3 4; do
    adb logcat -c
    adb shell am start -W -n "$2/mx.misapps.MainActivity" > "salida/$3.txt" 2>&1
    sleep 15
    adb exec-out screencap -p > "salida/$3.png"
    adb logcat -d | grep -E "AndroidRuntime|FATAL|Fatal signal|chromium|$2" | tail -80 >> "salida/$3.txt"
    if grep -qE "FATAL EXCEPTION|Fatal signal|Uncaught" "salida/$3.txt"; then break; fi
    if adb shell pidof "$2"; then return; fi
  done
  cat "salida/$3.txt"; mal=1
}
prueba apk/MiFamilia.apk mx.mifamilia.app app
# ¿Llega un mensaje de Mi Familia con la app cerrada? Se conecta a la copia de Firebase de esta computadora
adb root; sleep 5; adb wait-for-device
adb shell pm grant mx.mifamilia.app android.permission.POST_NOTIFICATIONS
CONF=$(node .github/chat-aviso.mjs preparar) || mal=1
adb shell am force-stop mx.mifamilia.app
adb shell "am start-foreground-service -n mx.mifamilia.app/mx.misapps.Chat --es conf '$CONF'" > salida/chat-aviso.txt 2>&1
sleep 15; node .github/chat-aviso.mjs mandar "Ya voy para la casa" >> salida/chat-aviso.txt 2>&1; sleep 8
adb shell dumpsys notification --noredact | grep -E "android.(title|text)=" >> salida/chat-aviso.txt
adb logcat -d | grep -E "FATAL|AndroidRuntime|mifamilia|MiFamilia" | tail -40 >> salida/chat-aviso.txt
adb shell cmd statusbar expand-notifications; sleep 3; adb exec-out screencap -p > salida/chat-aviso.png; adb shell cmd statusbar collapse
grep -q "Ya voy para la casa" salida/chat-aviso.txt || mal=1

exit ${mal:-0}
