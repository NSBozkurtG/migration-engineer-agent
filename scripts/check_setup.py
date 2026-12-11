"""
Step 1 setup check for the Migration Engineer Agent.

Checks that from your laptop you can:
  1. log in to your Databricks Free Edition workspace
  2. run SQL on the SQL warehouse and read samples.tpch
  3. see which LLM serving endpoints you can use
  4. get an answer from one of those LLMs

Install:  pip install databricks-sdk openai
Auth:     create ~/.databrickscfg with
              [DEFAULT]
              host  = https://<your-workspace>.cloud.databricks.com
              token = <personal access token>
          (Settings > Developer > Access tokens in your workspace)
Run:      python scripts/check_setup.py
"""

from databricks.sdk import WorkspaceClient


def main() -> None:
    w = WorkspaceClient()

    # 1. Login
    me = w.current_user.me()
    print(f"[1] Logged in as: {me.user_name}")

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
    endpoints = [ep.name for ep in w.serving_endpoints.list()]
    print(f"[3] Serving endpoints available ({len(endpoints)}):")
    for name in endpoints:
        print(f"    - {name}")

    # 4. Ask one chat model a question
    chat_candidates = [n for n in endpoints if any(k in n.lower() for k in ("claude", "llama", "gpt", "gemma", "qwen"))]
    if not chat_candidates:
        print("[4] No obvious chat model found - send me the list above.")
        return
    model = chat_candidates[0]
    client = w.serving_endpoints.get_open_ai_client()
    reply = client.chat.completions.create(
        model=model,
        messages=[{"role": "user", "content": "Translate to Spark SQL: SELECT ISNULL(a, 0) FROM t"}],
        max_tokens=100,
    )
    print(f"[4] Model {model} replied:\n    {reply.choices[0].message.content}")


if __name__ == "__main__":
    main()
