# Project log

| Date | What | Hours |
|---|---|---|
| 11/18/2026 | Explored project ideas with AI: a sign code atlas, a city sign permit warehouse and a customer feedback database. Researched the sign industry and our Attio call data. Picked the customer feedback database. | 2 |
| 11/19/2026 | Wrote the initial design: goals, ERD, system design and daily goals. Chose Postgres with pgvector, and left Neo4j as a stretch goal. | 3 |
| 12/8/2026 | Decided to build the project inside Vuely's admin app instead of a standalone database. Checked which tables the admin app already had. Split the work into 7 issues. | 6 |
| 12/9/2026 | Started planning the loader. Decided calls get a new table instead of reusing an old one. | 5 |
| 12/10/2026 | Designed the tables for calls, transcripts, passages and notes. Researched how to split transcripts for search and chose passages of 150 to 220 words cut at speaker turns. Wrote the loader and loaded 557 calls, 18,573 passages and 2,031 notes. A second run added nothing. Had AI read every call and note into 8,204 insights, each kept only if its quote is in the transcript. Added keyword search and search by meaning, grouped the same request across calls, and measured both searches on two passage sizes. Added a Call insights page to the admin app, then turned its search into a chat that answers from both searches and cites the calls it used. Made a demo on made-up calls and wrote the report. | 8 |
| Across the project | Collaboration. Talked with Vuely's customer success lead about what would help him, and with the other developer about how to build it. Traded feedback with classmates on the in-class presentation day. Read and commented on other students' projects. | 4 |
| Total | | 28 |
