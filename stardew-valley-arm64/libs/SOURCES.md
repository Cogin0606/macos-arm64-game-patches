# Third-party native libraries in `libs/`

These are **open-source** shared libraries — no game files. They are copied into
`Stardew Valley.app/Contents/MacOS/` by `patch.sh`, replacing the original
x86_64-only/universal-x-without-arm64 versions.

| file | project | version | arch | license | upstream |
|---|---|---|---|---|---|
| `libSDL2-2.0.0.dylib` | SDL2 | 2.32.10 | x86_64 + arm64 | zlib | https://github.com/libsdl-org/SDL |
| `libSkiaSharp.dylib` | SkiaSharp native / Skia | Skia m88 (SkiaSharp 2.88 line) | x86_64 + arm64 | MIT (SkiaSharp) / BSD-3-Clause (Skia) | https://github.com/mono/SkiaSharp , https://skia.org |
| `libopenal.1.dylib` | OpenAL Soft | 1.25.2 | arm64 | LGPL-2.1-or-later | https://github.com/kcat/openal-soft |

SHA-256:

```
646fd960b4dedb190a69da59e9a1215bd740bb34fe3ad9d9dd3a071e50e9579d  libSDL2-2.0.0.dylib
76aa5893d7f7c2f28af8e305d8eb1e643a14837ba842b8b6e21812e676099822  libSkiaSharp.dylib
62d1c4065c5f674d599cbf4b999de6538eb36f2637895ca5996d4bc699603682  libopenal.1.dylib
```

Notes:
- These libraries were extracted from the working arm64 port and are
  redistributed here under their respective open-source licenses. Each project
  can also be obtained/rebuilt from its upstream source for your own builds.
- `liblwjgl_lz4.dylib` is already universal in the original app and is not
  replaced (not shipped here).
- For OpenAL Soft (LGPL-2.1), the corresponding source is available at the
  upstream link above; you may rebuild it from source and drop your own
  arm64 `libopenal.1.dylib` in place of the one here.
- Stardew Valley is © ConcernedApe and is NOT covered by this repository.
