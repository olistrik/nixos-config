# TPM-gated SSH key (kvasir)

Notes written 2026-11-23. Check the linked items for status before relying on this.

## Goal

An SSH key that only works when booted into this NixOS (my Secure Boot keys, LUKS
unlocked), and that cannot be copied off the machine. Threats: evil maid, live USB,
copied key files. Not covered: a live attacker inside my logged-in session (auto-login).

## Current setup

`modules/programs/ssh-tpm-agent.nix` (imported by kvasir):

- `ssh-tpm-agent` holds a key created inside the TPM, protected by a passphrase.
- The passphrase is sealed with `systemd-creds` to PCR 7 (Secure Boot policy) and
  PCR 15 (LUKS volume key, via `tpm2-measure-pcr=yes` in `_disk-config.nix`).
- Re-sealing after a PCR 7 change is manual, from a backed-up passphrase.
- PCR 7 was identical from 15 Sep to 23 Nov across many rebuilds, so changes are rare
  (dbx updates, sbctl key changes, Secure Boot toggles).

## Ideal case

1. The key's TPM policy is bound to the boot chain directly, so `ssh-tpm-agent` needs
   no passphrase indirection.
2. The policy tracks legitimate changes (kernel rebuilds, dbx updates) automatically
   through `systemd-pcrlock`, with no manual re-sealing and no second signing key.
3. PCR 4 (kernel image, one of the last 8 generations) is part of the policy, so a
   rogue image signed with a stolen sbctl key would not unseal it. Needs Lanzaboote's
   pcrlock prediction to actually include PCR 4 (it currently does not appear in
   `/var/lib/systemd/pcrlock.json`, which lists only PCRs 0 and 7; unexplained).

## What is missing, and open work

| Gap | Where | Status (2026-11-23) |
|---|---|---|
| `ssh-tpm-agent` cannot bind keys to PCRs (v0.9.0) | https://github.com/Foxboron/ssh-tpm-agent/issues/15 | Open, `help wanted`, no activity since April 2024. Maintainer unsure how to do re-sealing and policy sessions. |
| `systemd-creds` cannot seal to a pcrlock policy (absent in v260 to v262.2 and main) | https://github.com/systemd/systemd/pull/43167 | Open, not draft, not merged. Opened 2026-07-26, updated 2026-10-30. |
| pcrlock cannot lock PCR 12 because creds are measured into it | https://github.com/systemd/systemd/issues/33546 | Open. May not affect PCRs 4, 7, 15; not checked. |

Related, but not what we need:

- https://github.com/nix-community/lanzaboote/pull/681 encrypts `boot.initrd.secrets`
  against PCR 11 plus a public key. Per generation and initrd only, so it does not fit a
  session key. Open; a maintainer wants the design to go into NixOS first. It also
  confirms systemd#43167 is the upstream blocker.

## Revisit when

- systemd#43167 merges and nixpkgs ships it: seal the passphrase with
  `systemd-creds encrypt --tpm2-pcrlock=...` so re-sealing becomes automatic.
- ssh-tpm-agent#15 lands: drop the passphrase layer and bind the key directly.
- Before any of that, find out why PCR 4 is missing from the pcrlock policy
  (`sudo systemd-pcrlock list-components`, `sudo systemd-pcrlock predict --pcr=4`).

## Other notes

- `boot.lanzaboote.measuredBoot` forces `configurationLimit <= 8` (assertion in
  lanzaboote's module). Nothing currently consumes its pcrlock policy (no TPM LUKS
  keyslot found in the repo; confirm with `sudo cryptsetup luksDump`).
- Keep the old SSH key enrolled as a fallback: a TPM-bound key is lost if the TPM is
  cleared or the board dies.
