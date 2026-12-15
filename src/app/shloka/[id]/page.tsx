import { notFound } from "next/navigation";
import { ArrowLeft, ArrowRight } from "lucide-react";

import { Bhaskararaya, commentaryTitle, DhyanaCommentary } from "@/components/bhaskararaya";
import { ChantBar } from "@/components/chant-bar";
import { breadcrumbs, JsonLd, STOTRA } from "@/components/json-ld";
import Link from "@/components/link";
import { NamaList } from "@/components/nama-list";
import { Divider, SectionHeading } from "@/components/ornament";
import { ReferenceList } from "@/components/reference-list";
import { ShlokaArt } from "@/components/shloka-art";
import { ShareBar } from "@/components/share-bar";
import { ShlokaNav, type NavEntry } from "@/components/shloka-nav";
import { FurtherStudy, VerseDisclosure, type StudySection } from "@/components/shloka-study";
import { VerseReader } from "@/components/verse-reader";
import { VerseText } from "@/components/verse-text";
import { commentaryFor } from "@/lib/bhaskararaya";
import { getAllModuleIds, getModule, getModuleSummaries, getNeighbours } from "@/lib/content";
import { pageMetadata } from "@/lib/metadata";
import { shlokaName, shlokaShare } from "@/lib/share";
import { absoluteUrl, namaRangeLabel, shlokaPath } from "@/lib/site";
import { plainSpelling, titleCase, verseSpellings } from "@/lib/transliterate";
import type { ModuleSummary, StudyModule } from "@/lib/types";
import { cn, toDevanagariDigits } from "@/lib/utils";

export function generateStaticParams() {
  return getAllModuleIds().map((id) => ({ id }));
}

/** Commentary prose is stored with blank lines between paragraphs. */
function Prose({ text }: { text: string }) {
  return (
    <div className="space-y-4 text-[1.075rem] leading-[1.75] text-ink-muted">
      {text
        .split(/\n\s*\n/)
        .map((p) => p.trim())
        .filter(Boolean)
        .map((p, i) => (
          <p key={i}>{p}</p>
        ))}
    </div>
  );
}

const toEntry = (s: ModuleSummary): NavEntry => ({
  id: s.id,
  title: s.title,
  number: s.number,
  namaRange: s.namaRange,
});

export async function generateMetadata({ params }: { params: Promise<{ id: string }> }) {
  const { id } = await params;
  let mod: StudyModule;
  try {
    mod = getModule(id);
  } catch {
    return { title: "Not found" };
  }

  const firstLine = titleCase(mod.lines[0].iast);
  const range = namaRangeLabel(mod.namaRange);
  const card = {
    url: `${shlokaPath(id)}/card.jpg`,
    alt: `${mod.number === null ? "The dhyāna verses" : `Shloka ${mod.number}`} of the Lalitā Sahasranāma: ${mod.lines[0].iast}${mod.subtitle ? ` — ${mod.subtitle}` : ""}`,
  };

  if (mod.number === null) {
    return pageMetadata({
      absoluteTitle: `Lalita Sahasranama Dhyanam: ${firstLine} — Meaning & Chant`,
      shareTitle: `The dhyāna verses of the Lalitā Sahasranāma`,
      description: `${mod.lines[0].deva} — the meditation verses (dhyāna ślokas) chanted before the Lalitha Sahasranamam, with audio, word-by-word meaning, and grammar.`,
      path: shlokaPath(id),
      type: "article",
      card,
    });
  }

  return pageMetadata({
    absoluteTitle: `Lalita Sahasranama Shloka ${mod.number}: ${firstLine} — Meaning & Chant`,
    shareTitle: `Shloka ${mod.number} of the Lalitā Sahasranāma${mod.subtitle ? `: ${mod.subtitle}` : ""}`,
    description: `${mod.lines[0].deva} (${plainSpelling(mod.lines[0].iast)}) — ${range ?? "the names"} of the Lalitha Sahasranamam, with chant audio, word-by-word meaning, grammar, and commentary.`,
    path: shlokaPath(id),
    type: "article",
    card,
  });
}

/** What search engines read about the verse: its text in both scripts, its names, and where it sits. */
function shlokaJsonLd(mod: StudyModule) {
  const name = mod.number === null ? "Lalitā Sahasranāma: the dhyāna verses" : `Lalitā Sahasranāma, Shloka ${mod.number}`;
  return [
    {
      "@context": "https://schema.org",
      "@type": "LearningResource",
      "@id": `${absoluteUrl(shlokaPath(mod.id))}#verse`,
      name,
      alternateName: mod.subtitle,
      headline: mod.subtitle ?? name,
      description: mod.commentary.meaning,
      url: absoluteUrl(shlokaPath(mod.id)),
      inLanguage: ["sa", "en"],
      learningResourceType: ["verse", "translation", "commentary"],
      educationalUse: ["chanting", "memorization", "study"],
      text: `${mod.lines.map((l) => l.deva).join("\n")}\n\n${mod.lines.map((l) => l.iast).join("\n")}`,
      position: mod.number ?? 0,
      isPartOf: STOTRA,
      teaches: mod.namas.map((n) => `${n.iast} (${n.deva}): ${n.gloss}`),
    },
    {
      "@context": "https://schema.org",
      ...breadcrumbs([
        ["Lalitā Sahasranāma", "/"],
        ["Shlokas", "/shlokas"],
        [mod.number === null ? "Dhyāna" : `Shloka ${mod.number}`, shlokaPath(mod.id)],
      ]),
    },
  ];
}

