# Repository instructions

- Communicate and write source, comments, documentation and Git commit subjects in English.
- Use small, coherent commits. Work on the default branch when explicitly requested by the maintainer; otherwise follow the repository's contribution workflow.
- Every AI-assisted commit must include a final trailer: `Assisted-by: <actual model> (<actual tool>)`. Do not guess or misrepresent the model/tool.
- Keep analyzer functionality in the shared Swift package; clients must not duplicate rules or registry logic.
- Verify OUDS APIs against a tagged upstream release. Do not invent token names, component names, or substitutions.
- Distinguish syntax-based findings from resolved semantic facts. Prefer review suggestions over speculative automatic fixes.
- Never send analyzed application code to an external service. No network access at runtime.
- Keep rule identifiers stable, output deterministic, tests representative, and source changes reversible.
- Run available checks and report explicitly which Apple-specific checks could not be performed.
- Do not change upstream OUDS repositories, publish releases, or configure signing secrets without the maintainer's explicit direction.
