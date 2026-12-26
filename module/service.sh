#!/system/bin/sh
# EvolutionX 11.8 records through audio.primary.cepheus.so, while
# sound_trigger.primary.msmnile.so registers its sessions in
# audio.primary.msmnile.so. Bind both names to one file so the linker loads a
# single library. Runs after boot only, so it cannot block startup.
MODDIR=${0%/*}
LOG=$MODDIR/fix.log
D=/vendor/lib/hw
SRC=$D/audio.primary.cepheus.so
DST=$D/audio.primary.msmnile.so
XML=/vendor/etc/sound_trigger_mixer_paths_wcd9340.xml
MYXML=$MODDIR/mixer.xml

until [ "$(getprop sys.boot_completed)" = 1 ]; do sleep 2; done
sleep 5
{
  date
  if [ ! -f "$SRC" ] || [ ! -f "$DST" ]; then
    echo "library missing, nothing changed"; exit 0
  fi
  if [ "$(stat -c %i "$SRC")" = "$(stat -c %i "$DST")" ]; then
    echo "already unified"; exit 0
  fi
  # the audio HAL does not see the overlay copy of this file, so bind it too
  if ! cmp -s "$MYXML" "$XML"; then
    chcon u:object_r:vendor_configs_file:s0 "$MYXML"
    mount --bind "$MYXML" "$XML" || echo "mic config not mounted"
  fi
  mount --bind "$SRC" "$DST" || { echo "mount failed"; exit 0; }
  # never cut a call: the restart waits until the phone is idle
  while dumpsys telephony.registry | grep -qE 'mCallState=[12]'; do sleep 5; done
  setprop ctl.restart vendor.audio-hal
  sleep 5
  P=$(pidof android.hardware.audio.service)
  if [ -z "$P" ]; then
    echo "audio HAL did not start, reverting"
    umount "$DST"; setprop ctl.restart vendor.audio-hal
  else
    echo "ok, audio HAL pid $P"
  fi
} > "$LOG" 2>&1
