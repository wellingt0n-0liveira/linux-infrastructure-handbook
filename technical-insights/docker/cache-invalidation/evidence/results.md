# Experimental results

Observed on 2026-12-11 UTC. Author-provided terminal transcript; original logs remain private.

| Experiment | Flags | Seconds | UTC | RUN cached |
|---|---|---:|---|---|
| EXP-01 | `--no-cache` | 41 | 01:15:15 | No |
| EXP-02 | default | 12 | 01:15:15 | Yes |
| EXP-03 | `--no-cache` | 13 | 01:16:07 | No |
| EXP-04 | `--pull --no-cache` | 11 | 01:16:31 | No |

Base digest: `sha256:d9e853e87e55526f6b2917df91a2115c36dd7c696a35be12163d44e6e2a4b6bc`.

All four package inventories matched (14 packages). The RUN step was cached only in EXP-02. The first build downloaded base content. The `apk info -v` queries emitted missing local repository-cache warnings; the inventories were still collected successfully.

Image IDs reported by Docker:

- EXP-01: `sha256:436129e58d91d4fa754e7f16b50dca926ed052ed363bfa5dfd3c1658205d37c7`
- EXP-02: `sha256:e1486b1d798372bec3cc6f3908a64c87aa278c9c4d7cf1047495dcf3672634fd`
- EXP-03: `sha256:56af3cf6c13e4c86ac37297660f023abe4e6317846ec3dde712c99efec097b0f`
- EXP-04: `sha256:a692f12d7adb4d6624ea97a86717644d6ad5d44f921d9a0fc916263304767205`

31 original files passed the author-side SHA-256 check. See [provenance](provenance.json). No independent verification of the private files or vulnerability scan was performed.
