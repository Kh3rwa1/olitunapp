// Olitun Keyboard: while its window is open and switched on, English keys type
// Ol Chiki in every program. It saves nothing, sends nothing and needs no
// installation or administrator rights. Closing the window stops it.
#define _WIN32_WINNT 0x0601
#include <windows.h>
#include "keys.h"

enum { TOGGLE = 1, NUMBERS, HOTKEY, COLUMNS = 8, CELL = 52, MARGIN = 20 };
enum { KEY_TOP = 178, WIDTH = COLUMNS * CELL + 2 * MARGIN };
#define KEY_COUNT ((int)(sizeof KEYS / sizeof *KEYS))
#define ROWS ((KEY_COUNT + COLUMNS - 1) / COLUMNS)
#define HEIGHT (KEY_TOP + ROWS * CELL + MARGIN)
#define MINE 0x4f4c434b  // marks the letters this program types itself

static const COLORREF GREEN = RGB(0x1e, 0xe0, 0x88), INK = RGB(0x00, 0x39, 0x1c),
                      PAPER = RGB(0xf6, 0xfa, 0xf7), QUIET = RGB(0x4b, 0x61, 0x55),
                      LINE = RGB(0xcf, 0xe2, 0xd7);
static HWND window, toggle, numbers;
static HFONT text, bold, small_text, ol_chiki;
static HBRUSH paper;
static BOOL on = TRUE, held[256];
static int dpi = 96;

static int px(int n) { return MulDiv(n, dpi, 96); }
static BOOL down(int key) { return GetAsyncKeyState(key) < 0; }

/// The Ol Chiki letter for a key, or 0 to leave the key alone.
static WCHAR letter_for(DWORD key) {
  BOOL shift = down(VK_SHIFT);
  char mark = key == VK_OEM_PERIOD && !shift ? '.' : key == VK_OEM_5 ? (shift ? '|' : '\\')
            : !shift ? 0 : key == VK_OEM_1 ? ':' : key == VK_OEM_3 ? '~' : key == VK_OEM_MINUS ? '_' : 0;
  for (int i = 0; mark && i < KEY_COUNT; i++)
    if (KEYS[i].key == mark) return KEYS[i].letter;
  if (key >= '0' && key <= '9' && !shift && SendMessage(numbers, BM_GETCHECK, 0, 0) == BST_CHECKED)
    return (WCHAR)(0x1c50 + key - '0');
  if (key < 'A' || key > 'Z') return 0;
  WCHAR plain = 0;
  for (int i = 0; i < KEY_COUNT; i++) {
    if (shift && KEYS[i].key == (char)key) return KEYS[i].letter;
    if (KEYS[i].key == (char)(key + 32)) plain = KEYS[i].letter;
  }
  return plain;
}

static LRESULT CALLBACK on_key(int code, WPARAM message, LPARAM data) {
  const KBDLLHOOKSTRUCT *event = (const KBDLLHOOKSTRUCT *)data;
  if (code != HC_ACTION || event->vkCode > 255 || event->dwExtraInfo == MINE)
    return CallNextHookEx(NULL, code, message, data);
  if (message == WM_KEYUP || message == WM_SYSKEYUP) {
    if (held[event->vkCode]) {
      held[event->vkCode] = FALSE;
      return 1;
    }
  } else if (on && !down(VK_CONTROL) && !down(VK_MENU) && !down(VK_LWIN) && !down(VK_RWIN)) {
    WCHAR letter = letter_for(event->vkCode);
    if (letter) {
      INPUT input[2] = {0};
      for (int i = 0; i < 2; i++) {
        input[i].type = INPUT_KEYBOARD;
        input[i].ki.wScan = letter;
        input[i].ki.dwFlags = KEYEVENTF_UNICODE | (i ? KEYEVENTF_KEYUP : 0);
        input[i].ki.dwExtraInfo = MINE;
      }
      // If Windows refuses, for example in a program run as administrator,
      // let the English key through so typing never goes dead.
      if (SendInput(2, input, sizeof *input) == 2) {
        held[event->vkCode] = TRUE;
        return 1;
      }
    }
  }
  return CallNextHookEx(NULL, code, message, data);
}

