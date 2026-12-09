<p align="center">
  <img src="design/ziyou/png/app-icon-256.png" alt="Zyo" width="128">
</p>

<h1 align="center">字游 Zyo</h1>

<p align="center">
  A macOS Chinese input method that translates as you type — fully offline, powered by Apple Translation.
</p>

<p align="center">
  <a href="README.md">中文</a> · English<br>
  <a href="https://github.com/owenuone/Zyo/releases/latest">Download</a> ·
  <a href="#usage">Usage</a>
</p>

As you type pinyin, the candidate window shows two rows: the first is the list of Chinese candidates, the second is a **live translation of the highlighted candidate**. Pick a candidate to type Chinese; pick the translation to type the foreign language instead.

<p align="center">
  <img src="docs/images/demo.gif" alt="Demo: typing pinyin produces English; after a single Shift press, typing English produces Chinese" width="640">
</p>

<p align="center">
  <img src="docs/images/candidates-light.png" alt="Choosing a candidate" width="440">
  <img src="docs/images/translation-dark.png" alt="Choosing the translation" width="440">
</p>

## Features

- **Two-row candidate window**: only the highlighted candidate is translated; move the highlight and the translation follows
- **Fully offline**: translation uses Apple Translation built into macOS, so nothing you type leaves your Mac
- **Pinyin / Shuangpin / Wubi**: built on [librime](https://github.com/rime/librime) and [rime-ice](https://github.com/iDvel/rime-ice). Supports full pinyin (with abbreviations, e.g. `nh` → 你好), Xiaohe / Microsoft / Ziranma shuangpin, and Wubi 86, Wubi 98 and Wubi New Century (`z` for pinyin lookup)
- **Sentence mode**: selected words are collected into a sentence that is translated and committed as a whole (can be turned off in Settings)
- **Both directions**: a single press of Shift switches between Chinese → foreign language and foreign language → Chinese
- **18 languages**: English, German, French, Spanish, Italian, Portuguese, Dutch, Polish, Turkish, Indonesian, Vietnamese (both directions); Japanese, Korean, Russian, Ukrainian, Arabic, Thai, Hindi (Chinese → foreign language only)
- **Caps Lock switching**: like the system input methods, a short press of Caps Lock switches between Zyo and ABC
- **Automatic dictionary updates**: the rime-ice dictionary is updated daily in the background
- Works with keyboard and mouse; adapts to light and dark appearance

## Installation

Requires **Apple Silicon** and **macOS 26** or later. The installer and the settings window are currently in Chinese only; the button names are given below.

1. Download `Zyo-<version>.zip` from [Releases](https://github.com/owenuone/Zyo/releases/latest) and unzip it
2. Open **安装字游** (Install Zyo), click **立即安装** (Install Now) and enter your administrator password. Zyo is installed to `/Library/Input Methods`
   - The installer is not notarized by Apple, so the first launch says it was not opened. Click **Done** (not Move to Trash). Then go to **System Settings → Privacy & Security**, click **Open Anyway** under Security, click **Open Anyway** again in the dialog and confirm with your password (clicking Install Now asks for the password once more; this is expected)

     <img src="docs/images/gatekeeper-open-anyway.png" alt="The Open Anyway button in Privacy &amp; Security (Chinese system shown)" width="465">

3. **Enable the input method**: during installation System Settings asks *Allow "安装字游" to enable "Zyo"?* — click **Allow**. You can start typing right away, no logout needed
   - If you clicked Don't Allow or skipped this step: log out and back in, then add it manually in System Settings → Keyboard → Input Sources → Edit → `+` → Chinese, Simplified → **Zyo**
4. **Download the offline language packs**: input menu icon in the menu bar → 设置… (Settings…) → 翻译语言 (Translation language), then click 下载 (Download)

Installation compiles the dictionaries, which takes about 10 seconds. To uninstall, open 安装字游 again and click 直接卸载 (Uninstall).

> **Please turn on** "Use the Caps Lock key to switch to and from ABC" in System Settings → Keyboard → Input Sources → Edit. Caps Lock switching relies on this system option. Holding Caps Lock turns on caps lock, during which macOS always uses ABC; a short press turns it off and brings you back to Zyo.

## Usage

| Key | Action |
|------|------|
| `1`–`6` / `Space` | Choose a candidate (with sentence mode on, it is added to the sentence; press `Space` again to commit once the pinyin is done) |
| `←` / `→` | Move the highlight; the translation updates |
| `-` / `=` | Previous / next page |
| `↓` / `Tab` | Select the translation row, then `Space` / `Enter` commits the translation |
| `↑` | Go back from the translation row to the candidate row |
| `Enter` | Commit the current sentence and the highlighted candidate |
| `Backspace` | Delete one letter; once the pinyin is done, delete the last character of the sentence |
| `Esc` | Cancel input on the candidate row; go back to the candidate row from the translation row |
| Single `Shift` | Switch direction (Chinese → foreign language ⇄ foreign language → Chinese) |
| `Caps Lock` | Short press switches between Zyo and ABC (requires the system option above); while typing, the raw letters are committed first |

You can also click a candidate or the translation row to commit it.

The input scheme, sentence mode and foreign language are chosen in **input menu icon → 设置… (Settings…)**.

## Known limitations

- In the foreign language → Chinese direction only ASCII letters can be typed; accented characters (é, ü, ñ) and Vietnamese tone marks are not available
- For non-Latin languages such as Japanese, Korean and Russian, the foreign language → Chinese direction falls back to English → Chinese
- Apple packages translation models by language group, so switching to a language in another group may require downloading Chinese again
- macOS disables third-party input methods in password fields

## Privacy

All translation happens on your Mac. The only network access is a daily download of the rime-ice dictionary from GitHub; nothing you type is ever sent.

## Feedback

For questions and ideas, use [Discussions](https://github.com/owenuone/Zyo/discussions). To report a bug, open an [issue](https://github.com/owenuone/Zyo/issues/new/choose).

## Acknowledgements

- [librime](https://github.com/rime/librime): the Rime input method engine (BSD-3-Clause)
- [rime-ice](https://github.com/iDvel/rime-ice): dictionary and input schemes (GPL-3.0)
- [rime-wubi86-jidian](https://github.com/KyleBing/rime-wubi86-jidian): Wubi 86 scheme and dictionary (Apache-2.0)
- [rime-wubi98](https://github.com/lotem/rime-wubi98): Wubi 98 scheme and dictionary (GPLv3)
- [wubi06_rime](https://github.com/byujiang/wubi06_rime): Wubi New Century dictionary (GPL-3.0)
- Apple Translation: offline translation

## License

Zyo's own code is licensed under [MIT](LICENSE).

**Name and brand assets excepted**: the names "字游" and "Zyo", and the app icon, menu bar icon, mascot and expressions (`design/`, `Resources/AppIcon.icns`, `Resources/icon.tiff`) are all rights reserved and not covered by the MIT license. You may use them when introducing, reviewing or linking to this project, and you may redistribute the official release packages unmodified. Forks and derivative projects should use a different name and icon so users don't mistake them for official Zyo releases.

Bundled third-party components keep their own licenses: the rime-ice, Wubi 98 and Wubi New Century schemes and dictionaries are GPL-3.0, rime-wubi86-jidian is Apache-2.0, and librime and its plugins are BSD-3-Clause. The dictionaries are data files read by librime at runtime and are not linked with Zyo's code. See [THIRD_PARTY_LICENSES.md](THIRD_PARTY_LICENSES.md) for the full list and copyright notices.
