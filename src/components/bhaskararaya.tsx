import Image from "next/image";

import type { Commentary, Transcription } from "@/lib/bhaskararaya";
import { titleCase } from "@/lib/transliterate";
import dhyana from "../../data/dhyana-commentary.json";

export const commentaryTitle = "Bhāskararāya’s commentary";

const nirnayaSagar = "https://archive.org/details/lalita-sahasranama-with-commentary-saubhagya-bhaskara-1927-ved-mandir-nirnay-sagar-press";

export function DhyanaCommentary() {
  return (
    <div className="space-y-7">
      <div className="space-y-3">
        <h4 className="display text-2xl text-ink">On the first meditation</h4>
        <p className="text-base leading-relaxed text-ink-muted">
          Of the four verses here, only <i>Sindūrāruṇa vigrahāṃ</i> appears in this
          passage of Bhāskararāya’s <cite>Saubhāgyabhāskara</cite>. On{" "}
          <a className="text-sindura underline underline-offset-4" href={`${nirnayaSagar}/page/n44/mode/1up`}>
            page 17
          </a> he reports that some consider the verse a later insertion.
        </p>
        <p className="text-base italic text-ink-muted">
          New AI-assisted English translation for this site, pending review.
        </p>
        <Reading transcription={dhyana.commentary} />
        <p className="border-t border-line pt-3 text-base text-ink-muted">
          This translation renders <i>pañcamo dravaḥ</i> literally as “the fifth fluid.”
          Its meaning here is uncertain.
        </p>
      </div>
      <div className="space-y-3">
        <h4 className="display text-2xl text-ink">Commentary in Sanskrit</h4>
        <p className="text-base text-ink-muted">
          Nirṇaya Sāgar Press,{" "}
          <a className="text-sindura underline underline-offset-4" href={`${nirnayaSagar}/page/n45/mode/1up`}>
            third edition (1927), p. 18, verse 52
          </a>.
        </p>
        <blockquote lang="sa" className="deva space-y-4 wrap-anywhere text-xl leading-[1.8] text-ink">
          {dhyana.sanskrit.map((paragraph, i) => <p key={i}>{paragraph}</p>)}
        </blockquote>
      </div>
      <div className="space-y-3">
        <h4 className="display text-2xl text-ink">Sastry’s translation of the verse</h4>
        <p className="text-base leading-relaxed text-ink-muted">
          R. Ananthakrishna Sastry’s{" "}
          <a className="text-sindura underline underline-offset-4" href="https://archive.org/details/pli.kerala.rare.25882/page/n38/mode/1up">
            revised second edition (1925), p. 27
          </a> gives the meditation and the footnote below. It omits the commentary on this verse.
        </p>
        <Reading transcription={dhyana.verse} />
      </div>
    </div>
  );
}

// Keep editorial interventions separate from the translator’s own notes.
const restorations: Partial<Record<number, string>> = {
  366: "[is]",
  806: "[mind]",
  819: "[Up.]",
  824: "[the]",
};

export function Bhaskararaya({ commentary, numbered = false }: {
  commentary: Commentary;
  numbered?: boolean;
}) {
  const { passages, supplements } = commentary;
  return (
    <div className="space-y-7">
      <p className="text-base leading-relaxed text-ink-muted">
        <cite>Saubhāgyabhāskara</cite>, translated into English by R. Ananthakrishna Sastry.
        From the{" "}
        <a className="text-sindura underline underline-offset-4" href="https://archive.org/details/pli.kerala.rare.25882">
          revised second edition (1925)
        </a>. Sastry abridges some discussions in the Sanskrit. Some entries consist of the translated name alone.
      </p>
      {passages.map(({ index, iast, parts, transcription }) => (
        <div key={index}>
          {numbered && (
            <h4
              id={`bhaskararaya-${index}`}
              tabIndex={-1}
              className="display mb-3 scroll-mt-20 break-after-avoid text-2xl wrap-anywhere text-ink focus-visible:outline-sindura"
            >
              <span className="numerals text-sindura">{index}.</span> {titleCase(iast)}
            </h4>
          )}
          <Passage
            parts={parts}
            transcription={transcription}
            label={`Name ${index}, ${iast}`}
            restoration={restorations[index]}
          />
        </div>
      ))}
      {supplements.map(({ first, last, under, parts, transcription }) => (
        <div key={under}>
          <p className="mb-3 break-after-avoid italic text-ink-muted">
            On names {first}–{last}, printed under {under}
          </p>
          <Passage parts={parts} transcription={transcription} label={`Names ${first}–${last}`} />
        </div>
      ))}
    </div>
  );
}

function Passage({ parts, label, transcription, restoration }: {
  parts: number[][];
  label: string;
  transcription?: Transcription;
  restoration?: string;
}) {
  const first = parts[0][0];
  const last = parts[parts.length - 1][0];
  return (
    <figure className="space-y-2">
      {transcription ? (
        <Reading transcription={transcription} />
      ) : parts.map(([page, top, bottom]) => (
        <div
          key={`${page}-${top}`}
          className="relative overflow-hidden mix-blend-multiply dark:mix-blend-screen"
          style={{ aspectRatio: `1152 / ${bottom - top}` }}
        >
          <Image
            unoptimized
            src={`/sastry-1925/${page}.webp`}
            alt={`${label}. Sastry’s translation, page ${page}.`}
            width={1152}
            height={2112}
            className="absolute h-auto w-full dark:invert print:invert-0"
            style={{ top: `-${100 * top / (bottom - top)}%` }}
          />
        </div>
      ))}
      <figcaption className="text-right font-sans text-xs text-ink-faint">
        {transcription && restoration && (
          <span className="block text-left text-sm text-ink-muted">
            The print is obscured here. We supplied “{restoration}” from context.
          </span>
        )}
        {first === last ? `p. ${first}` : `pp. ${first}–${last}`}
      </figcaption>
    </figure>
  );
}

function Reading({ transcription }: { transcription: Transcription }) {
  return (
    <blockquote className="space-y-4 wrap-anywhere text-[1.125rem] leading-[1.75] text-ink">
      {transcription.title && <p className="italic">{transcription.title}</p>}
      {transcription.paragraphs?.map((paragraph, i) => <p key={i}>{paragraph}</p>)}
      {transcription.notes && (
        <footer className="space-y-2 border-t border-line pt-3 text-base text-ink-muted">
          {transcription.notes.map((note, i) => <p key={i}>{note}</p>)}
        </footer>
      )}
    </blockquote>
  );
}
