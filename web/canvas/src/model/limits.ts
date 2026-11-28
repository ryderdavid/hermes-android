/** Limits from CONTRACT.md section 1 and section 4. */
export const LIMITS = {
  elements: 500,
  document_bytes: 262144,
  ops_per_batch: 200,
  images: 20,
  image_bytes: 5242880,
  label_chars: 500,
  data_bytes: 2048,
  message_bytes: 524288,
  nesting_depth: 16,
} as const;

export const IMAGE_TYPES = ['image/png', 'image/jpeg', 'image/webp'] as const;

export const ID_PATTERN = /^[a-z][a-z0-9_]{0,47}$/;

const encoder = new TextEncoder();

/** UTF-8 byte length of a string. */
export function byteLength(text: string): number {
  return encoder.encode(text).length;
}

export function jsonBytes(value: unknown): number {
  return byteLength(JSON.stringify(value));
}

/** Accepts only base64 data URLs of the allowed image types. */
export function isAllowedImageDataUrl(value: unknown): value is string {
  if (typeof value !== 'string') return false;
  return /^data:image\/(png|jpeg|webp);base64,[A-Za-z0-9+/]+={0,2}$/.test(value);
}
