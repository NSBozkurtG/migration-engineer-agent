# Migration Engineer Agent

An AI agent that migrates legacy SQL Server (T-SQL) stored procedures to PySpark on Databricks — and proves the migration is correct before asking a human to approve it.

## v1 scope

**In v1**
1. **Tool calling** — the agent reads a legacy procedure, writes PySpark, runs it on Databricks, compares the output with the expected result, and fixes its own code if the comparison fails (max 3 attempts).
2. **Evaluation** — a test set of legacy procedures (easy → hard), each with a hand-checked expected output. Scored on: correct on first try, correct after retries, runtime, LLM cost.
3. **Tracing** — every step (plan, code, run, compare, fix) logged with MLflow so you can see *why* the agent did what it did.

**Later (v2)**: Unity Catalog permissions, human approval before deploy, Asset Bundles CI/CD, Databricks App demo UI, MCP.

## Setup

- Data: `samples.tpch` (built into every Databricks workspace). The legacy procedures pretend it lives in SQL Server as `dbo.*`.
- Agent runs on your laptop (Python), controls Databricks through the Databricks SDK.
- Nothing from any employer — code, data, or licences — is used in this project.

## Structure

```
legacy/      T-SQL stored procedures to migrate (the agent's input)
expected/    hand-written reference PySpark per procedure (ground truth)
agent/       the agent (v1)
eval/        evaluation runner + results
scripts/     setup checks
```

## Progress

- [ ] Step 1 — setup check + legacy procedures
- [ ] Step 2 — reference (expected) outputs
- [ ] Step 3 — tools: run code on Databricks, compare tables
- [ ] Step 4 — agent loop (plan → write → run → compare → fix)
- [ ] Step 5 — MLflow tracing
- [ ] Step 6 — evaluation runner + results table in this README
