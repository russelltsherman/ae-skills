---
id: pattern:retrieval-augmented-generation
name: Retrieval-augmented generation
category: ml-ai
aliases: [RAG, grounded generation, retrieval-augmented LLM, retrieve-then-generate, agentic RAG]
quality-attributes: [+evolvability, +auditability, -latency, -operability, -security]
related: [element:vector-database, element:search-index, element:model-serving, pattern:change-data-capture, element:object-storage, element:workflow-engine, element:background-workers, pattern:pipes-and-filters, element:identity-provider, pattern:access-token]
alternatives: [element:search-index]
---

# Retrieval-augmented generation

## What it is

An arrangement in which an application, before calling a language model, retrieves information relevant to the user's request from a knowledge source outside the model's training data, and puts it in the prompt so the model answers from it. It has two flows. A **query flow**: an orchestrator takes the user's query, runs a search against an index, packages the top results with the query into a prompt, and returns the model's response. An **ingestion pipeline**: documents are split into chunks, enriched with metadata, converted to embeddings, and stored in that index. The term comes from Lewis et al. (2020), who combined a pre-trained generator ("parametric memory") with a dense vector index accessed by a neural retriever ("non-parametric memory").

## Problem and forces

- **The model doesn't know your data.** Its knowledge is fixed at training time and excludes private or recent information. Asked anyway, it may answer with false, outdated or generic information, confidently.
- **Retraining is the expensive way to add knowledge.** Retraining or fine-tuning a foundation model for domain-specific information costs far more than supplying the information at query time, and must be repeated as the information changes.
- **Provenance.** Users and operators need to know where an answer came from; a model answering from its parameters can't say.
- **Retrieval decides the answer.** The model can only use what retrieval returns. Chunking, enrichment, the embedding model, the index configuration and the search type (vector, full text, hybrid) all change what comes back, and each needs evaluating.
- **The index is a copy.** Source documents change, and their chunks and embeddings must be updated to match.
- **Not everyone may see everything.** The index often holds documents with different audiences; whatever is retrieved can end up in the answer.

## Use when

- An assistant, chatbot or search feature must answer from an organization's own documents, records or knowledge base.
- The underlying information changes more often than you could retrain or fine-tune a model.
- Answers must cite their sources, so users can check them.
- The knowledge spans several repositories, formats or systems, and must be answerable through one interface.
- You want to change or restrict the sources the model uses without changing the model.

## Don't use when

- Users need to find documents, not have them summarized. Return ranked results directly from `element:search-index`, and avoid generation cost, latency and the risk of a wrong synthesis.
- The task depends on a style, format or skill the model lacks, not on facts it lacks. Retrieval doesn't teach behaviour; prompt design or fine-tuning fits better.
- The answer requires exact computation over structured data (totals, joins, current balances). Query the system of record and give the model the query result, rather than retrieving text chunks that describe the data.
- The whole knowledge source is small and stable enough to include in every prompt. Skip the index and pipeline.
- Questions need multistep reasoning, dynamic choice of sources, query decomposition, or actions alongside retrieval. A fixed retrieve-then-generate pipeline can't do that; consider an agentic design in which the model invokes retrieval as a tool.

## Trade-offs

- **Gains:**
  - Domain and organization-specific answers without retraining the model.
  - Knowledge stays current by updating the index, not the model.
  - Answers can include citations to the retrieved sources.
  - Developers control which sources the model draws on, can restrict sensitive sources by authorization level, and can trace a wrong answer to the document that caused it.
- **Costs:**
  - **An extra step in every request.** Embedding the query and searching add latency before generation starts, and retrieved text enlarges the prompt.
  - **An ingestion pipeline to run:** chunking, enrichment and embedding for every document, plus re-processing when documents or the embedding model change.
  - **Many interacting design choices,** each of which needs evaluation on representative documents and queries, both step by step and end to end.
  - **A new path to sensitive data.** Anything indexed can be quoted to whoever asks unless retrieval enforces access.
