# SEREVON: instructions for coding agents

SEREVON is a native macOS music player: Swift, AppKit, SFBAudioEngine, SQLite. GPL-3.0.

## Read before acting

- **Any commit, branch, issue or pull request**: follow [CONTRIBUTING.md](CONTRIBUTING.md). It is the single source of every workflow and writing rule.
- **Any naming**: use the terms in [GLOSSARY.md](GLOSSARY.md).
- **Any code change**: read [docs/architecture.md](docs/architecture.md) first, and keep each change inside one module's interface.
- **Any new feature, module or screen**: check [docs/rfc](docs/rfc) for an accepted RFC. Without one, write the RFC and stop for approval.
- **Any decision that is hard to reverse**: check [docs/adr](docs/adr) before proposing an alternative to a recorded decision.

## Working rules

- Commit with `git commit -s`, authored as the human contributor. Commit messages carry the human's name only.
- Rebase on `origin/main` and run the checks before every push; push with `--force-with-lease`.
- Code on the real-time render thread allocates nothing, takes no locks and makes no system calls. See the threading section of [docs/architecture.md](docs/architecture.md).
- Prove audio changes with a test through the module's interface, and state which hardware they still need checking on.