export default async function ShlokaPage({ params }: { params: Promise<{ id: string }> }) {
  const { id } = await params;

  let mod;
  try {
    mod = getModule(id);
  } catch {
    notFound();
  }

  const { prev, next } = getNeighbours(id);
  const entries = getModuleSummaries().map(toEntry);
  const classical = commentaryFor(mod.namas);
  const share = shlokaShare(mod);
  const spellings = verseSpellings(mod.lines, mod.number);

  return (
    <>
      <JsonLd data={shlokaJsonLd(mod)} />
      <ShlokaNav currentId={mod.id} entries={entries} />

      <div className="relative">
        <ShlokaArt id={mod.id} namas={mod.namas} />

        <article className="mx-auto max-w-6xl px-4 pb-16 sm:px-6">
          <header className="flex items-center gap-5 pb-8 pt-8 sm:gap-7 sm:pb-10 sm:pt-12">
            <span
              aria-hidden
              className="deva flex h-[4.5rem] shrink-0 items-center text-[4rem] leading-none text-sindura sm:h-24 sm:text-[5.5rem]"
            >
              {mod.number === null ? "ॐ" : toDevanagariDigits(mod.number)}
            </span>
            <span aria-hidden className="h-16 w-px shrink-0 bg-line-strong sm:h-20" />
            <h1 className="min-w-0">
              <span className="eyebrow block text-ink-faint">
                <span className="whitespace-nowrap">{mod.title}</span>
                {mod.namaRange && (
                  <>
                    <span aria-hidden className="mx-2 text-gold">◆</span>
                    <span className="sr-only">, </span>
                    <span className="whitespace-nowrap">
                      Names {mod.namaRange[0]}&ndash;{mod.namaRange[1]}
                    </span>
                  </>
                )}
                <span className="sr-only">: </span>
              </span>
              <span className="display mt-2 block text-balance text-[2.1rem] italic leading-[1.08] text-ink sm:text-[3.25rem]">
                {mod.subtitle ?? mod.title}
              </span>
            </h1>
          </header>

          <VerseReader module={mod} chant={<ChantBar timing={mod.chant} label={mod.title} />}>
            <VerseDisclosure>
              <SectionHeading eyebrow="Pāṭha">The verse as text</SectionHeading>
              <p className="mb-5 text-[1.05rem] leading-relaxed text-ink-muted print:hidden">
                To copy into your notes, print, or read in the script you grew up with. Every copy carries
                a link back here.
              </p>
              <VerseText
                spellings={spellings}
                source={`${shlokaName(mod)} of the Lalitā Sahasranāma · ${absoluteUrl(shlokaPath(mod.id))}`}
              />
            </VerseDisclosure>
          </VerseReader>

          <div className="mt-8 max-w-3xl space-y-12">
            {mod.commentary.meaning && (
              <section>
                <SectionHeading eyebrow="Artha">Meaning</SectionHeading>
                <p className="text-[1.2rem] leading-[1.7] text-ink first-letter:float-left first-letter:mr-2.5 first-letter:mt-1 first-letter:font-serif first-letter:text-[3.6rem] first-letter:leading-[0.8] first-letter:text-sindura">
                  {mod.commentary.meaning}
                </p>
                <ShareBar share={share} label={`Share ${mod.number === null ? "the dhyāna" : "this shloka"}`} className="mt-7 print:hidden" />
              </section>
            )}

            {mod.namas.length > 0 && (
              <section>
                <SectionHeading eyebrow="Nāmāni" count={mod.namas.length}>
                  The names in this shloka
                </SectionHeading>
                <NamaList namas={mod.namas} commentaryIndices={classical.passages.map((p) => p.index)} />
              </section>
            )}

            <FurtherStudy sections={studySections(mod, classical)} />
          </div>

          <Divider className="mb-8 mt-12 print:hidden" />

          <nav aria-label="Continue reading" className="grid grid-cols-1 gap-3 sm:grid-cols-2 print:hidden">
            {prev ? <NeighbourLink summary={prev} direction="prev" /> : <span className="hidden sm:block" />}
            {next && <NeighbourLink summary={next} direction="next" />}
          </nav>
        </article>
      </div>
    </>
  );
}

// Short cues for drills whose instructions span several long sentences.
const practiceCues: Record<string, string> = {
  "001": "Three, five, eight syllables. Breathe after the third name.",
  "020": "Learn the first name in four pieces — śiñjāna, maṇimañjīra, maṇḍita, śrīpadāmbujā. Then run them together in one breath.",
  "064": "In Saṃhāriṇī, let the nasal sound flow into the h. Keep the lips open.",
};

