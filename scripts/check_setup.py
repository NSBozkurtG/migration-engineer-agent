"""
Step 1 setup check for the Migration Engineer Agent.

Checks that from your laptop you can:
  1. log in to your Databricks Free Edition workspace
  2. run SQL on the SQL warehouse and read samples.tpch
  3. see which LLM serving endpoints you can use
  4. get an answer from three candidate chat models

Install:  pip install databricks-sdk databricks-openai
Auth:     ~/.databrickscfg with [DEFAULT] host = ... and token = ...
          (never put the token in this repo)
Run:      python scripts/check_setup.py
"""

from databricks.sdk import WorkspaceClient
from databricks_openai import DatabricksOpenAI

CANDIDATE_MODELS = [
    "databricks-qwen3-next-80b-a3b-instruct",
    "databricks-llama-4-maverick",
    "databricks-gpt-oss-120b",
]

TEST_PROMPT = "Translate to Spark SQL, reply with code only: SELECT ISNULL(a, 0) FROM t"


def answer_text(message) -> str:
    """Return the final answer text.

    Instruct models return a plain string. Reasoning models (gpt-oss) return a
    list of blocks: 'reasoning' blocks (their thinking) and 'text' blocks (the
    answer). We keep only the answer.
    """
    content = message.content
    if isinstance(content, str):
        return content.strip()
    if isinstance(content, list):
        parts = []
        for block in content:
            block_type = block.get("type") if isinstance(block, dict) else getattr(block, "type", None)
            text = block.get("text") if isinstance(block, dict) else getattr(block, "text", None)
            if block_type == "text" and text:
                parts.append(text)
        return "\n".join(parts).strip()
    return ""


def main() -> None:
    w = WorkspaceClient()

    # 1. Login
    print(f"[1] Logged in as: {w.current_user.me().user_name}")

    # 2. SQL warehouse + sample data
    warehouses = list(w.warehouses.list())
    if not warehouses:
        print("[2] No SQL warehouse found - create one in the SQL Warehouses page.")
        return
    wh = warehouses[0]
    print(f"[2] Using SQL warehouse: {wh.name} ({wh.id})")
    res = w.statement_execution.execute_statement(
        warehouse_id=wh.id,
        statement="SELECT COUNT(*) FROM samples.tpch.orders",
        wait_timeout="50s",
    )
    state = res.status.state.value if res.status and res.status.state else "UNKNOWN"
    rows = res.result.data_array if res.result else None
    print(f"    Query state: {state}, orders row count: {rows}")

    # 3. LLM endpoints
    endpoints = {ep.name for ep in w.serving_endpoints.list()}
    print(f"[3] Serving endpoints available: {len(endpoints)}")

    # 4. Ask each candidate model the same question
    client = DatabricksOpenAI()
    print("[4] Candidate model answers:")
    for model in CANDIDATE_MODELS:
        if model not in endpoints:
            print(f"    - {model}: not available in this workspace")
            continue
        try:
            reply = client.chat.completions.create(
                model=model,
                messages=[{"role": "user", "content": TEST_PROMPT}],
                max_tokens=1000,  # reasoning models need room to think before answering
            )
            text = answer_text(reply.choices[0].message) or "(empty answer)"
            print(f"    - {model}:\n      {text}")
        except Exception as exc:  # keep checking the other models
            print(f"    - {model}: ERROR {exc}")


if __name__ == "__main__":
    main()
