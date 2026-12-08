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

The app's icons (`lib/core/theme/hermes_icons.dart`) come from Phosphor
Icons (<https://phosphoricons.com/>): the regular, fill and bold icon fonts
from the `phosphor_flutter` package 2.1.0, copied unmodified to
`assets/fonts/phosphor/` and used under the MIT License (the text also ships
as `assets/fonts/phosphor/LICENSE.txt`):

> MIT License
>
> Copyright (c) 2020-2021 Phosphor Icons
>
> Permission is hereby granted, free of charge, to any person obtaining a copy
> of this software and associated documentation files (the "Software"), to deal
> in the Software without restriction, including without limitation the rights
> to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
> copies of the Software, and to permit persons to whom the Software is
> furnished to do so, subject to the following conditions:
>
> The above copyright notice and this permission notice shall be included in all
> copies or substantial portions of the Software.
>
> THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
> IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
> FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
> AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
> LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
> OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
> SOFTWARE.

A few glyphs with no Phosphor equivalent still come from Flutter's Material
Icons font (Copyright Google LLC, Apache License 2.0).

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
