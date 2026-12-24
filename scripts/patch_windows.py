#!/usr/bin/env python3
"""
KODA Native Windows Patcher v5.3.1:
- Sets Win32 window title to "KODA Music" and launch size 1280x820.
- Enables Windows 10/11 Dark Title Bar (DWMWA_USE_IMMERSIVE_DARK_MODE) via dwmapi.
- Enforces minimum desktop window size (900x640) via WM_GETMINMAXINFO.
- Updates Runner.rc executable metadata & links dwmapi in CMakeLists.txt.
"""
import os
import re

def patch_main_cpp():
    p = 'windows/runner/main.cpp'
    if not os.path.exists(p):
        print(f'[patch_windows] skip missing {p}')
        return
    s = open(p, encoding='utf-8').read()
    s = re.sub(r'window\.Create\s*\(\s*L"[^"]*"', 'window.Create(L"KODA Music"', s)
    s = s.replace('Win32Window::Size size(1280, 720);', 'Win32Window::Size size(1280, 820);')
    open(p, 'w', encoding='utf-8').write(s)
    print('[patch_windows] patched windows/runner/main.cpp')

def patch_win32_window():
    p = 'windows/runner/win32_window.cpp'
    if not os.path.exists(p):
        print(f'[patch_windows] skip missing {p}')
        return
    s = open(p, encoding='utf-8').read()

    if '<dwmapi.h>' not in s:
        if '#include <flutter_windows.h>' in s:
            s = s.replace('#include <flutter_windows.h>', '#include <dwmapi.h>\n#include <flutter_windows.h>', 1)
        else:
            s = '#include <dwmapi.h>\n' + s

    dark_snippet = (
        '\n  // KODA v5.3.1: Immersive dark title bar on Windows 10/11\n'
        '  BOOL kodaDark = TRUE;\n'
        '  constexpr DWORD kDwmUseImmersiveDarkMode = 20;\n'
        '  DwmSetWindowAttribute(window, kDwmUseImmersiveDarkMode, &kodaDark, sizeof(kodaDark));\n'
    )
    if 'kDwmUseImmersiveDarkMode' not in s:
        if 'UpdateTheme(window);' in s:
            s = s.replace('UpdateTheme(window);', 'UpdateTheme(window);' + dark_snippet, 1)
        elif 'SetWindowLongPtr(window, GWLP_USERDATA' in s:
            s = s.replace(
                'SetWindowLongPtr(window, GWLP_USERDATA, reinterpret_cast<LONG_PTR>(this));',
                'SetWindowLongPtr(window, GWLP_USERDATA, reinterpret_cast<LONG_PTR>(this));' + dark_snippet,
                1,
            )

    if 'WM_GETMINMAXINFO' not in s and re.search(r'\bcase\s+WM_SIZE\s*:', s):
        minmax_case = (
            'case WM_GETMINMAXINFO: {\n'
            '      auto* mmi = reinterpret_cast<MINMAXINFO*>(lparam);\n'
            '      UINT dpi = FlutterDesktopGetDpiForHWND(window_handle_);\n'
            '      double scale = dpi > 0 ? (dpi / 96.0) : 1.0;\n'
            '      mmi->ptMinTrackSize.x = static_cast<LONG>(900 * scale);\n'
            '      mmi->ptMinTrackSize.y = static_cast<LONG>(640 * scale);\n'
            '      return 0;\n'
            '    }\n'
            '    case WM_SIZE:'
        )
        s = re.sub(r'\bcase\s+WM_SIZE\s*:', minmax_case, s, count=1)

    open(p, 'w', encoding='utf-8').write(s)
    print('[patch_windows] patched windows/runner/win32_window.cpp')

def patch_cmake():
    p = 'windows/runner/CMakeLists.txt'
    if not os.path.exists(p):
        print(f'[patch_windows] skip missing {p}')
        return
    s = open(p, encoding='utf-8').read()
    if 'dwmapi' not in s:
        s = s.replace(
            'target_link_libraries(${BINARY_NAME} PRIVATE flutter flutter_wrapper_app)',
            'target_link_libraries(${BINARY_NAME} PRIVATE flutter flutter_wrapper_app dwmapi)',
            1,
        )
    open(p, 'w', encoding='utf-8').write(s)
    print('[patch_windows] patched windows/runner/CMakeLists.txt')

def patch_runner_rc():
    p = 'windows/runner/Runner.rc'
    if not os.path.exists(p):
        print(f'[patch_windows] skip missing {p}')
        return
    s = open(p, encoding='utf-8', errors='ignore').read()
    s = re.sub(r'VALUE "FileDescription",\s*"[^"]*"', 'VALUE "FileDescription", "KODA Music Desktop"', s)
    s = re.sub(r'VALUE "ProductName",\s*"[^"]*"', 'VALUE "ProductName", "KODA Music"', s)
    s = re.sub(r'VALUE "CompanyName",\s*"[^"]*"', 'VALUE "CompanyName", "KODA"', s)
    open(p, 'w', encoding='utf-8').write(s)
    print('[patch_windows] patched windows/runner/Runner.rc')

if __name__ == '__main__':
    patch_main_cpp()
    patch_win32_window()
    patch_cmake()
    patch_runner_rc()
    print('[patch_windows] ALL DONE')
