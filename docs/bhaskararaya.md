# Bhāskararāya’s commentary

The 1,000 name entries follow R. Ananthakrishna Sastry’s English translation of
Bhāskararāya’s *Saubhāgyabhāskara* in the revised second edition of
*Lalitā Sahasranāma* (1925), printed pages 40–355. The [Kerala State Library
copy](https://archive.org/details/pli.kerala.rare.25882) is a historical
edition in the US public domain. The [source PDF](https://archive.org/download/pli.kerala.rare.25882/pli.kerala.rare.25882.pdf)
has SHA-1 `b55c65e8d765309ef41feca77c4c7e59e3fddee3`. Add 11 to a printed
page number to find its zero-based PDF page index.

These are the entries as translated. Sastry sometimes gives only a heading,
discusses names together, or shortens the Sanskrit. His note under 925
(p. 337) explicitly omits a discussion about dividing the names. Preserve
these distinctions, including notes and alternative readings, when editing.
For example, 82 gives the reading with the army and then discusses the city,
the reading used in the site’s heading.

## Opening meditation

Only the first four lines of module 000, *Sindūrāruṇa vigrahāṃ* through
*dhyāyet parāmambikām*, match the meditation at the end of the introduction.
The editions checked go on to the names without the site's other three
meditations (*Aruṇāṃ*, *Dhyāyet padmāsanasthāṃ*, *Sakuṅkumavilepanām*).
Keep the three texts in `data/dhyana-commentary.json` separate from the
name index.

- Bhāskararāya’s Sanskrit gloss follows the Nirṇaya Sāgar Press third
  edition (1927), [p. 18, verse 52](https://archive.org/details/lalita-sahasranama-with-commentary-saubhagya-bhaskara-1927-ved-mandir-nirnay-sagar-press/page/n45/mode/1up).
  It begins at माणिक्यशब्दात् after the discussion of nyāsa and runs
  through इति शिवम् ॥ ५२ ॥ before the colophon. The transcription joins
  print line breaks and adds paragraph breaks. I checked it against the
  [1935 fourth edition, p. 18](https://archive.org/details/lalita-sahasranama-with-saubhagyabhaskara-bhaskaravilasa-kavyam-wls-pansikar-1935-nsp/page/n47/mode/1up).
  On [p. 17](https://archive.org/details/lalita-sahasranama-with-commentary-saubhagya-bhaskara-1927-ved-mandir-nirnay-sagar-press/page/n44/mode/1up)
  the author reports the view that the meditation was interpolated
  (ध्यानश्लोकः प्रक्षिप्त इति वदन्ति).
- The English rendering of the gloss is a new AI-assisted translation
  for review. Both editions print पञ्चमो द्रवो in the passage on the red
  foot. The translation gives the literal “fifth fluid” and flags the
  uncertain sense. The four verses mentioned at the end belong to the
  *Paribhāṣā*.
- [Sastry 1925, p. 27](https://archive.org/details/pli.kerala.rare.25882/page/n38/mode/1up)
  translates the meditation and gives a recitation note (²), then closes
  the first kalā without translating this gloss. The separately paginated
  [Sanskrit text, p. 6](https://archive.org/details/pli.kerala.rare.25882/page/n397/mode/1up)
  numbers the verse 51 and reads त्रिणयनां. The site and the 1927 edition
  read त्रिनयनां.

## Checking an entry

1. Find its number in `data/bhaskararaya.json`. The first heading is
   unnumbered. The other printed headings run from 2 through 1000.
   The index pairs each number with the site’s IAST and a sequence of
   [printed page, top, bottom] coordinates on the 1152 × 2112 page images
   in `public/sastry-1925`. Notes can fall below later entries.
2. Check the translated heading, paragraphs and notes against the printed
   pages. The archive’s recognition data helped locate boundaries. A second
   local OCR pass helped detect discrepancies. Neither is an authority for
   the wording. Keep only checked text in `data/sastry-transcriptions.json`.
   Missing keys use inline facsimiles during review.
3. Keep the edition’s spelling and transliteration, including variants.
   Reflow lines, join words broken at line endings, normalize punctuation
   spacing, quotes and diacritics, and use a prime in S′ and s′. The reading
   text omits typographic emphasis, running heads, page furniture and the
   entry number already supplied by the site. Keep verse numbers in
   parentheses and notes at the end of their entry, with the original
   superscripts that can restart on each printed page.
4. Register explanations shared across names in `src/lib/bhaskararaya.ts`.
   Cite the paragraph under its printed heading once on a shloka and also
   include it when the reader visits a related name on its own.
5. Run `pnpm exec tsx scripts/check-bhaskararaya.ts` to verify order,
   coverage, shared passages and page references against both page types.

## Coverage and readings

The shared text covers all 1,000 numbered entries and 66 notes. Under 161
numbers the translation prints just a heading, with no separate paragraph
or note. A related explanation can still appear under a different number.
For instance, the paragraph after 814 treats both 813 and 814. No scan
is needed to read the text. The local page images remain available for
checking it and as a fallback if an entry is withdrawn for correction.

Ink and damage obscure a few readings. The reading text and captions mark
four contextual restorations separately from Sastry’s notes.

| Name | Printed page | Supplied reading |
| --- | --- | --- |
| 366 | 177 | [is] |
| 806 | 295 | [mind] |
| 819 | 299 | [Up.] |
| 824 | 301 | [the] |

A stamp crosses the end of Rājīvalochanā at 308 (p. 157). The reading
follows the visible letters and the name. A blot also touches the heading
for 360. Faint vowel marks and the typeset letter combination at 392
(p. 188) merit checking against another impression. The verse markers
follow the print. For instance, pp. 48, 62 and 99 omit markers at the ends
of verses 3, 23 and 42. Page 62 also notes that the rules for dividing
the names in verses 10–32 of the Paribhāṣā were left untranslated.
