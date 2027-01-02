import { useFeatureSupport } from "@canva/app-hooks";
import {
  Alert,
  Box,
  Button,
  ColorSelector,
  Column,
  Columns,
  FormField,
  Grid,
  ImageCard,
  LoadingIndicator,
  Rows,
  Text,
  TextInput,
} from "@canva/app-ui-kit";
import type { AppElementOptions } from "@canva/design";
import {
  addElementAtCursor,
  addElementAtPoint,
  initAppElement,
} from "@canva/design";
import { useEffect, useLayoutEffect, useMemo, useRef, useState } from "react";
import { useIntl } from "react-intl";
import type { Words } from "./draw";
import {
  drawWords,
  loadFonts,
  missingCharacter,
  posterPicture,
  wordColor,
} from "./draw";
import { FONTS, H, W } from "./generated/posters";
import { toOlChiki } from "./generated/typing";
import messages from "./messages_en.json";

const HELLO = "ᱡᱚᱦᱟᱨ";
// Letters first, then the marks and the numbers, in the order of Unicode.
const LETTERS = [...Array(48).keys()]
  .map((n) => (n + 10) % 48)
  .map((n) => String.fromCodePoint(0x1c50 + n));

const wordsOnPage = initAppElement<Words>({
  render: (words) => [
    {
      type: "image",
      top: 0,
      left: 0,
      altText: { text: words.text, decorative: false },
      ...drawWords(words),
    },
  ],
});

