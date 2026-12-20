# Python backend

- **Stack:** Python 3.12 on Lambda, defined in the repo's SAM `template.yaml`, behind API Gateway with a Cognito authorizer. Anything else is off-standard: ask the owner.
- **Layout:** one folder per function, `src/functions/<name>/handler.py` (plus its own `requirements.txt` only if it needs packages the layer doesn't have); shared code in one Lambda layer, `src/layers/common/python/`, imported as top-level modules (ruff `known-first-party` lists them, and `tests/unit/conftest.py` puts the layer on `sys.path`); tests in `tests/unit/` (and `tests/integration/` for anything hitting a deployed stage). A repo on a flat `src/` moves to this layout in its own PR before it adds a second function.
- **Tooling:** `ruff format` and `ruff check` with the repo's `pyproject.toml`; `pytest` with `pytest-cov` and `pytest-timeout` (`timeout` of at most 30 in `[tool.pytest.ini_options]`); `moto` for AWS. No black, flake8 or isort alongside ruff.
- **Handlers:** thin. Parse and validate input, call a function that does the work, return a response. The work is testable without an event.
- **Responses:** JSON body, correct status codes (400 bad input, 401 no/invalid token, 403 wrong role, 404, 409 conflict, 500 never with internals). One shared response helper per repo.
- **Auth:** identity comes from the authorizer's claims (`requestContext.authorizer.claims`), never from the request body. Role checks happen in the handler before any data access. Admin endpoints use their own user pool and authorizer.
- **Input:** validate every field (type, length, allowed values) before use; reject unknown fields on writes.
- **Errors and logs:** structured JSON logs with a request id; no tokens, emails, receipts or other personal data in logs. Catch only what you handle; let the rest become a 500 with a logged stack.
- **Audit:** admin actions and deletes log who (claims `sub`), what, the target id and the result.
- **Dependencies:** pinned with exact `==` versions in `requirements.txt` per function or shared layer; dev-only tools in `requirements-dev.txt`.
- **Secrets and config:** secrets from Secrets Manager at runtime (`secrets.md`), cached for the life of the container; not SSM Parameter Store. Non-secret config comes from the template as environment variables.
- **CORS:** `Access-Control-Allow-Origin` names the allowed origins (from config), never `*`, on any endpoint that takes a token.
