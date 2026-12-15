# @avecsans/payload-theme

[payload-theme](https://github.com/liderbektas/payload-theme) with our open
pull requests merged, published to npm as
[`@avecsans/payload-theme`](https://www.npmjs.com/package/@avecsans/payload-theme)
until upstream merges them.

## Branches

- `main`: follows upstream. No commits of our own.
- `fix/…`, `feat/…`: one fix each, the branches of the pull requests to
  upstream. Make every change here, so the pull request gets it too.
- `avecsans`: this folder and `.github/workflows/release-avecsans.yml`.
  Nothing else, so it doesn't conflict with upstream.
- `release`: built by `avecsans/build-release.sh`, never edited by hand:
  upstream/main, then every branch in `avecsans/branches.txt`, then
  `avecsans`. This is what gets published.

The package is renamed and versioned only while publishing, so `release`
keeps upstream's `package.json`.

## Updating

After upstream changes, or after a pull request branch changes:

```bash
git fetch upstream origin
avecsans/build-release.sh   # in a worktree that may switch to `release`
git push --force-with-lease origin release
```

The script stops at a conflict: resolve it, then run
`avecsans/build-release.sh --continue`. It turns on `git rerere`, which
remembers each resolution, so the next rebuild applies it by itself. That
memory is local to the clone (`.git/rr-cache`).

When upstream merges one of our pull requests, remove its branch from
`avecsans/branches.txt` (on the `avecsans` branch) and rebuild.

## Releasing

Tag the `release` commit with upstream's version plus `-avecsans.N`, and push
the tag:

```bash
git tag v0.11.0-avecsans.1 release
git push origin v0.11.0-avecsans.1
```

`.github/workflows/release-avecsans.yml` builds, tests and publishes it with
npm trusted publishing. The tag's version has to start with the version in
`packages/payload-theme/package.json`. Count N up per release, and start
again at 1 when upstream's version changes.

### First release

npm can only trust a workflow for a package that exists, so publish the first
version by hand:

```bash
pnpm install && pnpm build
cd packages/payload-theme
npm pkg set name=@avecsans/payload-theme version=0.11.0-avecsans.1 \
  repository.url=git+https://github.com/peteruithoven/payload-theme.git
pnpm pack
npm publish avecsans-payload-theme-0.11.0-avecsans.1.tgz --access public --tag latest
git checkout package.json
```

Then, on npmjs.com, under the package's Settings, Trusted Publisher, add
GitHub Actions with organization `peteruithoven`, repository
`payload-theme` and workflow `release-avecsans.yml`. Also set "Require
two-factor authentication and disallow tokens" there.

## Using it

Install it under the name `payload-theme`, so imports stay the same:

```json
"payload-theme": "npm:@avecsans/payload-theme@0.11.0-avecsans.1"
```

A range like `^0.11.0-avecsans.1` takes later `0.11.0-avecsans.N` releases,
but not those built on a newer upstream version: update that by hand.
