# Verification for macOS test build 1.0.3

## A controlled comparison

Use the same Apple Silicon Mac on mains power, with the same macOS version, display scale, audio device and window size. Close other music players. Keep the test window fully visible unless the test itself minimises it. Allow the computer to settle. Avoid simultaneous builds. Use the same compiler and optimisation settings for both versions.

Extract the app and source ZIP files next to one another. In Terminal change to the extracted source directory. The test script also recognises the application under Applications. Set IYTM_APP to its absolute path if it is elsewhere.

```sh
bash macos/Measure.command verify
bash macos/Measure.command idle mini list play
```

The first command runs a separate smoke test lasting about 23 seconds with no external music. It exercises a synthetic queue, title publication, an injected native play and pause command, a seek while paused, lyric selection, resuming, minimising, releasing the surface after five seconds, restoring and advancing. A real headset and keyboard still require a separate physical check.

The second command runs four cases. Each opens a fresh process with temporary settings, a generated library, no search requests and no network audio or cover loader. An explicit test environment is required. The raw logs, CSV and summaries are kept in a new temporary directory whose name is printed.

1. Idle shows Settings with no focused input.
2. Mini shows the same view and automatically minimises the window.
3. List shows 90 generated tracks with artwork, without playback.
4. Play uses the same list and the real WebM, Opus and Audio Queue path. A quiet local 440 Hz stereo fixture replaces the music service. Each synthetic track refers to the same file so this isolates playback and excludes real download overhead and separate compressed files.

Run each case three times per version in alternating order. Each process takes 72 samples at five second intervals. Discard the first 12 samples and retain the five minute interval. Report the median of three runs. The process CPU metric is the sum of user and system CPU time divided by elapsed monotonic time, expressed as a percentage of one core. The memory metric is the median of Darwin physical footprint samples in decimal MB. RSS and lifetime peak are separate. A recording counts a traversal of the drawing tree and does not imply a presentation. An interrupted run, unexpected window visibility or stalled playback invalidates the result. Keep samples of the app separate from the system WindowServer.

The goals are below 0.5% idle, below 2% in steady playback and roughly 50 MB physical footprint. Windows private working set is a different measurement. No macOS performance result has been inferred from Linux.

### Optional 1.0.2 comparison

The original release lacks the fixture driver. With iyi 0.22.0 and Apple Command Line Tools installed, pass a path to the extracted original source directory. The script copies it to temporary storage, adds only the local benchmark wiring, gives the comparison a separate identity, builds and signs it, then runs the same measurements. The original source, app and user data remain separate.

```sh
bash macos/Baseline.command /path/to/iytm_Mac_Source idle mini list play
```

Reuse the printed temporary app path as IYTM_APP for subsequent baseline runs. Do not point the benchmark at a production installation. The script checks the bundle identity before launch.

### Additional checks

```sh
bash macos/Check.command offline
bash macos/Tests.command offline
bash macos/Tests.command audio
bash dev/RangeSimulation.sh
```

Check.command renders the twelve synthetic views into a fresh temporary directory. The developer tests require iyi. The audio suite uses local tones. Run the range simulation in isolation. The older live and radio modes access external services and are excluded from this protocol.

## Source test record

The baseline source archive SHA256 was `11fcff7cde7afd971323c3315bce27591acbc26f4424f4f7f3902f6a69cae4b0`. It was extracted separately and a fresh copy was used for each build. Both revisions used iyi 0.22.0 with the vendored Kilim dependency, LLVM 19, macOS 14.5 framework interfaces and a 14.4 deployment target. A source comparison confirmed the baseline files were unchanged.

