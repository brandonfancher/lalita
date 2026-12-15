import assert from "node:assert/strict";
import { existsSync } from "node:fs";
import { commentaryFor } from "../src/lib/bhaskararaya";
import { getAllModuleIds, getModule, getNamaIndex } from "../src/lib/content";
import index from "../data/bhaskararaya.json";
import dhyana from "../data/dhyana-commentary.json";
import transcriptions from "../data/sastry-transcriptions.json";

const opening = getModule("000");
assert.equal(opening.kind, "dhyana");
assert.deepEqual(opening.namas, []);
assert.match(opening.lines[0].iast, /^sindūrāruṇa vigrahāṃ trinayanāṃ/);
assert.match(opening.lines[3].iast, /dhyāyet parāmambikām/);
assert.match(dhyana.sanskrit[0], /^माणिक्यशब्दात्/);
assert.match(dhyana.sanskrit.at(-1)!, /शिवम् ॥ ५२ ॥$/);
assert.equal(dhyana.sanskrit.length, dhyana.commentary.paragraphs.length);
assert([...dhyana.sanskrit, ...dhyana.commentary.paragraphs, ...dhyana.verse.paragraphs].every(p => p.trim()));
assert.deepEqual(dhyana.verse.title.match(/[¹²³⁴]/g), dhyana.verse.notes.map(note => note[0]));

const names = getNamaIndex();
assert.equal(names.length, 1000);
assert.equal(Object.keys(index).length, names.length);
const pages = new Set<number>();
const passages = getAllModuleIds().flatMap((id) => {
  const { namas } = getModule(id);
  const verse = commentaryFor(namas);
  assert.deepEqual(verse.passages.map(p => p.index), namas.map(n => n.index), id);
  for (const group of verse.supplements) {
    assert(!namas.some(n => n.index === group.under));
    assert(namas.some(n => n.index >= group.first && n.index <= group.last));
  }
  return verse.passages;
});
assert.equal(passages.length, names.length);

let checked = 0;
let footnotes = 0;
for (const [i, nama] of names.entries()) {
  const n = i + 1;
  assert.equal(nama.index, n);
  const { passages: [entry], supplements } = commentaryFor([nama]);
  assert.equal(entry.index, n);
  assert.deepEqual(entry, passages[i]);
  for (const [page, top, bottom] of entry.parts) {
    assert(page >= 40 && page <= 355 && 0 <= top && top < bottom && bottom <= 2112);
    pages.add(page);
  }
  if (entry.transcription) {
    const { title, paragraphs = [], notes = [] } = entry.transcription;
    assert(title?.trim(), String(n));
    assert([...paragraphs, ...notes].every(s => s.trim()));
    assert(notes.every(note => /^[¹²³⁴]/.test(note)), String(n));
    const markers = [title, ...paragraphs].join(" ").match(/[¹²³⁴]/g) ?? [];
    assert.deepEqual(markers, notes.map(note => note[0]), `Footnotes for name ${n}`);
    footnotes += notes.length;
    checked++;
  }
  for (const group of supplements) {
    const owner = passages[group.under - 1];
    assert.equal(commentaryFor([nama, owner]).supplements.some(g => g.under === group.under), false);
    if (owner.transcription) {
      const excerpt = group.transcription;
      assert(excerpt && (excerpt.paragraphs?.length || excerpt.notes?.length), String(n));
      assert(excerpt.paragraphs?.every(p => owner.transcription?.paragraphs?.includes(p)) ?? true);
      assert(excerpt.notes?.every(p => owner.transcription?.notes?.includes(p)) ?? true);
    }
  }
}
assert.equal(pages.size, 316);
for (const page of pages) assert(existsSync(`public/sastry-1925/${page}.webp`));
assert.equal(checked, Object.keys(transcriptions).length);
assert.equal(checked, names.length);
assert.equal(footnotes, 66);
assert(passages[924].transcription?.notes?.some(note => note.includes("which is dropped here")));
console.log(`${checked} entries in HTML, ${footnotes} notes, ${pages.size} source pages`);