- **Design choices in the arrangement:**
  - **Retrieval store.** Vectors in `element:vector-database`, or vector fields in `element:search-index` alongside full-text search; read those entries to choose. Hybrid (vector plus full-text) search combines meaning with exact terms such as product codes and names.
  - **Chunking.** Chunks should each hold one idea. Fixed-size, sentence-based, layout-aware and model-assisted approaches suit different document structures. Chunks too small lose context; chunks too large dilute relevance and fill the prompt.
  - **Enrichment.** Metadata on each chunk (title, summary, keywords, source, date, access labels) enables filters and better ranking.
  - **Embedding model.** It significantly affects vector search relevance. Queries and chunks must be embedded with the same model and version.
  - **Freshness.** Update documents and their embeddings asynchronously, either by periodic batch runs or by processing changes as they happen (`pattern:change-data-capture`); the choice sets how stale answers can be.
  - **Access control.** Store each chunk's permissions with it, filter retrieval server-side by the caller's identity, and never rely on the prompt to withhold content.
  - **Standard vs agentic.** A standard pipeline runs one fixed search; an agentic design lets the model decide whether, where and how many times to search, at the cost of predictability and extra model calls.

## Failure modes

- **Retrieval misses, model answers anyway.** The relevant chunk isn't retrieved, and the model fills the gap from its training data or invents an answer. Measure retrieval separately from generation, using a set of test queries with known relevant documents, and instruct the model to say when the context doesn't contain the answer.
- **Chunks lose meaning.** A table, list or clause split across chunks, or a chunk without its document title, is retrieved without the context that makes it correct.
- **Stale or deleted content served.** The source changed or was deleted, but its chunks remain in the index, so answers quote superseded policy. Drive updates and deletes from source changes, and monitor index lag.
- **Permission leak.** A query retrieves chunks the user isn't allowed to see, because permissions were not copied to chunks, went stale, or the filter was applied in the client. Enforce filters server-side, and re-sync permissions when they change at the source.
- **Prompt injection through documents.** Indexed content contains instructions that the model follows. Treat retrieved text as data, restrict what the model can do with tools, and control what gets indexed.
- **Mixed embedding versions.** The embedding model is upgraded for queries but not for stored chunks, and relevance quietly collapses. Version embeddings and re-embed the corpus before switching queries.
- **Quality drift without alarms.** Every service is healthy while answer quality falls as content or queries change. Track groundedness and relevance on sampled traffic and on a fixed evaluation set.

## Alternatives and how to choose

- **`element:search-index` alone**: do users want sources to read, rather than a synthesized answer? Return search results. Also the retrieval store inside RAG.
- **Fine-tuning the model** (no id): is the gap a behaviour, format or vocabulary rather than facts, and is the knowledge stable? Fine-tune. For changing facts, citations, or per-user access, RAG fits better; the two can be combined.
- **Putting all the knowledge in the prompt** (no id): is the source small and stable? Include it directly and skip retrieval.
- **Agentic RAG** (no id): do questions need several retrieval steps, several sources chosen at runtime, or actions? Let the model call retrieval as a tool. Start with a standard pipeline if single searches answer most queries.

## Commonly combined with

- `element:vector-database` / `element:search-index`: the retrieval store; hybrid search often uses both kinds of query in one engine.
- `element:model-serving`: hosts the embedding model and, unless a provider's hosted model is used, the language model.
- `pattern:change-data-capture`: keeps the index current as source records change.
- `element:object-storage`: holds the source documents the pipeline ingests.
- `element:workflow-engine` or `element:background-workers`: run the ingestion pipeline and re-embedding jobs; each stage is a filter (`pattern:pipes-and-filters`).
- `element:identity-provider` with `pattern:access-token`: carries the caller's identity to retrieval, so results can be filtered by permission.

## References

- Lewis et al., "Retrieval-Augmented Generation for Knowledge-Intensive NLP Tasks", arXiv:2005.11401 (abstract): https://arxiv.org/abs/2005.11401
- Microsoft Azure Architecture Center, "Design and develop a RAG solution" (RAG application flow; data pipeline flow; standard vs agentic RAG; design phases): https://learn.microsoft.com/en-us/azure/architecture/ai-ml/guide/rag/rag-solution-design-and-evaluation-guide
- AWS, "What is RAG (Retrieval-Augmented Generation)?" (challenges, benefits, how it works, updating external data): https://aws.amazon.com/what-is/retrieval-augmented-generation/
