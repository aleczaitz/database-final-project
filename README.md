# Customer feedback database

CS 452 final project, Fall 2026. Alec Zaitz.

Vuely records its sales and customer calls in Attio, our CRM. This project copies every call transcript and note into Postgres so the team can search them and pull out what customers ask for.

The plan I started from is in [initial-design.md](initial-design.md). My hours are in [log.md](log.md).

## Tables so far

```mermaid
erDiagram
  cs_calls ||--o| cs_call_transcripts : "has raw transcript"
  cs_calls ||--o{ cs_call_passages : "cut into"
  cs_calls }o..o{ cs_attio_notes : "same Attio meeting, no foreign key"

  cs_calls {
    uuid id PK
    varchar attio_recording_id UK
    varchar attio_meeting_id
    varchar attio_company_id
    text title
    timestamptz started_at
    timestamptz ended_at
    text recording_url
    jsonb raw_meeting
    jsonb raw_recording
  }
  cs_call_transcripts {
    uuid call_id PK, FK
    jsonb raw "every page Attio returned, one word per item"
    timestamptz fetched_at
  }
  cs_call_passages {
    uuid id PK
    uuid call_id FK
    int seq "unique with call_id"
    real start_sec
    real end_sec
    text text "Speaker: what they said"
    int word_count
  }
  cs_attio_notes {
    uuid id PK
    varchar attio_note_id UK
    varchar parent_object
    varchar parent_record_id
    varchar attio_meeting_id
    text title
    text content
    varchar author_type
    varchar author_id
    timestamptz noted_at
    jsonb raw
  }
```

## What's loaded

| Table | Rows |
|---|---|
| `cs_calls` | 555 |
| `cs_call_transcripts` | 462 |
| `cs_call_passages` | 18,512 |
| `cs_attio_notes` | 2,031 |

A second run of the loader took 184 seconds and added 0 rows to every table.

## Design decisions

**Built inside Vuely's admin app.** The initial design left this open. A standalone database would have been simpler for class, but the team would have had to move it later to use it. The tables live in Vuely's main Postgres database on Neon, and I built them on a Neon child branch so nothing touched the shared database.

**Attio stays the source of truth.** The database holds a copy. Each table has a unique column for the Attio ID, and the loader writes with `INSERT ... ON CONFLICT DO UPDATE` on that column. Running it again updates rows in place and never adds a duplicate.

**One row per recording, not per meeting.** A meeting in Attio can have more than one recording. 555 recordings came from 526 meetings.

**Raw responses go in `jsonb` columns.** Each call keeps the meeting and recording exactly as Attio returned them, and each transcript keeps every page of the word-level response. If I change how I cut passages, I can cut them again from the stored transcript without asking Attio. This costs space: the raw transcripts take 66 MB and the passages take 21 MB.

**Search rows are passages of 150 to 220 words.** Attio returns a transcript one word at a time, with a speaker and a time for each word. A single word is useless to search and a whole 45-minute call is too broad. The loader groups words into speaker turns, then adds whole turns to a passage until it has at least 150 words. A turn that would push a passage past 220 words starts the next one. Only a turn longer than 220 words on its own gets cut, and it's cut at the end of a sentence. Passages average 161 words and none is over 220.

**A passage keeps who spoke and when.** The text reads `Speaker: what they said`, one line per speaker. Each row has its start and end time in seconds and its position in the call, so a search result can link to the moment in the recording and show the passages before and after it. Passages don't overlap.

**This differs from the class RAG assignment on purpose.** That assignment stored one row per sentence. Conference talks have one speaker and written sentences. Calls are back and forth, and a request often takes a question and an answer to make sense. I'll test a 100-word passage size against this one when I build search.

**A transcript and its passages are written in one transaction.** A stored transcript always has its passages, so the loader can skip any recording that already has a transcript.

**An empty transcript is not stored.** Attio marks 93 of the 555 recordings as complete but returns no words for them. The loader stores nothing for those, so the next run asks Attio again.

**Notes link to a meeting without a foreign key.** `cs_calls` has one row per recording, so the Attio meeting ID isn't unique there and a foreign key can't point at it. Both tables store the meeting ID as a plain column.

**The loader stays under Attio's rate limits.** It only sends GET requests, works on 4 meetings at a time, and waits as long as Attio asks when it gets a 429.

**pgvector is turned on in the same migration.** The search step adds embedding columns, and the extension has to exist first.

## Privacy

Real call data stays in a private database and never goes in this repo.