1. The baseline passed the ARM64 compiler check, nine offline tests and nine simulated audio tests. Its locally rebuilt signed bundle was 3,241,235 bytes. The earlier physical sample was about 6% CPU and 110.7 MB physical footprint with 90 tracks open. Its playback state was uncontrolled. Do not use that sample to claim an improvement.
2. The event changes passed ARM64 compiler checks. The Kilim timer model counted 960 scheduled callbacks in 60 seconds for the old three timers. A single adaptive clock gives 60 when idle, 120 during hidden playback and 240 during visible playback. Media events, caret blink, tests, transitions, engine feeds and other activity are separate.
3. The rendering changes passed the damage test. For two distant colour changes with twelve intervening rows, raw damage fell from 824,550 to 5,720 square points before padding. The test also covers unchanged frames, row removal and discard. A 1240 by 780 point window at scale two has a 15,475,200 byte bitmap. Actual memory reclamation on minimising is unmeasured.
4. Five baseline JPEG fixtures at seven sizes yielded 35 byte identical image comparisons. The deliberately unsupported progressive file remained rejected. The disk pruning, memory eviction and rounded corner checks passed. The managed cut budget remains 8 MB and visible items can exceed it. Native images have separate 8 MB and 2 MB budgets. These estimates exclude temporary images, row alignment, playback metadata, text and system graphics memory.
5. The activity test checked timed and plain lyrics, pause, a backwards seek, fixed geometry invalidation and changed marks in 90 rows. The late reply check covered a 90 entry queue, repeat, duplicates, a pending fade and no current track. The range simulation reassembled 12 parts totalling 12,345,678 bytes after a synthetic refusal and retry. No remote audio was used.
6. The same nine offline tests passed for the candidate. They cover disk errors, locking, library round trips, backup, WebM, CELT, resolver handling, JPEG and cover eviction. The long local benchmark fixture demultiplexed as 19,001 stereo CELT packets at 48 kHz. The verification app and the baseline with the test harness both passed ARM64 compiler checks.

On Linux, `bash dev/simulation/Run.sh` runs a disposable copy with a small C simulation of the Audio Queue API. It checks buffer bounds, finite samples and completion callbacks. The simulator is excluded from the application. The suite covers tone, gapless playback and crossfade, loudness, network recovery, lost and moved devices, invalid format, delayed availability and a stalled driver. The baseline transition run took 9,153 ms sequentially and 7,142 ms with overlap. The first candidate run under concurrent load took 9,112 and 8,022 ms and failed its wall clock threshold. The two simulated overlaps were 973 and 980 ms and 768,360 frames completed, as in the baseline. Three isolated repeats passed with savings of 1,918, 2,054 and 2,045 ms. A further full simulation suite passed, with 9,048 ms sequential and 7,028 ms overlapping, saving 2,020 ms. The cause of the first timing miss remains unconfirmed. Check transitions again on physical hardware.

The long fixture was generated locally with FFmpeg using a 380 second sine source, a 0.025 volume filter and low delay Opus at 128 kbit/s. Its SHA256 is `573e7d1e2345120811b3308546b76e09ab385f718e38b19df4ee7ecf25c2ab32`.

The signed 1.0.3 application contains 3,257,832 bytes, an increase of 16,597 bytes over the baseline rebuilt with the same tools. The application has the same dynamic library list. Its 773 code pages, three metadata slots and four sealed resources passed independent verification.

The independent Linux verifier in macos/VerifyBundle.py checks the SHA256 code pages, three special slots and all resource seals. rcodesign signs the bundle. Its standalone verify command expects a CMS object even for an ad hoc signature. Native Apple verification remains necessary. Measure.command runs codesign in strict mode on the Mac. This build has no Developer ID or Apple notarisation.

## Physical Mac smoke test and initial measurements (25 December 2026)

On an Apple Silicon Mac, the independent preview passed all nine native smoke-test steps (`bash macos/Measure.command verify`), using only the local synthetic 440 Hz test fixture and isolated temporary data.

The visible home screen showed 0.0% CPU in six five-second samples and approximately 89 MB in the process memory column. That column was not the footprint metric used in the playback benchmark.

The six-minute playback run did not satisfy the visibility constraint throughout: the window became hidden during the last nine samples. The entire run is therefore invalid as a controlled comparison. The separately inspected segments were:

| Segment | Valid samples | Mean CPU (% of one core) | Median physical footprint |
| --- | ---: | ---: | ---: |
| Visible playback, after warm-up | 51 | 7.85% | 140.45 MB |
| Hidden playback | 9 | 4.71% | 98.77 MB |

Playback position advanced throughout the hidden segment. These are preliminary observations, not a matched A/B benchmark, and they do not establish an improvement over 1.0.2 or over any other macOS port. The 2% playback CPU and approximately 50 MB footprint goals have not been reached. Hardware controls, output changes, full-screen behaviour and a second display remain to be checked.

## Manual acceptance on a Mac

1. Use the local fixture queue. Drag a track and switch between gapless playback and a short crossfade. Seek while playing and while paused.
2. Switch between speakers and headphones. Confirm audio continues and elapsed time stays close to the audible position.
3. Check artwork, play, pause, next, previous and scrubbing in Control Centre. Try keyboard and headset controls while another application is active.
4. Switch language, appearance and display scale. Use a second display if available. Check the island after minimising, changing Spaces, entering fullscreen and moving the pointer over the controls.
5. Save a test playlist, export it, make a backup, restore it, then close and reopen. Verify the queue, likes, volume and history. Use a test library before trying a replace operation.
