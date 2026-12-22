## Git Commits
- Keep commits atomic and scoped to one logical change; do not commit unrelated edits, secrets, or generated junk.
- When implementing multiple features in a single request, create a separate commit for each feature as it is completed rather than bundling them into one commit.
- Use Conventional Commits: `<type>(<scope>): <subject>` (`feat`, `fix`, `refactor`, `test`, `docs`, `chore`, `perf`, `ci`, `build`, `style`).
- Write the subject in imperative mood ("add", "fix", not "added" or "fixes"), under 50–72 characters, with no trailing period.
- Add a body (wrapped at 72 chars) explaining **why** the change is needed and any non-obvious trade-offs—not a line-by-line repeat of the diff.
- Never use lazy one-liners like "update stuff" or "fix bug".
