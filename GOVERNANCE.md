# Governance

SEREVON has one maintainer today. This file says who decides what, and how that changes.

## Roles

| Role | Who | Can |
|---|---|---|
| Maintainer | Mushfikur Rahman ([@Mushfikur007](https://github.com/Mushfikur007)) | Merge to `main`, accept RFCs, cut releases, change project policy, grant roles |
| Committer | Contributors the maintainer has promoted | Review and merge pull requests in their area, triage issues |
| Contributor | Anyone | Open issues, discussions and pull requests |

## How decisions are made

```mermaid
flowchart LR
    S[Small change or bug fix] -->|pull request| M[Maintainer decides]
    B[New feature or big change] -->|RFC in docs/rfc| M
    M -->|accepted| C[Code]
    M -->|hard to reverse| A[ADR in docs/adr]
```

- The maintainer decides. Discussion happens in issues, RFC pull requests and [Discussions](https://github.com/serevon/serevon/discussions), and the maintainer weighs it.
- New features and big changes need an accepted RFC before code. See [docs/rfc/README.md](docs/rfc/README.md).
- Decisions that are hard to reverse get an ADR. See [docs/adr/README.md](docs/adr/README.md).
- `main` is protected: pull request required, squash merge only, linear history. The maintainer follows the same rules.

## Becoming a committer

1. Land several non-trivial contributions over at least three months: fixes, features, reviews or hardware testing.
2. Show sound judgement in review: you follow [CONTRIBUTING.md](CONTRIBUTING.md), explain your changes, and take feedback well.
3. The maintainer invites you, or you ask in Discussions. The maintainer decides and records the new role in this file.

A committer who stays inactive for 12 months moves back to contributor. A committer can step down at any time.

## Becoming a maintainer

The maintainer invites an active committer to join as co-maintainer, after sustained work and a track record of good decisions. With two or more maintainers, they decide by consensus. When they do not agree, the original maintainer decides.

## Handing over the maintainer role

The maintainer can hand the role to a committer by announcing it in Discussions and updating this file and [CODEOWNERS](.github/CODEOWNERS). If the maintainer is gone for six months with no notice, the active committers can name a successor by agreement.

## Conflict resolution

1. Discuss in the issue or pull request, and follow the [Code of Conduct](CODE_OF_CONDUCT.md).
2. If that stalls, ask the maintainer to decide. The decision is final for that matter and gets a short comment with the reason.
3. Conduct problems go through the process in [CODE_OF_CONDUCT.md](CODE_OF_CONDUCT.md).
