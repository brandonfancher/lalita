import index from "../../data/bhaskararaya.json";
import transcriptions from "../../data/sastry-transcriptions.json";
import type { Nama } from "./types";

export interface Transcription {
  title?: string;
  paragraphs?: string[];
  notes?: string[];
}

const text: Partial<Record<number, Transcription>> = transcriptions;

// Printed page and vertical bounds in the local 1152 × 2112 facsimile.
// A footnote can follow an unrelated entry on the same page.
const entries: Record<number, { name: string; parts: number[][] }> = index;

// Sastry sometimes discusses several names under one of their headings.
// Include that passage once, even when the heading is in another shloka.
// See docs/bhaskararaya.md for the edition and the indexing conventions.
function sharedText(first: number, under: number, start: number, end?: number, last = under) {
  const source = text[under];
  return {
    first, last, under,
    parts: entries[under].parts,
    transcription: source && {
      paragraphs: source.paragraphs?.slice(start, end),
      notes: end === undefined ? source.notes : undefined,
    },
  };
}

const shared: {
  first: number;
  last: number;
  under: number;
  parts: number[][];
  transcription?: Transcription;
}[] = [
  sharedText(8, 11, 1),
  sharedText(74, 76, 1),
  sharedText(78, 79, 1),
  sharedText(94, 95, 1),
  sharedText(94, 104, 2),
  sharedText(90, 111, 1),
  sharedText(148, 149, 1),
  sharedText(172, 173, 0, 1),
  sharedText(204, 204, 0, 1, 206),
  sharedText(226, 228, 1),
  sharedText(270, 273, 1),
  sharedText(278, 280, 1),
  sharedText(281, 284, 1),
  sharedText(313, 315, 1),
  sharedText(375, 376, 0, 1),
  sharedText(421, 423, 1),
  sharedText(425, 427, 2),
  sharedText(443, 443, 0, 1, 449),
  sharedText(535, 536, 1, 3),
  sharedText(539, 540, 0),
  sharedText(617, 617, 0, 1, 618),
  sharedText(624, 624, 0, 1, 625),
  sharedText(653, 655, 0),
  sharedText(665, 666, 1),
  sharedText(669, 670, 0),
  sharedText(706, 707, 0),
  sharedText(714, 714, 0, 1, 717),
  sharedText(742, 749, 1),
  sharedText(813, 814, 0),
  sharedText(845, 845, 0, 1, 846),
  sharedText(906, 907, 0, 1),
];

export function commentaryFor(namas: Pick<Nama, "index" | "iast">[]) {
  const passages = namas.flatMap(({ index, iast }) => {
    const entry = entries[index];
    if (!entry?.parts.length || entry.name !== iast) return [];
    return [{ index, iast, parts: entry.parts, transcription: text[index] }];
  });

  const supplements = shared.filter(({ first, last, under }) =>
    !passages.some((p) => p.index === under) &&
    passages.some((p) => p.index >= first && p.index <= last),
  );
  return { passages, supplements };
}

export type Commentary = ReturnType<typeof commentaryFor>;
