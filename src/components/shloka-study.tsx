"use client";

import { useState, type ReactNode } from "react";
import { ChevronDown } from "lucide-react";

import { SectionHeading } from "@/components/ornament";
import { cn } from "@/lib/utils";

const toggleStyle =
  "inline-flex min-h-11 scroll-mt-16 cursor-pointer items-center gap-2 rounded-sm font-sans text-sm font-medium text-ink-muted hover:text-sindura focus-visible:outline-2 focus-visible:outline-offset-2 print:hidden";

export function VerseDisclosure({ children }: { children: ReactNode }) {
  const [open, setOpen] = useState(false);
  return (
    <div id="verse-text" className="mt-1 scroll-mt-20">
      <button
        type="button"
        className={toggleStyle}
        aria-expanded={open}
        aria-controls="verse-scripts"
        onClick={() => setOpen(!open)}
      >
        <ChevronDown aria-hidden size={15} className={cn("text-sindura", open && "rotate-180")} />
        Copy verse &amp; other scripts
      </button>
      <div id="verse-scripts" className={cn("pt-2 print:block", !open && "hidden")}>
        {children}
      </div>
    </div>
  );
}

export function Practice({ tip, children }: { tip?: string; children: ReactNode }) {
  const [open, setOpen] = useState(false);
  return (
    <section>
      <div className="flex flex-wrap items-center justify-between gap-x-3">
        <SectionHeading eyebrow="Sādhanā">For practice</SectionHeading>
        {tip && (
          <button
            type="button"
            className={toggleStyle}
            aria-expanded={open}
            aria-controls="practice-notes"
            onClick={() => setOpen(!open)}
          >
            {open ? "Show less" : "Full practice notes"}
            <ChevronDown aria-hidden size={16} className={cn("text-sindura", open && "rotate-180")} />
          </button>
        )}
      </div>
      {tip && !open && <p className="text-pretty text-[1.075rem] leading-[1.75] text-ink-muted print:hidden">{tip}</p>}
      <div id="practice-notes" className={cn("print:block", tip && !open && "hidden")}>
        {children}
      </div>
    </section>
  );
}

export interface StudySection {
  id: string;
  eyebrow: string;
  title: string;
  count?: number;
  preview: string;
  content: ReactNode;
}

export function FurtherStudy({ sections }: { sections: StudySection[] }) {
  const [open, setOpen] = useState<string[]>([]);
  if (!sections.length) return null;
  const allOpen = open.length === sections.length;

  return (
    <section aria-labelledby="further-study">
      <div className="mb-3 flex flex-wrap items-center justify-between gap-x-3">
        <h2 id="further-study" className="display text-[1.75rem] leading-tight text-ink sm:text-[2rem]">
          Further study
        </h2>
        {sections.length > 1 && (
          <button
            type="button"
            className={toggleStyle}
            aria-controls={sections.map((s) => s.id).join(" ")}
            onClick={() => setOpen(allOpen ? [] : sections.map((s) => s.id))}
          >
            {allOpen ? "Collapse all" : "Expand all"}
          </button>
        )}
      </div>
      <div className="divide-y divide-line border-y border-line-strong">
        {sections.map(({ id, eyebrow, title, count, preview, content }) => {
          const expanded = open.includes(id);
          return (
            <div key={id}>
              <h3 className="break-after-avoid">
                <button
                  type="button"
                  aria-expanded={expanded}
                  aria-controls={id}
                  aria-describedby={expanded ? undefined : id + "-preview"}
                  onClick={() => setOpen(expanded ? open.filter((item) => item !== id) : [...open, id])}
                  className="group flex w-full scroll-mt-16 cursor-pointer items-center gap-3 py-5 text-left focus-visible:outline-2 focus-visible:outline-offset-2"
                >
                  <span className="min-w-0 flex-1">
                    <span className="eyebrow mb-1 flex items-center gap-2 text-sindura">
                      <span aria-hidden className="h-px w-6 bg-sindura/60" />
                      {eyebrow}
                    </span>
                    <span className="display block text-[1.35rem] leading-tight text-ink group-hover:text-sindura sm:text-2xl">
                      {title}
                      {count !== undefined && (
                        <span className="numerals ml-2 text-lg text-ink-muted">({count})</span>
                      )}
                    </span>
                    {!expanded && (
                      <span id={id + "-preview"} aria-hidden className="mt-1 block truncate text-base text-ink-muted print:hidden">
                        {preview}
                      </span>
                    )}
                  </span>
                  <ChevronDown aria-hidden size={18} className={cn("shrink-0 text-sindura print:hidden", expanded && "rotate-180")} />
                </button>
              </h3>
              <div id={id} className={cn("pb-7 print:block", !expanded && "hidden")}>
                {content}
              </div>
            </div>
          );
        })}
      </div>
    </section>
  );
}
