# Retrieval-augmented generation

RAG fails in two separate places: the right passage was not retrieved, or the model misused it. Measure them separately, fix retrieval first, and never judge only the final answer.

## Order of work

1. **Read 30 to 100 end-to-end traces** ([EVALS.md](EVALS.md)). For each failure decide: was the needed passage in the retrieved set (a retrieval failure) or present and ignored or distorted (a generation failure)? Count both. Most weak RAG systems are retrieval-bound.
2. **Build a retrieval eval set**: realistic questions mapped to the chunk or chunks that answer them. Hand-written is best. Synthetic is fine for scale: for each chunk, have a model extract one fact and write a question only that fact answers, then keep only questions you rate as realistic. Add hard cases: questions that share vocabulary with several chunks but are answered by one. Validate against real user questions regularly, since synthetic sets flatter the system.
3. **Measure first-pass retrieval by recall@k** (the share of relevant chunks inside the top k), because a model can ignore noise but cannot use a missing chunk. Use MRR for single-fact lookups, precision@k or NDCG for reranking, and two-hop recall for questions needing two chunks. k is small (1 to 2) for lookups and larger (5 to 10) for synthesis.
4. **Tune retrieval, one knob at a time, against that set.** Then evaluate generation on top, with the retrieved set fixed.

## Chunking

Chunking is a hyperparameter; the same retriever scores differently across chunk settings, so grid-search it with recall@k and re-index each time.

- Start near 200 to 500 tokens with 10 to 20% overlap, then test smaller and larger. Longer chunks dilute the embedding; shorter ones lose the context that makes a sentence meaningful.
- Split on the document's own structure (headings, sections, list items, code blocks) before size. Keep tables, code and numbered procedures whole.
- Prepend the document title and section heading to each chunk before embedding, so "Refunds" is not just "Refunds".
- Store metadata with every chunk (source, section, version, date, access scope) and use it for filters.

## Retrieval

- **Hybrid beats either alone** for most corpora: keyword search (BM25) catches exact identifiers, error codes and names; embeddings catch paraphrases. Merge the two lists (reciprocal-rank fusion), then **rerank** the top 20 to 50 with a cross-encoder or reranker model and pass the best 3 to 8.
- Rewrite the query when users write fragments or follow-ups ("and for Europe?"): resolve it into a standalone question before retrieval.
- Embedding model changes need a full re-embed, since vectors from different models are not comparable. Record the model and version in the index metadata.
- Keep the index fresh: re-index on change, delete removed documents, and show the document date to the model.

## Authorization comes before retrieval

Filter by the caller's permissions inside the retrieval query (metadata filter on tenant and access scope), not after generation and never by asking the model to hide things. A chunk the user may not read must never enter the context. Documents are also an injection channel: treat retrieved text as data (see [TOOLS.md](TOOLS.md)).

## Generation and citations

- Tell the model to answer only from the supplied passages, to say when they do not contain the answer, and to cite. Abstaining is a feature: add unanswerable questions to the eval set and require the refusal.
- Number the passages and ask for the passage ids with each claim. **Verify citations in code**: every cited id must be in the retrieved set, and for high-stakes answers the quoted span must appear in the passage. A model will cite plausible ids that were never retrieved.
- Where the provider has native citations (Claude's document blocks with citations enabled return the cited text and its location), prefer them to hand-parsed ids. Check the current docs for restrictions; Claude's citations cannot be combined with `output_config.format` structured outputs, so choose one or run a second pass.
- Order and size: put the question after long passages, deduplicate near-identical chunks, and cap the context. More chunks help recall and hurt faithfulness and cost; measure the tradeoff on your set.

## Evaluating generation

Two binary checks, each with its own cases:

- **Faithful**: every claim is supported by the retrieved passages. Facts from the model's own knowledge count as failures even when true.
- **Relevant**: the answer addresses the question asked.

Read the pattern: relevant context with unfaithful answers is a generation problem (stricter instructions, fewer chunks, a better model); irrelevant context is a retrieval problem. Use a judge only after validating it ([EVALS.md](EVALS.md)).

## Report

<rag-report>
**Retrieval set:** <N> questions (<hand / synthetic split>) · recall@<k> <x>, MRR <y>
**Chunking tested:** <sizes and overlaps with recall@k>
**Generation:** faithful <x/N>, relevant <y/N>, correct abstentions <z/M>
**Citations:** <share verified in code>
**Access control:** <how the filter is enforced, test that proves it>
</rag-report>
