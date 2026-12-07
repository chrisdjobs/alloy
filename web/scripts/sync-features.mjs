// Reads the machine-readable table in docs/features.md and writes
// src/data/features.json. Fails the build when the table is malformed, so a
// broken source is never silently ignored.
import { mkdirSync, readFileSync, writeFileSync } from 'node:fs';
import { dirname, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';

const webRoot = resolve(dirname(fileURLToPath(import.meta.url)), '..');
const sourcePath = resolve(webRoot, '..', 'docs', 'features.md');
const outputPath = resolve(webRoot, 'src', 'data', 'features.json');

const STATUSES = new Set(['released', 'beta', 'planned']);
const REQUIRED_COLUMNS = [
  'id',
  'name_es',
  'name_en',
  'desc_es',
  'desc_en',
  'status',
  'featured',
];

const markdown = readFileSync(sourcePath, 'utf8');
const section = markdown
  .split(/^## /m)
  .find((part) => part.startsWith('Landing data'));

if (!section) {
  throw new Error(
    `No "## Landing data" section found in ${sourcePath}. Add it before building the web.`,
  );
}

const tableLines = section
  .split('\n')
  .map((line) => line.trim())
  .filter((line) => line.startsWith('|'));

if (tableLines.length < 3) {
  throw new Error('The "Landing data" table needs a header, a separator and at least one row.');
}

const parseRow = (line) =>
  line
    .slice(1, -1)
    .split('|')
    .map((cell) => cell.trim());

const header = parseRow(tableLines[0]);

for (const column of REQUIRED_COLUMNS) {
  if (!header.includes(column)) {
    throw new Error(`Missing column "${column}" in docs/features.md landing table.`);
  }
}

const features = tableLines.slice(2).map((line, index) => {
  const cells = parseRow(line);
  const row = Object.fromEntries(header.map((column, cell) => [column, cells[cell] ?? '']));

  if (!/^[a-z0-9]+(-[a-z0-9]+)*$/.test(row.id)) {
    throw new Error(`Invalid feature id "${row.id}" at table row ${index + 3}.`);
  }
  if (!STATUSES.has(row.status)) {
    throw new Error(`Invalid status "${row.status}" for feature "${row.id}".`);
  }
  if (row.featured !== 'true' && row.featured !== 'false') {
    throw new Error(`Invalid featured value "${row.featured}" for feature "${row.id}".`);
  }
  for (const column of REQUIRED_COLUMNS) {
    if (!row[column]) {
      throw new Error(`Empty value for "${column}" in feature "${row.id}".`);
    }
  }

  return {
    id: row.id,
    name: { es: row.name_es, en: row.name_en },
    description: { es: row.desc_es, en: row.desc_en },
    status: row.status,
    featured: row.featured === 'true',
  };
});

if (features.length === 0) {
  throw new Error('The "Landing data" table has no feature rows.');
}

const ids = new Set();
for (const feature of features) {
  if (ids.has(feature.id)) {
    throw new Error(`Duplicate feature id "${feature.id}" in docs/features.md.`);
  }
  ids.add(feature.id);
}

mkdirSync(dirname(outputPath), { recursive: true });
writeFileSync(outputPath, `${JSON.stringify(features, null, 2)}\n`);

const released = features.filter((feature) => feature.status === 'released').length;
const featured = features.filter(
  (feature) => feature.status === 'released' && feature.featured,
).length;
console.log(
  `[features] ${features.length} rows, ${released} released, ${featured} featured -> src/data/features.json`,
);
