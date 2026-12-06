# passs

Abstraction over [unix pass](https://www.passwordstore.org/) enforcing directory structure rules and more.

## Installation

passs requires `pass` and `jq`.

```sh
sh -c "$(curl -fsSL https://raw.githubusercontent.com/martinchapman/passs/main/install.sh)"
```

## Vault

Entries under `vault/` are pushed as a single encrypted file (`.vault.enc`), so their names never reach the remote.
`passs git push` encrypts the vault before pushing, and `passs git pull` decrypts it after pulling.
`passs init` re-encrypts the vault with the rest of the store, so the store moves to new keys with `passs init <gpg-id>...` rather than `pass init`.

## Changelog

`passs changelog` adds to `CHANGELOG.md` the entries added, changed and removed since it last changed, by month.
It leaves out renames, re-encryption and sessions of commits that touch more than 20 entries, listing only their hand-written subjects, so a history can be squashed without losing the record of what it held.

## Development

Tests use shunit2.

On Ubuntu/Debian:

```sh
sudo apt-get install jq shunit2
make test
```
