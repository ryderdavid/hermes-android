// URLs that may appear in the built bundle as text and are never requested:
// React Flow's attribution link (kept on purpose, opened only if the owner
// taps it and the host allows it), XML namespaces, and URLs inside error
// messages.
//
// Every pattern ends at a host boundary (`/`, `?`, `#` or the end), so a
// longer host such as reactflow.dev.evil.com, or a user-info trick such as
// reactflow.dev@evil.com, does not match.
export const KNOWN_INERT = [
  /^https:\/\/reactflow\.dev(?:[/?#]|$)/,
  /^https:\/\/react\.dev\/errors\//,
  /^http:\/\/www\.w3\.org\//,
  // React Flow builds its error-help link from a template string.
  /^https:\/\/\$\{\w+\}flow\.dev\/error/,
];

export function isKnownInertUrl(url) {
  return KNOWN_INERT.some((pattern) => pattern.test(url));
}

/** The content security policy the built index.html must carry, exactly. */
export const CONTENT_SECURITY_POLICY =
  "default-src 'none'; script-src 'self'; style-src 'self'; img-src data:; connect-src 'none'; base-uri 'none'; form-action 'none'; require-trusted-types-for 'script'; trusted-types 'none'";
