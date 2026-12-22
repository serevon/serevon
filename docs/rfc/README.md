# RFCs

Every new feature, module, screen or redesign gets an RFC before any code. Bug fixes and small changes do not.

1. Copy [0000-template.md](0000-template.md) to `NNNN-short-title.md` with the next free number.
2. Open a pull request with only the RFC, status `proposed`.
3. The maintainer reviews it. On acceptance, the status becomes `accepted` with the owner, date and decisions, and code can start.
4. A rejected RFC stays in the repository with status `rejected` and the reason. A replaced RFC becomes `superseded by RFC-NNNN`.
5. Add a row to the Index below. CI fails when the table and the files disagree.

```mermaid
stateDiagram-v2
    [*] --> proposed
    proposed --> accepted
    proposed --> rejected
    accepted --> superseded
    rejected --> superseded
    superseded --> [*]
```

## Index

| RFC | Title | Status | Date |
|---|---|---|---|
| [0001](0001-serevon-v1.md) | SEREVON v1 | accepted | 2026-12-22 |
| [0002](0002-brand.md) | Brand mark and organization page | accepted | 2026-12-22 |
