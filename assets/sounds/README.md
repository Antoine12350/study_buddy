# Audio Files for Study Buddy

This directory should contain audio files for timer notifications.

## Required Files:

1. **alarm.wav** - Main alarm/notification sound when a focus session completes
   - Recommended: A pleasant beep or chime sound
   - Format: WAV audio file
   - Duration: 1-3 seconds
   - Volume: Medium to high

2. **beep.wav** - Fallback notification sound if alarm.wav is missing
   - Recommended: A simple beep tone
   - Format: WAV audio file
   - Duration: 0.5-1 second
   - Volume: High

## How to Add Audio Files:

1. Source royalty-free audio from:
   - Mixkit (https://mixkit.co/free-sound-effects/notification/)
   - FreeSound (https://freesound.org/)
   - Pixabay (https://pixabay.com/sound-effects/)

2. Place the .wav files in this directory

3. The app will automatically play these sounds when:
   - A focus/study session timer completes
   - The user is notified of session completion

## Fallback Behavior:

If audio files are missing, the app will:
1. Try to play `sounds/alarm.wav`
2. Fallback to `sounds/beep.wav` if alarm.wav fails
3. Continue without sound if both files are missing (graceful degradation)

The focus session will still complete successfully even if audio is unavailable.
