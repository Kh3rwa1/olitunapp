<p align="center">
  <img src="assets/icons/olitun_logo.png" width="120" alt="Olitun logo"/>
</p>

<h1 align="center">Olitun</h1>

<p align="center">
  <b>Learn to read and write Santali in its own script, Ol Chiki.</b><br/>
  Works offline. Explained in English, Hindi, Bengali, Odia and Santali.
</p>

<p align="center">
  <a href="https://olitun.in"><b>Open the web app</b></a> ·
  <a href="https://play.google.com/store/apps/details?id=com.ol.itun">Android app</a> ·
  <a href="https://olitun.in/fonts">Ol Chiki fonts and keyboard</a>
</p>

<p align="center">
  <a href="https://github.com/Kh3rwa1/olitunapp/actions/workflows/flutter-ci.yml"><img src="https://img.shields.io/github/actions/workflow/status/Kh3rwa1/olitunapp/flutter-ci.yml?branch=main&label=tests" alt="Test status"/></a>
  <a href="LICENSE"><img src="https://img.shields.io/badge/code-Apache--2.0-blue" alt="Code licence: Apache 2.0"/></a>
  <a href="https://github.com/Kh3rwa1/olitunapp/releases"><img src="https://img.shields.io/github/v/release/Kh3rwa1/olitunapp?label=release" alt="Latest release"/></a>
</p>

<p align="center">
  <img src="docs/images/home.png" width="23%" alt="Home screen with the first lesson and the word of the day"/>
  <img src="docs/images/letter.png" width="23%" alt="The first Ol Chiki letter with its sound"/>
  <img src="docs/images/quizzes.png" width="23%" alt="List of quizzes"/>
  <img src="docs/images/wallpaper.png" width="23%" alt="Making a phone wallpaper of a greeting in Ol Chiki"/>
</p>

## Why

Santali has 7,368,192 speakers in India (Census 2011) and is one of the
languages in the Eighth Schedule of the Constitution. Pandit
Raghunath Murmu created the Ol Chiki script for it in 1925. Many speakers
still cannot read it, because their schools taught in another script and there
are few ways to learn it on a phone.

Olitun is for them: for people who speak Santali and cannot yet read it, for
children who are starting, and for anyone who wants to learn.

## What it does

- **Lessons** for letters, numbers, words and sentences, with sound and with
  letters you trace on the screen.
- **Quizzes and review** that bring back what you got wrong.
- **Typing practice** with an on-screen Ol Chiki keyboard.
- **Offline use**: lessons and progress stay on the phone and sync later.
- **Tools**: translation, Santali text-to-speech, and moving phone
  wallpapers of your own words in Ol Chiki.
- **For computers**: a free [Ol Chiki keyboard for Windows](tools/windows-keyboard)
  and 27 open display fonts.

## Run it

You need Flutter (Dart 3.9 or later) and an [Appwrite](https://appwrite.io)
project for sign-in.

```bash
git clone https://github.com/Kh3rwa1/olitunapp.git
cd olitunapp
flutter pub get
flutter run --dart-define=APPWRITE_ENDPOINT=https://<region>.cloud.appwrite.io/v1 --dart-define=APPWRITE_PROJECT_ID=<your-project-id>
```

[docs/DEVELOPMENT.md](docs/DEVELOPMENT.md) explains the local backend, tests,
deployment and the admin tools. [ARCHITECTURE.md](ARCHITECTURE.md) explains how
the parts fit together: a Flutter app, a Cloudflare Worker with D1 and R2, and
Appwrite for sign-in.

## Help

You do not have to write code. Santali teachers and speakers who check
spelling, meaning and pronunciation are what the project needs most.
[CONTRIBUTING.md](CONTRIBUTING.md) says how to start, and everyone follows the
[Code of Conduct](CODE_OF_CONDUCT.md).

Found a security problem? Please follow [SECURITY.md](SECURITY.md) and do not
open a public issue.

## Licence

The code is open source under the [Apache License 2.0](LICENSE), and the 27
Ol Chiki fonts under the [SIL Open Font License](web/fonts/LICENSE.txt).
Lesson content and some pictures are **not** open yet;
[LICENSING.md](LICENSING.md) lists every exception.

[Public benefit](docs/PUBLIC_BENEFIT.md) ·
[Roadmap](docs/ROADMAP.md) ·
[Privacy](PRIVACY.md) ·
[Terms](TERMS.md) ·
[Changes](CHANGELOG.md)

Fonts built by [Jayanta Mandi](https://www.instagram.com/jayanta_.m/) and
[Dulor Kisku](https://www.instagram.com/dulor_kisku/). Avatar animations by
Google Inc. via [IconScout](https://iconscout.com) and by the
[LottieFiles](https://lottiefiles.com) community
([sources](tool/iconscout-avatar-import.tsv)).

<p align="center"><b>ᱡᱚᱦᱟᱨ! Johar!</b></p>
