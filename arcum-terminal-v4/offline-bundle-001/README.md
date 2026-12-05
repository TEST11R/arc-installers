# V4 offline toolchain — transfer manifest

**Status: archives prepared and verified on the laboratory host, binary upload pending. This directory contains checksums and instructions only; it is not a downloadable compiler bundle yet.**

- Rust and Cargo 1.89.0, x86_64-unknown-linux-gnu.
- Rust archive: 258178113 bytes, six parts (48 MiB maximum).
- Public crates.io cache: 43564626 bytes, 204 locked crate archives checked against lockfile checksums.
- No private source tree, Git credentials, Cargo configuration, signing keys, or customer data.
- Private Git dependencies, source checkouts, index completeness, platform build prerequisites and actual compilation still require qualification. No GitHub Actions.

Once the seven binary files have been uploaded using authorized repository access, fetch them into a fresh local directory alongside the checksum files. Verify and reconstruct:

    sha256sum -c PART-SHA256SUMS
    cat rust-1.89.0-x86_64-linux.tar.zst.part-* > rust-1.89.0-x86_64-linux.tar.zst
    sha256sum -c SHA256SUMS
    zstd -t rust-1.89.0-x86_64-linux.tar.zst v4-locked-crates-io.tar.zst

The archive is a laboratory copy of an installed toolchain, not a newly qualified release. Verify provenance, archive member paths, relocation and dependencies in an isolated environment before executing. Never commit credentials to enable upload. Use an authenticated Git client with the minimum required repository permission. The sandbox transfer is not verified.

## ZIP transfer variant

The ZIP was created and its member CRCs and reconstructed split-file SHA-256 verified on the lab host. Size: 301743320 bytes. Six parts, each at most 48 MiB. This branch contains only manifests, not the ZIP bytes. A single ZIP exceeds GitHub's normal Git file limit. Repository authentication is unavailable from the lab host; use authorized Git access for split files or authenticated release-asset upload. Local sandbox download remains blocked. After the parts have actually been transferred, use:

    sha256sum -c ZIP-PART-SHA256SUMS
    cat v4-offline-dependencies.zip.part-* > v4-offline-dependencies.zip
    sha256sum -c ZIP-SHA256SUMS
    unzip -t v4-offline-dependencies.zip

Then extract in a fresh local directory and verify the included SHA256SUMS. No build qualification from ZIP integrity alone.
