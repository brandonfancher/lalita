"use client";

import { useLayoutEffect, useRef, type ReactNode } from "react";
import { ChevronDown } from "lucide-react";

import { readPreference, writePreference } from "@/lib/browser-preferences";
import { cn } from "@/lib/utils";

const toggleStyle =
  "min-h-11 scroll-mt-16 cursor-pointer items-center gap-2 rounded-sm font-sans text-sm font-medium text-ink-muted hover:text-sindura focus-visible:outline-2 focus-visible:outline-offset-2 print:hidden";

export interface StudySection {
  id: "bhaskararaya" | "history" | "reflections" | "practice" | "passages" | "sources";
  eyebrow: string;
  title: string;
  count?: number;
  preview: string;
  content: ReactNode;
}

// Leave the native open state to the browser, including before hydration and
// without JS. Only restore preferences after React has matched the static HTML.
function Disclosure({ id, children }: { id: StudySection["id"] | "verse-text"; children: ReactNode }) {
  const ref = useRef<HTMLDetailsElement>(null);
  const key = "shloka.disclosure." + id;

  useLayoutEffect(() => {
    if (ref.current && readPreference(key) === "open") ref.current.open = true;
  }, [key]);

  return (
    <details
      id={id}
      ref={ref}
      className="shloka-disclosure group scroll-mt-20"
      onToggle={(event) => writePreference(key, event.currentTarget.open ? "open" : null)}
    >
      {children}
    </details>
  );
}

export function VerseDisclosure({ children }: { children: ReactNode }) {
  return (
    <Disclosure id="verse-text">
      <summary className={toggleStyle + " mt-1 flex w-fit list-none"}>
        <ChevronDown aria-hidden size={15} className="text-sindura group-open:rotate-180" />
        Copy verse &amp; other scripts
      </summary>
      <div id="verse-scripts" className="pt-2">{children}</div>
    </Disclosure>
  );
}

export function FurtherStudy({ sections }: { sections: StudySection[] }) {
  const list = useRef<HTMLDivElement>(null);
  const expand = useRef<HTMLButtonElement>(null);
  const collapse = useRef<HTMLButtonElement>(null);
  if (!sections.length) return null;

  function setAll(open: boolean) {
    // Native toggle events persist only the sections present in this list.
    list.current?.querySelectorAll<HTMLDetailsElement>(":scope > details").forEach((section) => {
      section.open = open;
    });
    // The action just used disappears. Keep keyboard focus on its counterpart.
    (open ? collapse : expand).current?.focus({ preventScroll: true });
  }

  return (
    <section aria-labelledby="further-study" className="study">
      <div className="mb-3 flex flex-col items-start sm:flex-row sm:items-center sm:justify-between">
        <h2 id="further-study" className="display text-[1.75rem] leading-tight text-ink sm:text-[2rem]">
          Further study
        </h2>
        <div className="study-actions flex gap-5 print:hidden">
          <button
            type="button"
            className={toggleStyle}
            aria-controls="study-sections"
            ref={expand}
            onClick={() => setAll(true)}
          >
            Expand all
          </button>
          <button
            type="button"
            className={toggleStyle}
            aria-controls="study-sections"
            ref={collapse}
            onClick={() => setAll(false)}
          >
            Collapse all
          </button>
        </div>
      </div>
      <div ref={list} id="study-sections" className="divide-y divide-line border-y border-line-strong">
        {sections.map(({ id, eyebrow, title, count, preview, content }) => (
          <Disclosure key={id} id={id}>
            <summary className="grid w-full scroll-mt-16 break-after-avoid cursor-pointer list-none grid-cols-[minmax(0,1fr)_auto] items-center gap-x-3 py-5 text-left focus-visible:outline-2 focus-visible:outline-offset-2">
              <span className="eyebrow mb-1 flex items-center gap-2 text-sindura">
                <span aria-hidden className="h-px w-6 bg-sindura/60" />
                {eyebrow}
              </span>
              <h3 className="display text-[1.35rem] leading-tight text-ink sm:text-2xl">
                {title}
                {count !== undefined && (
                  <span className="numerals ml-2 text-lg text-ink-muted">({count})</span>
                )}
              </h3>
              <span
                className={cn(
                  "mt-1 text-base text-ink-muted group-open:hidden print:hidden",
                  id === "practice" ? "line-clamp-2 sm:line-clamp-1" : "truncate",
                )}
              >
                {preview}
              </span>
              <ChevronDown aria-hidden size={18} className="col-start-2 row-span-3 row-start-1 text-sindura group-open:rotate-180 print:hidden" />
            </summary>
            <div className="pb-7">{content}</div>
          </Disclosure>
        ))}
      </div>
    </section>
  );
}