/** Prefer complete sentences from the notes. In a few verses the opening
 * introduces a difficulty and the drill itself comes a sentence or two later. */
function practiceTip(id: string, notes: string) {
  if (practiceCues[id]) return practiceCues[id];
  const [first, second, third] = notes.trim().split(/(?<=[.!?])\s+/);
  if (!second) return;
  if (["034", "050", "088", "123", "124", "127", "130", "182"].includes(id)) return third;
  if (["002", "100", "112", "150", "161"].includes(id)) return second;

  const pair = first + " " + second;
  if (pair.length <= 270) return third ? pair : undefined;
  return first.length >= 130 ? first : second;
}

function studySections({ id, kind, commentary, references }: StudyModule, classical: ReturnType<typeof commentaryFor>) {
  const { history, reflections, practice, crossReferences } = commentary;
  const sections: StudySection[] = [];

  if (kind === "dhyana" || classical.passages.length) {
    sections.push({
      id: "bhaskararaya",
      eyebrow: "Bhāṣya",
      title: commentaryTitle,
      preview: kind === "dhyana"
        ? "On the first meditation, Sindūrāruṇa vigrahāṃ"
        : "R. Ananthakrishna Sastry’s English translation, 1925",
      content: kind === "dhyana" ? <DhyanaCommentary /> : <Bhaskararaya commentary={classical} numbered />,
    });
  }

  if (history) {
    sections.push({
      id: "history",
      eyebrow: "Itihāsa",
      title: "History and background",
      preview: id === "001"
        ? "Agastya’s request to Hayagrīva."
        : history.split(/(?<=[.!?])\s+/, 1)[0],
      content: <Prose text={history} />,
    });
  }

  if (reflections) {
    sections.push({
      id: "reflections",
      eyebrow: "Manana",
      title: "Further reflections",
      preview: id === "001" ? "A modern reading of kuṇḍalinī’s awakening." : reflections.split(/(?<=[.!?])\s+/, 1)[0],
      content: (
        <>
          <p className="mb-5 text-[1rem] italic leading-relaxed text-ink-muted">
            Readings that go beyond the classical commentary, offered for contemplation rather
            than as tradition.
          </p>
          <Prose text={reflections} />
        </>
      ),
    });
  }

  if (practice) {
    sections.push({
      id: "practice",
      eyebrow: "Sādhanā",
      title: "For practice",
      preview: practiceTip(id, practice) ?? practice,
      content: <Prose text={practice} />,
    });
  }

  if (crossReferences?.length) {
    sections.push({
      id: "passages",
      eyebrow: "Sambandha",
      title: "Related passages",
      count: crossReferences.length,
      preview: crossReferences.slice(0, 2).map((x) => x.source.split(" (")[0]).join(" · "),
      content: (
        <div className="space-y-10">
          {crossReferences.map((x, i) => (
            <figure key={i} className="border-l-2 border-sindura/50 pl-5 sm:pl-6">
              <figcaption className="eyebrow mb-3 text-sindura">{x.source}</figcaption>
              {x.deva && <p className="deva mb-0.5 text-xl text-ink">{x.deva}</p>}
              {x.iast && <p className="iast mb-3 text-[1.02rem] text-ink-faint">{x.iast}</p>}
              <blockquote className="display text-[1.2rem] leading-relaxed text-ink">
                {x.translation}
              </blockquote>
              <p className="mt-3 text-[1rem] italic leading-relaxed text-ink-muted">
                {x.relevance}
              </p>
            </figure>
          ))}
        </div>
      ),
    });
  }

  if (references.length) {
    sections.push({
      id: "sources",
      eyebrow: "Ādhāra",
      title: "Sources and further study",
      count: references.length,
      preview: references[0].title,
      content: <ReferenceList references={references} />,
    });
  }

  return sections;
}

function NeighbourLink({
  summary,
  direction,
}: {
  summary: ModuleSummary;
  direction: "prev" | "next";
}) {
  const isPrev = direction === "prev";
  return (
    <Link
      href={`/shloka/${summary.id}`}
      prefetch="auto"
      className={cn(
        "group flex min-w-0 items-center gap-4 rounded-sm border border-line bg-surface-1/40 px-5 py-4 transition-colors hover:border-line-strong hover:bg-surface-1",
        !isPrev && "flex-row-reverse text-right",
      )}
    >
      {isPrev ? (
        <ArrowLeft size={18} className="shrink-0 text-sindura transition-transform group-hover:-translate-x-1" />
      ) : (
        <ArrowRight size={18} className="shrink-0 text-sindura transition-transform group-hover:translate-x-1" />
      )}
      <span className="min-w-0 flex-1">
        <span className="eyebrow block text-ink-faint">
          {isPrev ? "Previous" : "Next"} &middot; {summary.title}
        </span>
        {summary.subtitle && (
          <span className="display mt-1 block truncate text-lg italic text-ink">
            {summary.subtitle}
          </span>
        )}
      </span>
    </Link>
  );
}
