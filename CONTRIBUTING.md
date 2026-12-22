# Contributing to SEREVON

SEREVON welcomes bug reports, fixes, features, docs, design and testing on real audio hardware. This file holds the rules for issues, branches, commits and pull requests. Read it once before your first issue or pull request.

By contributing, you agree to follow the [Code of Conduct](CODE_OF_CONDUCT.md) and to license your work under [GPL-3.0](LICENSE).

## How work flows

```mermaid
flowchart LR
    I[Issue] -->|new feature or big change| R[RFC in docs/rfc]
    R -->|maintainer accepts| B[Branch]
    I -->|bug fix or small change| B
    B --> C[Commits, signed off]
    C --> P[Pull request]
    P -->|checks green, review done| M[Squash merge to main]
    M --> E[Evidence comment, then close the issue]
```

## Issues

- Search first, in titles and bodies, open and closed. Comment on a matching issue instead of opening a duplicate.
- Use the issue templates. A playback bug needs the macOS version, Mac model, DAC or output device, file format and sample rate.
- Keep the issue current. Comment at every meaningful step: started, design decided, results, problems.
- Close in this order:
  1. Do the work.
  2. Link any document as a page in this repository.
  3. Post an evidence comment: what was done, the commands and their results, what is still pending.
  4. Tick the checkboxes.
  5. Close.
- Evidence is copyable text in a code block. Screenshots of terminals are not evidence. Check every log for secrets before posting it.

## Branches

- Branch from the latest `main`. Name the branch `<area>/<short-topic>`, for example `output/exclusive-mode` or `docs/rfc-0002`.
- `main` changes only through pull requests. Pushing to `main` is blocked.

## Commits

- One commit per issue or fix.
- Subject: one imperative sentence that names the behaviour, with no prefix, 72 characters at most. Example: `Switch the DAC sample rate before each track starts`.
- Body: 2–6 lines of prose wrapped at 72, saying what happens now and why. End with `Refs #N`. Describe the behaviour, not a file-by-file list.
- Sign off every commit with `git commit -s`. The `Signed-off-by` line certifies the [Developer Certificate of Origin](https://developercertificate.org): you wrote the change or have the right to submit it under GPL-3.0. The organization and CI enforce it.
- The author is the person who made the change, with their real name and email.

Example:

```text
Switch the DAC sample rate before each track starts

Exclusive mode now sets the device's rate to the track's native rate
before the first buffer renders. Playback no longer resamples 96 kHz
files to the 48 kHz default, so the DAC receives the original samples.

Refs #42
Signed-off-by: Jane Doe <jane@example.com>
```

## Build and test

You need macOS 14.5 or later and the Command Line Tools (Swift 6.4 is what the maintainer builds with; CI builds with the Xcode on its macOS 15 runner, Swift 6.0 or later): `xcode-select --install`. Xcode is needed only for Instruments.

```sh
swift build                  # build the package
swift test                   # run the tests
scripts/test-build-app.sh    # build the app bundle and verify it
```

`scripts/build-app.sh` makes the universal, ad-hoc signed app at `build/SEREVON.app`.

Fixture generators make test data. Both write invented data only:

```sh
swift run serevon-fixtures audio --out <dir>
swift run serevon-fixtures library --count <n> --seed <s> --out <dir> [--files]
```

## Pull requests

- Before every push: `git fetch origin && git rebase origin/main`, run the checks, then `git push --force-with-lease`. Repeat whenever `main` moves.
- One change per pull request. Split unrelated work.
- Fill in the pull request template. Every file path and every `#N` gets one line saying what it is.
- Changes to audio output, DSP or file parsing include tests, and a note on the hardware you tested with.
- Changes that read files from disk, open network connections or handle downloaded data get a security review.
- The maintainer reviews and merges. Merges are squash merges; the pull request title becomes the commit subject, so write it like one.

### Review comments

Start with the role and verdict, then the commit reviewed:

```text
Maintainer review: changes requested
Reviewed at 3f2a9c1

## Commands and results
<commands you ran and what they printed>

## Problems for one fix pass
1. #42: Exclusive mode keeps the device after the app quits. Fix: stop the session in applicationWillTerminate.
```

## RFCs

Every new feature, module, screen, redesign or big change gets an RFC before any code. Bug fixes and small changes do not.

- Copy [docs/rfc/0000-template.md](docs/rfc/0000-template.md) to `docs/rfc/NNNN-short-title.md` with the next free number.
- Header: status (`proposed`), date, author, owner, area, and sources (related issues and paths).
- Sections: problem, goals, non-goals, shape, contracts, scope in and out, build order, and open decisions with defaults in a table.
- Open a pull request with only the RFC. Code starts after the maintainer accepts it; the status then becomes `accepted` with the owner, date and decisions.

## Architecture decisions

Record a decision as an ADR in [docs/adr](docs/adr) when it is hard to reverse, surprising without context, and the result of a real trade-off.

- Name it `NNNN-short-title.md` with the next free number.
- Add a row to the "Recorded" table in [docs/adr/README.md](docs/adr/README.md). CI fails when the table and the files disagree.

## Writing style

This applies to issues, pull requests, comments, commits and docs.

- Plain, declarative sentences in active voice: "Rebase before every PR.", not "This PR aims to…".
- Lead with the point. No preamble, no summary of the summary.
- Every file path and every `#N` gets one line of context. A bare `#412` or `Sources/x.swift` is unfinished.
- Use mermaid diagrams where they show structure or order.
- Use the words in [GLOSSARY.md](GLOSSARY.md). One concept, one word.

## AI-assisted contributions

Use any tools you like. Contributions are judged on their quality, and you are responsible for every line you submit: you must understand it, test it and be able to explain it in review. Commits carry your name only.

## Getting help

Ask in [Discussions](https://github.com/serevon/serevon/discussions). Report security problems privately as described in [SECURITY.md](SECURITY.md).