static void set_on(BOOL value) {
  on = value;
  SetWindowText(toggle, on ? L"ON: you are typing Ol Chiki" : L"OFF: you are typing English");
  SetWindowText(window, on ? L"Olitun Keyboard (ON)" : L"Olitun Keyboard (OFF)");
}

static void write(HDC dc, HFONT font, COLORREF colour, const WCHAR *words, RECT box, UINT flags) {
  SelectObject(dc, font);
  SetTextColor(dc, colour);
  DrawText(dc, words, -1, &box, flags | DT_NOPREFIX);
}

static RECT area(int x, int y, int w, int h) {
  RECT r = { px(x), px(y), px(x + w), px(y + h) };
  return r;
}

static void paint(HWND hwnd) {
  PAINTSTRUCT ps;
  HDC dc = BeginPaint(hwnd, &ps);
  SetBkMode(dc, TRANSPARENT);
  write(dc, text, INK, L"Open Word or Paint, choose an Olitun font and type johar.\n"
        L"Keep this window open or minimised. Close it to stop.",
        area(MARGIN, 76, WIDTH - 2 * MARGIN, 44), DT_WORDBREAK);
  HPEN pen = CreatePen(PS_SOLID, 1, LINE);
  HGDIOBJ old_pen = SelectObject(dc, pen), old_brush = SelectObject(dc, GetStockObject(WHITE_BRUSH));
  for (int i = 0; i < KEY_COUNT; i++) {
    int x = MARGIN + i % COLUMNS * CELL, y = KEY_TOP + i / COLUMNS * CELL;
    RECT r = area(x + 2, y + 2, CELL - 4, CELL - 4);
    RoundRect(dc, r.left, r.top, r.right, r.bottom, px(8), px(8));
    WCHAR letter[2] = { KEYS[i].letter, 0 }, key[2] = { (WCHAR)KEYS[i].key, 0 };
    write(dc, ol_chiki, INK, letter, area(x + 2, y + 13, CELL - 4, 34), DT_CENTER | DT_VCENTER | DT_SINGLELINE | DT_NOCLIP);
    write(dc, small_text, QUIET, key, area(x + 2, y + 3, CELL - 9, 16), DT_RIGHT | DT_SINGLELINE);
  }
  SelectObject(dc, old_pen);
  SelectObject(dc, old_brush);
  DeleteObject(pen);
  EndPaint(hwnd, &ps);
}

static LRESULT CALLBACK on_message(HWND hwnd, UINT message, WPARAM w, LPARAM l) {
  switch (message) {
    case WM_COMMAND:
      if (LOWORD(w) == TOGGLE) set_on(!on);
      return 0;
    case WM_HOTKEY:
      set_on(!on);
      return 0;
    case WM_DRAWITEM: {
      const DRAWITEMSTRUCT *item = (const DRAWITEMSTRUCT *)l;
      HBRUSH fill = CreateSolidBrush(on ? GREEN : LINE);
      WCHAR words[64];
      GetWindowText(item->hwndItem, words, 64);
      FillRect(item->hDC, &item->rcItem, fill);
      DeleteObject(fill);
      SetBkMode(item->hDC, TRANSPARENT);
      write(item->hDC, bold, INK, words, item->rcItem, DT_CENTER | DT_VCENTER | DT_SINGLELINE);
      if (item->itemState & ODS_FOCUS) {
        RECT r = item->rcItem;
        InflateRect(&r, -px(4), -px(4));
        DrawFocusRect(item->hDC, &r);
      }
      return TRUE;
    }
    case WM_CTLCOLORSTATIC:
      SetBkColor((HDC)w, PAPER);
      SetTextColor((HDC)w, INK);
      return (LRESULT)paper;
    case WM_PAINT:
      paint(hwnd);
      return 0;
    case WM_DESTROY:
      PostQuitMessage(0);
      return 0;
  }
  return DefWindowProc(hwnd, message, w, l);
}

static HFONT font(int size, int weight, const WCHAR *name) {
  return CreateFont(-px(size), 0, 0, 0, weight, 0, 0, 0, DEFAULT_CHARSET, 0, 0, CLEARTYPE_QUALITY, 0, name);
}

