# rewind

a youtube music client for jailbroken ios 5 to 16, one deb. formerly tunetube.

> [!NOTE]
> not affiliated with google or youtube.

## devices

- ios 5-6: armv7
- ios 7-10: armv7, arm64
- ios 11-16: arm64

## features

- home shelves, quick picks, search, moods and genres
- library, history, playlists and offline downloads
- queue, timed lyrics, related tracks and playback controls
- google device sign-in, liked music and account playlists
- material design 3 and skeuomorphic themes
- russian and english

## account

- tap the profile button, scan the qr code or enter the code at `google.com/device`
- the bundled login reads the selected profile, liked music and playlists
- creating youtube playlists needs your own oauth setup in settings
- signed-out playlists stay local
- public playlists and albums open without signing in; the download button saves their loaded tracks as a separate offline playlist
- downloads made before offline playlists were added remain available as individual tracks
- device sign-in uses alternate google oauth hosts after dns or tls connection failures

## install

```bash
scp build/Rewind-v*.deb root@<device-ip>:/var/mobile/
ssh root@<device-ip> dpkg -i /var/mobile/Rewind-v*.deb
```

remove: `dpkg -r com.sqmrak.rewind`.

the deb replaces tunetube and migrates its saved library and settings.
ipa installs cannot read the old app's sandbox.

## paths

- rootful app: `/Applications/Rewind.app`
- rootless app: `/var/jb/Applications/Rewind.app`
- account: `~/Library/Rewind/account.plist`, mode 0600
- downloads: `~/Documents/RewindDownloads`
- debug log: `~/Library/Rewind/debug.log`

## build

```bash
make -C tests test
make deb
```

built with meow by sqmrak, https://github.com/sqmrak/meow. `make deb` writes `build/Rewind-v<version>.deb`.
set `REWIND_SDK_V7` to the ios 6.1 sdk; `REWIND_TC` and `REWIND_SDK_V64` override paths discovered by meow. `MEOW` selects the meow executable.
`make fat` builds the app, `make ipa` builds an ipa.
`art/render_app_icon.py` redraws the home screen icons (numpy, scipy, pillow).

text with emoji, symbols or scripts the system lacks is set with CoreText (`app/rewind_text.m`): characters that no system font has come from the fallback fonts in `app/fonts`, and
every emoji is drawn from `emoji.pack` when the bundle has one. the pack holds apple's artwork and is not licensed for redistribution, so it is not in the repository: a build
for your own device names it with `REWIND_EMOJI_PACK=/path/to/emoji.pack`, and that deb must not be published. without it the text uses the system's emoji.
the pack is indexed by `core/rewind_emoji_data.c`, so both come from the same run of the generator that wrote them.

offline download checks: [tests/download_probe.md](tests/download_probe.md).

## license

[gpl v2](LICENSE). roboto and material symbols: apache 2.0 (`app/fonts/`, `art/`).
