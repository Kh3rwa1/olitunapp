# What is open, and what is not yet

The **source code** of Olitun is open source under the
[Apache License 2.0](LICENSE). You may use, study, change and share it, also
commercially, as long as you keep the licence and [NOTICE](NOTICE).

Some files in this repository are not covered by that licence. They are listed
here so that nobody has to guess.

| Files | Licence | Why |
| --- | --- | --- |
| All source code, build scripts, tests and technical documentation | Apache-2.0 | |
| `assets/fonts/OlChiki.ttf` (Noto Sans Ol Chiki), `assets/fonts/Inter-Variable.ttf` | [SIL OFL 1.1](assets/fonts/OFL.txt) | Made by others |
| The 27 Olitun fonts in `web/fonts/files/`, also inside the two ZIP files there | [SIL OFL 1.1](web/fonts/LICENSE.txt) | The usual open licence for fonts. Designed by Jayanta Mandi and Dulor Kisku |
| The poster designs in `web/fonts/posters.js` | All rights reserved for now. Pictures you save with your own words are yours to use. | The designers have agreed to open the fonts, not yet the posters |
| The `@canva` packages used by `tools/canva-app` (not stored here) | [Canva's licence](tools/canva-app/LICENSE.md) | Made by Canva. Only for apps that run in Canva |
| Lesson content: `assets/seed/` and the copies in `cloudflare/backend/seed.sql` and `seed.js`, lesson audio and video | All rights reserved for now | The rights of every writer and speaker must be confirmed first |
| Bakhed texts, recordings and pictures (`assets/seed/rhymes.json`, `assets/images/bakhed/`) | All rights reserved | Ceremonial knowledge of the Santal community. It should not be opened without the community's agreement. |
| Avatar and interface animations in `assets/animations/` | Their own free licences from IconScout and LottieFiles | Made by others. Sources: [`tool/iconscout-avatar-import.tsv`](tool/iconscout-avatar-import.tsv) |
| `assets/icons/google_logo.svg` | Google's brand terms | Trademark |
| The Olitun name, logo, app icon and mascot | Not licensed | Section 6 of the Apache License does not grant trademark rights |
| Other pictures, sounds and videos in `assets/` | All rights reserved for now | Origin still to be confirmed |

## Making your own version

Replace the Olitun name, logo, icon and mascot, and the files above that you
may not reuse. The code runs with your own lesson content and with any Ol Chiki
font, for example the bundled Noto Sans Ol Chiki.

## Contributions

By opening a pull request you agree that your contribution is licensed under
the Apache License 2.0 (section 5 of the licence). Only contribute work that is
yours to give.
