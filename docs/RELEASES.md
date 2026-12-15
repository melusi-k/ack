# Release policy

This is the release policy for the repo. The workflow in `.github/workflows/ios-ci.yml` implements it; if the two disagree, the workflow is wrong.

1. Every merge to main publishes a release, once that head's own required checks pass, from the same run and the same SHA. Publishing is part of the run that verified it, not a separate later act.
2. No release without a green run on that exact head, and never an older head published in place of a newer one.
3. A head whose run was cut by capacity, or failed, owes a release. The debt is visible in the open, names the head and the run, and is paid as soon as that head is verified. It is never skipped, and never closed by an unrelated later push.
4. Version and build number are computed from the run, never typed by hand. A deliberate version is possible but is the exception, not the path.
5. Releases publish as pre-releases by default, so the newest build never pins itself as Latest ahead of the next one.
6. When a release covers an owed head, the record says which release and which head carried it.
7. The release name and the attached build file are the same name, so a download identifies its build without opening anything. Release `ack-v0.1.812` carries `ack-v0.1.812.ipa`; the two differ only by the extension.

## How the workflow does it

- **Trigger.** `publish-release` runs on every push to `main`. It needs `package-sideloadly-ipa`, which needs `build-and-test` and `thread-sanitizer`, so a head with no green run gets no release. It builds the head its own run is on and nothing else.
- **Version.** `0.1.<run number>`, with the same run number as the build number. `0.1` is the milestone base in `project.yml`. Dispatching the workflow on `main` with a version typed in is the exception path.
- **Names.** The release is titled `ack-v<version>` and the IPA is packaged as `ack-v<version>.ipa` in the packaging step, so the artifact, the release asset and the release title are one string. The git tag is `v<version>`.
- **Pre-release.** Pushes always publish as pre-releases. Only a dispatch that sets `prerelease` to false publishes a normal release.
- **What is owed.** The `release-owed` job runs on a Linux runner, so a macOS capacity cut cannot stop it. When a push to `main` ends without a release, it opens one issue labelled `release-owed`, titled `Release owed: <short sha>`, naming the head and the run. The open issues with that label are the list of what is owed.
- **Paying the debt.** Dispatch the workflow on `main` with no version once that head is ready to be verified. The new run builds, tests and publishes the head it is on. Nothing retries by itself.
- **Closing the debt.** When a release is published, `release-owed` closes only the owed issues whose head is an ancestor of the released SHA, and each close comment names the release and the head that carried it. An issue whose head is not contained in the release stays open.
- **Superseded runs.** A newer push to `main` supersedes an older run still waiting for a runner (the workflow's concurrency rule). That head gets no run of its own. The newer head's release contains its code, and the release notes name the head they were built from.
