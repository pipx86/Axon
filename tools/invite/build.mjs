// Only the invitation is public. Do not copy the pilot or the Flutter build here.
import { copyFileSync, mkdirSync, readdirSync } from 'node:fs';

const output = new URL('./build/', import.meta.url);
const fonts = new URL('../../app/assets/fonts/', import.meta.url);
const files = new Map([
  ['index.html', import.meta.url],
  ['cover.jpg', import.meta.url],
  ['_headers', import.meta.url],
  ['Onest-400.ttf', fonts],
  ['Onest-700.ttf', fonts],
  ['Onest-OFL.txt', fonts],
  ['Oswald-700.ttf', fonts],
  ['Oswald-OFL.txt', fonts],
]);

mkdirSync(output, { recursive: true });
for (const entry of readdirSync(output, { withFileTypes: true })) {
  if (!entry.isFile() || !files.has(entry.name)) {
    throw new Error(`Unexpected public file: ${entry.name}`);
  }
}
for (const [name, base] of files) {
  copyFileSync(new URL(name, base), new URL(name, output));
}
