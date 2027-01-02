# Olitun for Canva

A Canva app that writes Santali in the 27 Olitun fonts. It adds the words, which
stay sharp at any size and can be edited later, or a finished poster.

Canva does not let an app add a font to its font menu, so the app draws the
words as a picture. To get the fonts in the menu itself, a user with Canva Pro,
Teams, Education or Nonprofits uploads the files from
[olitun.in/fonts](https://olitun.in/fonts).

The fonts, posters and typing rules come from `web/fonts`, so the app and the
website always draw the same. The app sends nothing to a server.

## Work on it

```bash
npm ci
npm run check
```

`npm run check` makes `dist/app.js` and `dist/messages_en.json` and runs the
tests. `npm start` serves the app at `http://localhost:8080/app.js` for the
"Development URL" in the Developer Portal. The screens were last checked with
Canva's test components in Chromium.

## Publish it

1. Open [canva.com/developers/apps](https://www.canva.com/developers/apps) and
   create an app that is **public**.
2. Under **Inside Canva > Permissions**, allow reading and writing the design
   content (`canva:design:content:read` and `canva:design:content:write`).
3. Under **Inside Canva > Code upload**, upload `dist/app.js`, and
   `dist/messages_en.json` under **Translations**.
4. Press **Preview** and try the list below in a real design.
5. Fill in the listing, then submit it. Canva reviews it and answers in a
   support ticket.

Try before you submit: add words, click them and change them, add a poster,
enlarge the words, use the app in a Canva Doc, on a phone and in dark mode, and
download the design as a PDF.

| Listing | Text |
| --- | --- |
| Name | Olitun |
| Short description | Write Santali words and posters in 27 Ol Chiki fonts |
| Description | Type Santali words on any keyboard and choose one of 27 Ol Chiki fonts. Add the words to your design, or add a poster that is ready to print. You can change the words later. |
| Icon | `listing/icon.png` |
| Featured image | `listing/featured-image.png` |
| Terms | https://olitun.in/terms |
| Privacy policy | https://olitun.in/privacy |
| Support and website | https://olitun.in/fonts |

## Licence

Our code is under Apache-2.0 and the fonts under the SIL Open Font License; see
[LICENSING.md](../../LICENSING.md). The `@canva` packages it uses belong to
Canva and may only be used in apps for Canva; see [LICENSE.md](LICENSE.md).
