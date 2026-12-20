# DynamoDB

- **Access patterns first.** A new table, index or item shape lists its access patterns (who reads what, by which key) in the PR. Keys are designed from them.
- **Keys:** partition key with enough distinct values to spread load; sort key when items are read as a range. Prefixed composite keys (`USER#<id>`, `SCAN#<ts>`) when one table holds several item types.
- **Indexes:** a GSI per access pattern the base keys can't serve; project only what the pattern needs. No LSIs on new tables (they can't be added later and cap partition size).
- **Reads:** `GetItem`/`Query` in request paths. **No `Scan`** in a request path; scans are only for offline jobs and are paginated.
- **Writes:** conditional writes for anything that must not be overwritten (`attribute_not_exists`), and for counters/balances; `TransactWriteItems` when several items must change together.
- **Billing:** on-demand unless the inventory says otherwise.
- **Protection:** point-in-time recovery and deletion protection on every production table; `DeletionPolicy: Retain` and `UpdateReplacePolicy: Retain` in the template.
- **Schema changes:** additive only (new attributes, new GSIs). Renaming a key or changing key schema means a new table plus a migration plan the owner approves in the PR.
- **TTL:** for data that should expire (sessions, temporary tokens, raw uploads), set it on creation.
- **Tests:** moto tables created from the same key schema as the template (one fixture per table), never hand-written schemas that can drift.
