# Decisions

- **2026-12-23:** Run StyLua, Selene and a Rojo build in GitHub Actions on every pull request and on pushes to `main`. Catches formatting, lint and project errors before review.
- **2026-12-23:** Store all text files with LF line endings (`.gitattributes`). Prevents Windows CRLF conversion from failing StyLua checks.
- **2026-12-23:** Commit shared VS Code settings and extension recommendations so both developers format on save the same way.
