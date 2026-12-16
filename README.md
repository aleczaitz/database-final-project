# Customer feedback database

CS 452 final project, Fall 2026. Alec Zaitz.

Vuely records its customer calls in Attio, our CRM. This project copies every call transcript into Postgres and uses AI to pull out what customers ask for in their own words. We can [ask the chat](#what-happens-when-i-ask-a-question) about a specific topic or see which features customers request most often. Each answer points back to the calls and notes it used.

[Initial design](initial-design.md) · [Hours log](log.md)

## Demo

[![The Call insights page in Vuely's admin app](demo.gif)](demo.mp4)

Click for the full 32-second video. It asks the chat a question, shows the answer with its sources, asks a follow-up, then opens the ranked list and who asked for the top request. The page, the search and the grouping are the real ones. The calls are made up ([demo-data.sql](demo-data.sql)), because real customer calls can't go in a public repo.

## Why this project interests me

I work at Vuely, where we build software for sign companies. We have 557 recorded customer calls and nobody has time to listen to them again, so we decide what to build from memory.

I want that decision to come from the calls: a list of what to build, ranked by how many customers asked and how badly they need it, with their own words as proof. The team will keep using this after the class, so I built it inside our real product.

## How it works

```mermaid
flowchart LR
  A[Attio CRM<br/>calls and notes] -->|loader, read only| B[(Postgres on Neon)]
  B --> C[Passages<br/>150 to 220 words]
  C --> D[AI reads each call]
  D -->|kept only if its quote<br/>is in the transcript| E[Insights]
  C --> F[Embeddings]
  E --> F
  F --> G[Search by keyword<br/>and by meaning]
  F --> H[Group the same request<br/>across calls]
  G --> I[Call insights page<br/>in the admin app]
  H --> I
```

Each step is a command that can run again without making duplicates.

### What happens when I ask a question?

The calls are already in Postgres when I hit send. The first AI model reads my question and up to three previous exchanges. It returns a JSON plan with a search mode, topic and filters. For example, “last month” becomes `since_days = 30`. My code checks the plan and passes the values into SQL I've already written.

```mermaid
---
config:
  flowchart:
    rankSpacing: 28
    nodeSpacing: 30
    padding: 10
    wrappingWidth: 300
---
flowchart TD
  Q["My question + recent chat"] --> P["AI picks a query type and filters<br/>The app checks the JSON plan"]
  P -->|Topic search| T["Embed “offline surveys” once<br/>Search insights and passages"]
  T --> K["2 keyword queries<br/>Match words with @@<br/>Rank with ts_rank"]
  T --> V["2 vector queries<br/>Use pgvector to sort<br/>by cosine distance"]
  K --> F["The app combines rankings by row ID<br/>Up to 7 insights and 3 passages"]
  V --> F
  P -->|Feature ranking| G["Select active insights where<br/>type = 'feature_request'"]
  G --> C["GROUP BY head_id<br/>COUNT(DISTINCT company_key)"]
  C --> R["Rank by company count<br/>One example per group, up to 12"]
  F --> S["The app sends the question,<br/>numbered sources and any totals"]
  R --> S
  S --> A["A second model answers from the<br/>evidence and cites its sources"]
```

**“What do shops say about offline surveys?”** The planner picks `search` and extracts the topic `offline surveys`. With no filters, the app runs **four searches in parallel**. It runs [both queries](#two-searches-both-in-postgres) on each of two tables, `cs_customer_insights` and `cs_call_passages`. Keyword search can match “surveys.” Vector search can connect “offline” to “no cell service,” the words Demo shop 2 used at **8:50** in the [sample transcript](demo-data.sql#L23-L24).

**“What are the most requested features?”** The planner picks `grouped` and filters for feature requests. Postgres groups matching insights by their shared request ID (`head_id`) and counts each company once per group. In the demo, five calls mention monument sign mockups, but two are from the same shop. That's **four companies**.

**How does the AI know what to cite?** The app numbers the results. I ask a second model to use only those sources and any database totals, cite each claim and say when the evidence falls short. When it writes `[1]`, the chat links to the first source. If nothing matches, the app skips the second model entirely.

### What the database stores

```mermaid
erDiagram
  cs_calls ||--o| cs_call_transcripts : "raw transcript"
  cs_calls ||--o{ cs_call_passages : "cut into"
  cs_calls ||--o| cs_insight_runs : "read once by AI"
  cs_attio_notes ||--o| cs_insight_runs : "read once by AI"
  cs_insight_runs ||--o{ cs_customer_insights : "wrote"
  cs_call_passages ||--o{ cs_customer_insights : "source passage"
  cs_customer_insights ||--o{ cs_customer_insights : "grouped into"

  cs_calls {
    uuid id PK
    varchar attio_recording_id UK
    varchar attio_company_id
    timestamptz started_at
    jsonb raw_meeting
  }
  cs_call_transcripts {
    uuid call_id PK, FK
    jsonb raw "one word per item, as Attio returned it"
  }
  cs_call_passages {
    uuid id PK
    uuid call_id FK
    int seq "unique with call_id"
    real start_sec
    text text "Speaker: what they said"
    vector embedding "1,536 numbers"
    tsvector search "generated from text"
  }
  cs_attio_notes {
    uuid id PK
    varchar attio_note_id UK
    text content
    vector embedding
  }
  cs_insight_runs {
    uuid id PK
    uuid call_id FK "unique"
    uuid note_id FK "unique"
    varchar model
    int insights_dropped "quote not in the source"
    jsonb raw_output
  }
  cs_customer_insights {
    uuid id PK
    uuid source_call_id FK
    uuid source_passage_id FK
    varchar type "feature_request, bug, workflow_pain and 3 more"
    text text "one sentence written by AI"
    text quote "the customer's words"
    varchar in_product "yes, no or unclear"
    varchar urgency "blocker, wants or mention"
    uuid grouped_into_insight_id FK
    vector embedding
    tsvector search "generated from text and quote"
  }
```

| Loaded | Rows |
|---|---|
| Calls, from 215 companies | 557 |
| Transcripts | 464 |
| Passages | 18,573 |
| Notes | 2,031 |
| Insights | 8,204 |

Of the insights, 1,724 are things to build: what the product doesn't do yet, plus bugs.

## Two searches, both in Postgres

The SQL below shows simplified versions of the top-10 passage queries I used in the comparison. In the chat, each search can return up to 10 insights and 4 passages before the app combines the rankings. The chat also gives keyword matches a bonus when they contain all the search terms.

**Keyword** uses full-text search on a generated `tsvector` column with a GIN index. `plainto_tsquery` wants every word of the question in the row, which found nothing for a full sentence, so the query swaps each `&` for `|` and lets `ts_rank` sort.

```sql
select id, ts_rank(search, q.query) as score
from cs_call_passages
cross join (
  select replace(plainto_tsquery('english', $1)::text, ' & ', ' | ')::tsquery as query
) q
where search @@ q.query
order by score desc limit 10;
```

**Meaning** uses pgvector. Each row has an embedding from OpenAI's `text-embedding-3-small`, the model from the class RAG assignment, and an HNSW index finds the nearest rows.

```sql
select id, 1 - (embedding <=> $1::vector) as score
from cs_call_passages
order by embedding <=> $1::vector limit 10;
```

### Which is better?

I tested both on two passage sizes: the stored 150 to 220 words, and a 100-word cut of the same transcripts.

**Test 1, find a known passage.** I used each insight's sentence as the question and checked whether the search returned the passage that holds its quote. 2,000 insights.

| Search | Passage size | First result | In first 10 |
|---|---|---|---|
| Keyword | 150 to 220 words | 21.3% | 41.1% |
| Meaning | 150 to 220 words | 9.0% | 21.6% |
| Keyword | about 100 words | 19.3% | 37.5% |
| Meaning | about 100 words | 10.6% | 24.3% |

**Test 2, answer a plain question.** I wrote 15 questions the team would ask, and a small model marked each of the first 5 results on topic or not.

| Search | Passage size | On topic, out of 5 |
|---|---|---|
| Keyword | 150 to 220 words | 1.40 |
| Meaning | 150 to 220 words | 1.80 |
| Keyword | about 100 words | 1.13 |
| Meaning | about 100 words | 2.20 |

Keyword search found the exact passage twice as often. Search by meaning returned more results that were on topic. Smaller passages helped meaning and hurt keyword in both tests. For topic questions, the chat combines the two rankings using reciprocal rank fusion. A row near the top of both lists gets credit from both and appears only once.

Test 1 leans toward keyword search, because AI wrote each insight sentence while reading that passage and the two share rare words.

## Grouping the same request

Each repeat of a request points at one head insight through `grouped_into_insight_id`. The insight with the most others within 0.77 cosine similarity becomes a head, then the next among those left, and every other insight joins its nearest head. A group's size is the number of different companies in it, so one talkative customer can't push a request up the list.

641 groups hold 2,091 of the 8,204 insights. I picked 0.77 by reading sample pairs at each similarity level. Near that number, about 11 of 12 pairs ask for the same thing.

## What I learned

1. **Keyword search and vector search fail in different ways.** I expected vector search to win everything. It lost 2 to 1 at finding a known passage and won on open questions, so I kept both.
2. **Passage size is a trade.** The class RAG assignment stored one row per sentence. I measured two sizes and the two searches wanted opposite things. I keep the raw word-level transcripts so I can cut passages again without calling Attio.
3. **An approximate index is a trade too.** For 100 lookups the HNSW index took 212 ms and an exact scan took 10.2 seconds. The index found 30 of the 34 right answers the exact scan found.
4. **Make the AI show its evidence, then check it in code.** Every insight carries a quote, and it is kept only if those words are in the transcript. That check threw out 113 insights.
5. **Don't trust labels in someone else's data.** Attio labels a customer with our teammate's name when they share a microphone. A rule that dropped quotes labeled as staff threw out 11 real customer quotes in the first 10 calls.
6. **A similarity cutoff under-counts.** The same request worded two ways can land in two groups, so I read each count as "at least this many".

## AI in the project

- **Reading calls.** `gpt-6.2-sol` reads one call per request and returns insights in a fixed JSON shape. It read 464 transcripts and 250 notes in 24 minutes for about $18.
- **Embeddings.** About 9.4 million tokens for about $0.20.
- **Answering questions.** `gpt-5.6-luna` plans the query. A topic search without filters returns up to 7 insights and 3 transcript passages. A ranking returns totals and examples from up to 12 groups. I ask `gpt-6.2-sol` to answer only from that evidence and cite the sources it uses.
- **Grading.** A small model graded the 287 results in test 2.

## How I used AI to build it

I built this with Claude Code, an AI coding agent. I split the work into 7 issues. For each one the agent read the code, came back with a short plan and the decisions that were mine, and built after I answered.

My decisions shaped the database: build inside our admin app, cut passages at speaker turns, skip 1,773 auto-logged dialer notes, record whether the product already does each thing, and count a group by companies. The agent wrote the code and ran it on a copy of the database.

I didn't take its word for results. Every schema change ran twice to prove a rerun is safe, the quote check runs in code, and the search comparison exists because "vector search is better" was a guess until it was measured.

## Failover, scaling, performance, authentication, concurrency

- **Failover.** The tables live in Vuely's Postgres on Neon, which can restore to an earlier point in time. Attio stays the source of truth, so a lost copy can be rebuilt: the loader refills calls and passages, and the AI steps redo the rest for about $18. All of this ran on a Neon child branch and is not in production yet.
- **Scaling.** Embeddings are most of the size, about 6 KB a row. A year of calls takes under 1 GB. Grouping compares every insight to every other one in memory, which is fine at 8,204 and won't be at a few hundred thousand. The fix is to ask the HNSW index for each insight's neighbors.
- **Performance.** Both searches use an index, checked with `EXPLAIN`. The keyword column is stored, so Postgres doesn't parse 18,573 passages on every search.
- **Authentication.** The page is in our admin app and runs the staff check before it reads anything. The Attio key is read-only and lives in the macOS Keychain. No key is in any file.
- **Concurrency.** The loader works on 4 meetings at a time and backs off on a 429. A transcript and its passages are written in one transaction. Every write is `INSERT ... ON CONFLICT DO UPDATE` on the Attio ID, so a rerun can't make duplicates. Grouping replaces the old groups in one transaction.

## What's next

- Match each Attio company to its Vuely account, so a request can be weighed by who asked.
- Check the AI's reading against calls I label by hand.
- Merge groups that a similarity cutoff keeps apart.

## Privacy

Real call data stays in a private database, and the code lives in Vuely's private repository. The queries, tables and numbers above are the real ones.