int WINAPI wWinMain(HINSTANCE app, HINSTANCE previous, PWSTR arguments, int show) {
  (void)previous;
  (void)arguments;
  CreateMutex(NULL, TRUE, L"OlitunKeyboard");
  if (GetLastError() == ERROR_ALREADY_EXISTS) {  // already open: bring it forward
    HWND open = FindWindow(L"OlitunKeyboard", NULL);
    if (open) {
      ShowWindow(open, SW_RESTORE);
      SetForegroundWindow(open);
    }
    return 0;
  }

  HDC screen = GetDC(NULL);
  dpi = GetDeviceCaps(screen, LOGPIXELSX);
  ReleaseDC(NULL, screen);
  HRSRC found = FindResource(NULL, MAKEINTRESOURCE(2), RT_RCDATA);
  DWORD loaded = 0;
  AddFontMemResourceEx(LockResource(LoadResource(NULL, found)), SizeofResource(NULL, found), NULL, &loaded);
  text = font(15, FW_NORMAL, L"Segoe UI");
  bold = font(18, FW_SEMIBOLD, L"Segoe UI");
  small_text = font(13, FW_SEMIBOLD, L"Segoe UI");
  ol_chiki = font(25, FW_NORMAL, L"Osar");
  paper = CreateSolidBrush(PAPER);

  WNDCLASS kind = { .lpfnWndProc = on_message, .hInstance = app, .hIcon = LoadIcon(app, MAKEINTRESOURCE(1)),
                    .hCursor = LoadCursor(NULL, IDC_ARROW), .hbrBackground = paper, .lpszClassName = L"OlitunKeyboard" };
  RegisterClass(&kind);
  DWORD style = WS_OVERLAPPED | WS_CAPTION | WS_SYSMENU | WS_MINIMIZEBOX | WS_CLIPCHILDREN;
  RECT size = area(0, 0, WIDTH, HEIGHT);
  AdjustWindowRect(&size, style, FALSE);
  window = CreateWindow(kind.lpszClassName, L"Olitun Keyboard", style, CW_USEDEFAULT, CW_USEDEFAULT,
                        size.right - size.left, size.bottom - size.top, NULL, NULL, app, NULL);
  toggle = CreateWindow(L"BUTTON", L"", WS_CHILD | WS_VISIBLE | WS_TABSTOP | BS_OWNERDRAW, px(MARGIN), px(16),
                        px(WIDTH - 2 * MARGIN), px(48), window, (HMENU)TOGGLE, app, NULL);
  numbers = CreateWindow(L"BUTTON", L"Number keys type Ol Chiki numbers", WS_CHILD | WS_VISIBLE | WS_TABSTOP | BS_AUTOCHECKBOX,
                         px(MARGIN), px(146), px(WIDTH - 2 * MARGIN), px(24), window, (HMENU)NUMBERS, app, NULL);
  SendMessage(numbers, WM_SETFONT, (WPARAM)text, TRUE);

  if (!SetWindowsHookEx(WH_KEYBOARD_LL, on_key, app, 0)) {
    MessageBox(NULL, L"Windows did not let the keyboard start. Restart your computer and try again.",
               L"Olitun Keyboard", MB_ICONERROR);
    return 1;
  }
  BOOL hotkey = RegisterHotKey(window, HOTKEY, MOD_CONTROL | MOD_ALT | MOD_NOREPEAT, 'O');
  CreateWindow(L"STATIC", hotkey ? L"Ctrl + Alt + O turns it on or off." : L"Click the button above to turn it on or off.",
               WS_CHILD | WS_VISIBLE, px(MARGIN), px(122), px(WIDTH - 2 * MARGIN), px(22), window, NULL, app, NULL);
  for (HWND child = GetWindow(window, GW_CHILD); child; child = GetWindow(child, GW_HWNDNEXT))
    if (child != toggle) SendMessage(child, WM_SETFONT, (WPARAM)text, TRUE);

  set_on(TRUE);
  ShowWindow(window, show);
  MSG message;
  while (GetMessage(&message, NULL, 0, 0) > 0) {
    if (IsDialogMessage(window, &message)) continue;
    TranslateMessage(&message);
    DispatchMessage(&message);
  }
  return 0;
}