export const App = () => {
  const intl = useIntl();
  const t = (id: keyof typeof messages, values?: Record<string, string>) =>
    intl.formatMessage({ id, ...messages[id] }, values);
  const isSupported = useFeatureSupport();
  const [ready, setReady] = useState(false);
  const [failed, setFailed] = useState(false);
  const [busy, setBusy] = useState(false);
  const [showLetters, setShowLetters] = useState(false);
  const [text, setText] = useState(HELLO);
  const [font, setFont] = useState("Bir");
  const [color, setColor] = useState<string>();
  const [update, setUpdate] =
    useState<(options: AppElementOptions<Words>) => Promise<void>>();

  useEffect(() => {
    loadFonts().then(
      () => setReady(true),
      () => setFailed(true),
    );
    wordsOnPage.registerOnElementChange((element) => {
      setUpdate(() => element?.update);
      if (!element) return;
      setText(element.data.text);
      setFont(element.data.font);
      setColor(element.data.color);
    });
  }, []);

  // English keys become Ol Chiki letters without moving the cursor.
  const caret = useRef<{ input: HTMLInputElement; at: number }>(undefined);
  const type = (value: string) => {
    const input = document.activeElement;
    if (input instanceof HTMLInputElement) {
      caret.current = { input, at: input.selectionEnd ?? value.length };
    }
    setText(toOlChiki(value));
  };
  useLayoutEffect(() => {
    const { input, at } = caret.current ?? {};
    input?.setSelectionRange(at ?? 0, at ?? 0);
    caret.current = undefined;
  }, [text]);

  // The 27 posters are drawn again only after a short pause in typing.
  const [drawn, setDrawn] = useState({ text, color });
  useEffect(() => {
    const timer = setTimeout(() => setDrawn({ text, color }), 200);
    return () => clearTimeout(timer);
  }, [text, color]);
  const posters = useMemo(
    () =>
      ready
        ? FONTS.map((f) => ({
            ...f,
            picture: posterPicture(f.name, drawn.text, drawn.color, 300),
          }))
        : [],
    [ready, drawn],
  );

  const words = { text: text.trim(), font, color: color ?? wordColor(font) };
  const missing = missingCharacter(font, words.text);
  const addPicture = [addElementAtPoint, addElementAtCursor].find((add) =>
    isSupported(add),
  );
  const blocked = !ready || !words.text || missing !== undefined || !addPicture;

  const run = async (action: () => Promise<void>) => {
    setBusy(true);
    setFailed(false);
    try {
      await action();
    } catch {
      setFailed(true);
    } finally {
      setBusy(false);
    }
  };
  const altText = { text: words.text, decorative: false };
  const addWords = () =>
    run(async () => {
      if (update) await update({ data: words });
      else if (isSupported(addElementAtPoint)) {
        await wordsOnPage.addElement({ data: words });
      } else {
        const { dataUrl } = drawWords(words);
        await addElementAtCursor({ type: "image", dataUrl, altText });
      }
    });
  const addPoster = () =>
    run(async () => {
      const dataUrl = posterPicture(font, words.text, color, 2400);
      await addPicture?.({ type: "image", dataUrl, altText });
    });

  return (
    <div style={{ height: "100%", display: "flex", flexDirection: "column" }}>
      <div style={{ flex: 1, overflowY: "auto", padding: "16px 16px 16px 0" }}>
        <Rows spacing="2u">
          <FormField
            label={t("words.label")}
            description={t("words.help")}
            error={
              missing === undefined
                ? undefined
                : t("words.missing", { character: missing })
            }
            value={text}
            control={(props) => (
              <TextInput {...props} maxLength={40} onChange={type} />
            )}
          />
          <div>
            <Button
              variant="secondary"
              stretch
              disclosure
              pressed={showLetters}
              ariaControls="letters"
              onClick={() => setShowLetters(!showLetters)}
            >
              {showLetters ? t("letters.hide") : t("letters.show")}
            </Button>
            <div id="letters" hidden={!showLetters} style={{ paddingTop: 8 }}>
              {/* Canva's buttons are at least 80px wide; six must fit in a row. */}
              <style>{"#letters button { min-width: 0; padding: 0 }"}</style>
              <Grid columns={6} spacing="1u">
                {LETTERS.map((letter) => (
                  <Button
                    key={letter}
                    stretch
                    variant="tertiary"
                    onClick={() => setText((text + letter).slice(0, 40))}
                  >
                    {letter}
                  </Button>
                ))}
              </Grid>
            </div>
          </div>
          <Columns spacing="1u" alignY="center">
            <Column width="content">
              <ColorSelector color={words.color} onChange={setColor} />
            </Column>
            <Column>
              <Text>{t("color.label")}</Text>
            </Column>
            {color && (
              <Column width="content">
                <Button variant="tertiary" onClick={() => setColor(undefined)}>
                  {t("color.reset")}
                </Button>
              </Column>
            )}
          </Columns>
          {!addPicture && <Alert tone="warn">{t("error.unsupported")}</Alert>}
          {!ready && !failed && (
            <Box padding="4u">
              <LoadingIndicator />
            </Box>
          )}
          <Grid columns={2} spacing="1.5u">
            {posters.map(({ name, picture }) => (
              <Rows key={name} spacing="0.5u">
                <ImageCard
                  thumbnailUrl={picture}
                  thumbnailAspectRatio={W / H}
                  borderRadius="standard"
                  alt={name}
                  ariaLabel={t("font.choose", { name })}
                  selectable
                  selected={name === font}
                  onClick={() => setFont(name)}
                />
                <Text size="small" alignment="center">
                  {name}
                </Text>
              </Rows>
            ))}
          </Grid>
        </Rows>
      </div>
      <div style={{ padding: "12px 16px 16px 0" }}>
        <Rows spacing="1u">
          {failed && <Alert tone="critical">{t("error.add")}</Alert>}
          <Text alignment="center">{t("font.chosen", { name: font })}</Text>
          <Button
            variant="primary"
            stretch
            disabled={blocked}
            loading={busy}
            onClick={addWords}
          >
            {update ? t("action.update") : t("action.words")}
          </Button>
          <Button
            variant="secondary"
            stretch
            disabled={blocked || busy}
            onClick={addPoster}
          >
            {t("action.poster")}
          </Button>
        </Rows>
      </div>
    </div>
  );
};
