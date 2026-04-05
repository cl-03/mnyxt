# mnyxt Browser - Project Status

## Overview

mnyxt is a minimalist, keyboard-driven web browser built with Common Lisp for Windows.

## Build Status

✅ **Build Successful** - Windows executable generated at `build/mnyxt.exe`

## Features Implemented

### Core Functionality
- ✅ Command-line argument parsing (--help, --version, --headless, --repl)
- ✅ Browser instance management
- ✅ Buffer management (create, switch, close, duplicate)
- ✅ Window management
- ✅ History tracking
- ✅ Bookmark system
- ✅ Configuration system with user config file support

### User Interface
- ✅ Enhanced console-based GUI with status bar
- ✅ Mode indicator in status bar
- ✅ Keyboard shortcut display
- ✅ Dynamic status updates

### Command System (30+ commands)
- **Navigation**: `quit`, `open`, `switch-to-buffer`, `next-buffer`, `previous-buffer`
- **History**: `history-backwards`, `history-forwards`, `show-history`, `clear-history`
- **Page Control**: `reload-buffer`, `stop-loading`, `zoom-in`, `zoom-out`, `zoom-reset`
- **Search**: `search-web`, `search-google`, `search-bing`, `search`
- **Bookmarks**: `add-bookmark`, `list-bookmarks`, `open-bookmark`
- **Buffer Management**: `list-buffers`, `kill-buffer`, `duplicate-buffer`
- **Developer**: `view-source`, `evaluate-javascript`, `toggle-debug-mode`
- **Help**: `show-help`, `show-version`, `show-bindings`

### Mode System (10+ modes)
- `normal-mode` - Default browsing mode
- `insert-mode` - Text input mode
- `caret-mode` - Vim-style navigation
- `pass-mode` - Pass keys to webpage
- `help-mode` - Help buffer mode
- `prompt-mode` - Prompt/input mode
- `read-only-mode` - Prevent modifications
- `dark-mode` - Dark theme (JS-based inversion)
- `no-images-mode` - Block images
- `no-javascript-mode` - Disable JavaScript
- `focus-mode` - Fullscreen mode
- `zen-mode` - Ultra-minimalist distraction-free

### Keyscheme System
- `normal-keyscheme` - Standard bindings (C-g, M-x, C-t, C-w, etc.)
- `emacs-keyscheme` - Emacs-style bindings
- `vi-keyscheme` - Vim-style bindings

### Configuration System
- `define-configuration` macro for browser/buffer/window settings
- `define-theme` for color themes
- Three built-in themes: `+default-theme+`, `+dark-theme+`, `+minimal-theme+`
- User config file support at `%USERPROFILE%/AppData/Local/mnyxt/config.lisp`
- Configuration presets: minimal, dark, power-user

### Keyboard Input Handling
- Input context system with inheritance
- Key sequence parsing (C-x, M-x, S-x, etc.)
- Multi-key sequence support
- Global keybindings

### Windows Integration
- Windows-specific GUI renderer
- VBScript message box support
- Console-based window representation
- Enhanced event loop for Windows

## Usage

### Basic Commands
```bash
# Start browser
build\mnyxt.exe

# Show help
build\mnyxt.exe --help

# Show version
build\mnyxt.exe --version

# Headless mode
build\mnyxt.exe --headless

# Open URL
build\mnyxt.exe https://example.com

# REPL mode
build\mnyxt.exe --repl

# Use specific profile
build\mnyxt.exe -p work
```

### Keyboard Shortcuts (Default)
| Key | Action |
|-----|--------|
| C-l | Open URL |
| C-q | Quit |
| C-h | History Back |
| C-j | History Forward |
| C-r | Reload (with shift) |
| C-t | New Tab/Open URL |
| C-w | Close Tab |
| M-x | Execute Command |
| F1 | Help |

## Project Structure

```
D:\LISP\mnyxt/
├── mnyxt.asd              # ASDF system definition
├── build.lisp             # Build script
├── build.bat              # Windows build script
├── config.lisp.example    # Example user config
├── build/
│   └── mnyxt.exe          # Compiled executable
└── source/
    ├── package.lisp       # Package definition
    ├── utilities.lisp     # Utility functions
    ├── types.lisp         # Type definitions
    ├── conditions.lisp    # Condition classes
    ├── concurrency.lisp   # Concurrency primitives
    ├── time.lisp          # Time utilities
    ├── configuration.lisp # Configuration system
    ├── user-files.lisp    # User file management
    ├── files.lisp         # File utilities
    ├── theme.lisp         # Theme support
    ├── renderer.lisp      # Renderer FFI interface
    ├── renderer-backend.lisp  # FFI backend implementation
    ├── renderer-win32.lisp    # Windows GUI renderer
    ├── renderer-win32-enhanced.lisp  # Enhanced Windows renderer
    ├── buffer.lisp        # Buffer class and operations
    ├── window.lisp        # Window class and operations
    ├── browser.lisp       # Browser class and operations
    ├── mode.lisp          # Mode base class
    ├── modes.lisp         # Built-in modes
    ├── command.lisp       # Command system
    ├── input.lisp         # Input handling
    ├── keyscheme.lisp     # Keyscheme system
    ├── hook.lisp          # Hook system
    ├── prompter.lisp      # Prompter utilities
    ├── prompt-buffer.lisp # Prompt buffer implementation
    ├── status.lisp        # Status bar
    ├── message.lisp       # Message buffer
    ├── history.lisp       # History management
    ├── dom.lisp           # DOM manipulation
    └── start.lisp         # Startup and main entry point
```

## Dependencies

- SBCL 2.5.8+ (Steel Bank Common Lisp)
- Quicklisp (for dependency management)
- Alexandria (utility library)
- Closer MOP (Metaobject Protocol)
- Bordeaux Threads (threading abstraction)
- Quri (URL parsing)
- Str (string utilities)
- Local-Time (date/time handling)
- UIOP (utilities for portability)

## Known Limitations

1. **No Native GUI Window**: Currently uses console-based GUI. Full native window support requires CFFI and additional setup.
2. **No WebView2 Integration**: Web page rendering is stubbed. Full web rendering requires WebView2 integration.
3. **Limited Clipboard Support**: Copy operations display URL but don't actually copy to system clipboard.
4. **No Form Input**: Web form interaction is not implemented.

## Future Enhancements

- [ ] Native Windows window using CFFI + Win32 API
- [ ] WebView2 integration for actual web page rendering
- [ ] System clipboard integration
- [ ] Download manager
- [ ] Cookie management UI
- [ ] Tab bar visualization
- [ ] Developer tools
- [ ] Extension system
- [ ] Sync support

## Configuration

Create `%USERPROFILE%\AppData\Local\mnyxt\config.lisp` for user configuration:

```lisp
;; Set dark theme
(set-current-theme +dark-theme+)

;; Configure browser
(define-configuration browser
  ((default-homepage "https://www.google.com")
   (enable-javascript t)))

;; Custom keybinding
(define-key (find-input-context 'normal) "C-t" 'open)
```

## Building

```bash
# On Windows with SBCL installed
build.bat
```

## License

BSD-3-Clause

## Version

0.1.0 (Build: 2026-04-05)
