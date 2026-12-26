# Hey Google fix for Xiaomi Mi 9 (cepheus) on EvolutionX 11.8

🇻🇳 [Đọc bằng tiếng Việt](README.vi.md)

A KernelSU module that makes "Hey Google" / "Ok Google" work at normal distance on the Mi 9 running EvolutionX 11.8 (Android 16).

**Download:** [cepheus_hey_google_fix_v2.zip](cepheus_hey_google_fix_v2.zip)

SHA-256: `643768e6f697f45d265efbefd8b1cfaefbe41444fa24dd7237ddad23b33326b8`

## Symptom

"Hey Google" is switched on and your voice is enrolled, but the phone ignores you or only reacts when you speak right next to the microphone.

## Tested on

| | |
|---|---|
| Phone | Xiaomi Mi 9 (`cepheus`) |
| ROM | EvolutionX 11.8, Android 16 |
| Root | KernelSU-Next v1.0.5 with `meta-overlayfs` |

This is the only setup it has been tested on. Magisk, other ROMs and other phones are untested. **Do not install it on a different phone.**

## Install

1. If you use an older version of this module, just install over it. It has the same ID, so it gets replaced.
2. Open your KernelSU manager → Modules → Install, and pick the zip. Do not flash it in recovery.
3. Reboot.
4. **Unlock the phone once.** Google cannot load your voice model before the first unlock.
5. Wait about 15 seconds, then say "Hey Google".

If it still ignores you, check that "Hey Google" is on in the Google app settings, and enroll your voice again.

## What was wrong

The microphone was fine. Detection has two stages:

1. A low-power DSP listens for the phrase.
2. The DSP hands the captured audio to the Google app, which checks the phrase again and compares the voice with yours.

This ROM ships two audio HAL libraries, and both get loaded:

- `audio.primary.cepheus.so` does the recording.
- `audio.primary.msmnile.so` is where `sound_trigger.primary.msmnile.so` registers its capture sessions.

When Google asked for the captured audio, the recording library did not know about that session, so it opened the normal microphone instead. By then the phrase was already over. Google never heard it and rejected the call after a 3 second timeout.

In short: the DSP heard you, but Google received the wrong audio.

## What the module does

After Android has finished booting, `service.sh`:

1. Bind-mounts `audio.primary.cepheus.so` over `audio.primary.msmnile.so`, so both names load as one library and share the same sessions.
2. Bind-mounts a modified `sound_trigger_mixer_paths_wcd9340.xml`. It moves the handset listening mic from `ADC1` to `ADC3`, and corrects the echo reference path (`QUAT_MI2S_RX`, two channels).
3. Waits for any phone call to end, then restarts the audio service once. Audio may cut out for a few seconds after boot.

No partition is modified; the mounts disappear on reboot. The script runs only after boot completes, so it should not cause a bootloop. If either library is missing, it changes nothing. If the audio service does not come back, it undoes the library mount.

## Results

Test calls were played from a laptop with a synthetic voice, and the phone logs were read.

| | Before | After |
|---|---|---|
| Google receives the audio and recognises the phrase | No | Yes |
| DSP triggers on repeated calls | 4 of 4 (laptop volume 100) | 12 of 12 (laptop volume 40) |

After a reboot, 3 of 4 calls triggered. Very quiet playback was sometimes missed. The synthetic voice was correctly rejected because it did not match the enrolled voice. The phone's owner then confirmed it works at 50 cm and 2 m.

## Check that it works

In a root shell (`adb shell`, then `su`):

```sh
cat /data/adb/modules/cepheus_hey_google_fix/fix.log
```

| Log says | Meaning |
|---|---|
| `ok, audio HAL pid ...` | The fix is active |
| `already unified` | The libraries were already one file, nothing to do |
| `library missing, nothing changed` | Your ROM does not have this layout, so the module does not apply |
| `mic config not mounted` | The mic change failed; the library fix can still be active |
| `mount failed` | The library fix could not be applied |
| `audio HAL did not start, reverting` | The library mount was undone. Remove the module |

You can also say "Hey Google" and look for this line, which was missing before the fix:

```sh
logcat -d | grep "is sound trigger"
```

## Uninstall

Remove the module in your KernelSU manager and reboot.

After a ROM update, disable the module first and test "Hey Google" without it. A newer ROM may not need it.

## Reporting a problem

Open an issue with your ROM version, root solution and version, the content of `fix.log`, and the output of:

```sh
ls -li /vendor/lib/hw/audio.primary.* /vendor/lib/hw/sound_trigger.primary.*
```

## Files

- `cepheus_hey_google_fix_v2.zip`: the module to install
- `module/`: the same files unpacked, for reading

Use at your own risk, and keep a backup of your data.
