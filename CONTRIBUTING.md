# Contributing to qrcraft

Thanks for helping. Bug reports, fixes and small, focused features are welcome.

## Before you start

- Search the [issues](https://github.com/dvxlabs520/qrcraft/issues) first.
- For a larger change, open an issue to agree on the approach before you write
  the code.
- qrcraft is a drop-in successor of `qr_flutter`. Avoid changes that break code
  written for `qr_flutter` 4.1.0. If a break is needed, explain why in the pull
  request and add it to the CHANGELOG.

## Set up

You need Flutter 3.47 or newer (CI also runs the latest stable release).

```sh
flutter pub get
```

## Check your change

Run these before you open a pull request. CI runs the same steps.

```sh
dart format lib test example/lib tool
flutter analyze
flutter test --exclude-tags golden
flutter test --tags golden   # macOS only, see below
```

### Golden and differential tests

Tests tagged `golden` compare pictures pixel by pixel. Pixels change between
platforms and Flutter versions, so these tests run on macOS with the Flutter
version pinned in `.github/workflows/ci.yml`.

- To update the goldens after an intended visual change, run
  `tool/updategoldens.sh` and review every changed image.
- The differential test compares qrcraft with the original `qr_flutter`
  rendered by the same Flutter version. After a Flutter upgrade, regenerate its
  reference pictures with `tool/update_baseline.sh` (it needs the full Git
  history, not a shallow clone).

### Performance

If your change touches code generation or painting, run `tool/benchmark.sh 3`
before and after, and include both outputs in the pull request.

## Pull requests

- Keep one topic per pull request, with tests for the new behaviour.
- Document public API changes in the dartdoc, the README and `CHANGELOG.md`.
- By contributing, you agree that your contribution is licensed under the
  [BSD-3-Clause license](LICENSE) of this project.

Please follow the [code of conduct](CODE_OF_CONDUCT.md).

## Releases

Maintainers release a version by updating `version` in `pubspec.yaml` and
`CHANGELOG.md`, then pushing a tag `v<version>` (for example `v1.0.1`) on that
commit. The `Publish to pub.dev` workflow publishes it.
