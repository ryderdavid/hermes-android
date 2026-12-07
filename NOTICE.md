# Attribution and status

This repository is a community derivative of
[rusty4444/hermes-android](https://github.com/rusty4444/hermes-android).

The Remote Gateway additions are maintained independently and are not an
official Hermes Agent, Nous Research, or upstream Hermes Android release.

The upstream snapshot used for this work did not contain a license file. This
repository does not add a license grant for upstream code. Copyright and other
rights remain with their respective authors. The repository is published as a
GitHub fork to preserve source history and attribution.

Synthetic fixture credentials are test data only. No private gateway
credentials, release signing keys, device profiles, or operator logs are part
of the public source tree.

## Third-party icon artwork

The reply footer's Reply glyph (`lib/core/widgets/reply_line_icon.dart`) is
drawn from the path data of the Lucide `reply` icon
(<https://lucide.dev/icons/reply>; not one of Lucide's Feather-derived
icons), used under the ISC License:

> ISC License
>
> Copyright (c) 2026 Lucide Icons and Contributors
>
> Permission to use, copy, modify, and/or distribute this software for any
> purpose with or without fee is hereby granted, provided that the above
> copyright notice and this permission notice appear in all copies.
>
> THE SOFTWARE IS PROVIDED "AS IS" AND THE AUTHOR DISCLAIMS ALL WARRANTIES
> WITH REGARD TO THIS SOFTWARE INCLUDING ALL IMPLIED WARRANTIES OF
> MERCHANTABILITY AND FITNESS. IN NO EVENT SHALL THE AUTHOR BE LIABLE FOR
> ANY SPECIAL, DIRECT, INDIRECT, OR CONSEQUENTIAL DAMAGES OR ANY DAMAGES
> WHATSOEVER RESULTING FROM LOSS OF USE, DATA OR PROFITS, WHETHER IN AN
> ACTION OF CONTRACT, NEGLIGENCE OR OTHER TORTIOUS ACTION, ARISING OUT OF OR
> IN CONNECTION WITH THE USE OR PERFORMANCE OF THIS SOFTWARE.

The MockStudio token packs (`assets/mock_studio/packs/*.css`, built in
`web/mock_studio`) inline icon glyphs as `data:` URLs: Material Symbols
Rounded (Copyright Google LLC, Apache License 2.0) for `android-m3e`, and
Lucide icons (ISC License, above) for `ios-26`, `macos-26` and `web-saas`.
The licence texts ship as `assets/mock_studio/THIRD_PARTY_LICENSES.md`.

## Bundled fonts

Native UI text uses Google Sans Flex
(`assets/fonts/GoogleSansFlex-Variable.ttf`), Copyright 2025 The Google Sans
Flex Project Authors (<https://github.com/googlefonts/googlesans-flex>). The
file is the unmodified variable font from
[google/fonts `ofl/googlesansflex`](https://github.com/google/fonts/tree/fa826bb2a3e26df8c1bee99351fc0d039aeed7d2/ofl/googlesansflex)
at commit `fa826bb2a3e26df8c1bee99351fc0d039aeed7d2` (upstream release
v5.000), licensed under the SIL Open Font License, Version 1.1; the license
ships as `assets/fonts/GoogleSansFlex-OFL.txt`. "Google", "Google Sans" and
"Google Sans Flex" are trademarks of Google LLC; this app is not affiliated
with or endorsed by Google.

The wordmark uses Cinzel (`assets/fonts/Cinzel-Variable.ttf`), Copyright 2020
The Cinzel Project Authors, under the SIL Open Font License, Version 1.1
(`assets/fonts/OFL.txt`).
