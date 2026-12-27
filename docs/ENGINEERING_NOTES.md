# Engineering notes / 工程实现说明

This is software documentation, not an application statement. The human participant must write their own competition application when required by the organizer.

## Design invariants

The transaction engine uses directory-relative basenames; the inventory includes occupied names even if they are not regular files. The core rejects unsafe names and target collisions before constructing any executable step. The stage phase moves every source into a unique temporary name; the commit phase moves each stage to its intended target.

The identity audit assigns each input an immutable original-name label, independently replays candidate steps, and verifies the final mapping against the requested transformation. This solves a weakness of comparing filename sets alone: a swap has the same set before and after but must exchange identity. For a verified completed prefix, reverse operations are performed in reverse order.

The host adds file identity using device, inode, size and SHA-256 hashes; exclusive hard links refuse overwrites. A write-ahead journal records a single pending step and completed-step count. Recovery distinguishes untouched source, completed move and a two-link intermediate state, and stops on ambiguous states. Before undo, the host checks identities for all active files to avoid partial rollback after a file changes.

Rules operate on the filename stem while preserving its last extension. The rules API takes explicit filename selection, applies transformations in order, and routes the result through the same planner.

## Reproduction

Use the `examples/` fixtures and dedicated temporary directories. `npm test` tests host transactions, the actual CLI and demo script, including all link/unlink failure windows. `moon test` exercises the typed core and generated cycles. The browser demonstration calls the compiled MoonBit exports, not an alternative implementation.

No real personal files, credentials, third-party proprietary code or live filesystem experiments are included. The project is an AI-assisted implementation; inspect the actual README and source to learn its constraints. No performance, adoption or award outcome is guaranteed.
