# solidcraft-actions

GitHub Action that installs [`solidcraft-cli`](https://github.com/tangency-labs/solidcraft) and adds it to `PATH`.

```yaml
- uses: paulvollmer/solidcraft-actions@v1
  with:
    version: "0.65.0"
```

`@v1` is the action release. It is separate from the SolidCraft version the step installs.

## Inputs

| Input | Default | Meaning |
| --- | --- | --- |
| `version` | `latest` | Release to install, with or without a leading `v` |
| `token` | `${{ github.token }}` | Token sent to the GitHub API when resolving `latest` |

## Outputs

| Output | Meaning |
| --- | --- |
| `version` | Installed version, without a leading `v` |
| `bin` | Absolute path of the `solidcraft-cli` executable |

## Examples

Install one release:

```yaml
- uses: paulvollmer/solidcraft-actions@v1
  with:
    version: "0.65.0"
```

Install the current SolidCraft release:

```yaml
- uses: paulvollmer/solidcraft-actions@v1
```

## What the step does

The action downloads a CLI archive and `SHA256SUMS.txt` from `tangency-labs/solidcraft`, checks the hash, and extracts the binary into an empty directory in the runner tool cache. `latest` is read with `jq`. Linux and macOS runners are supported.

| Runner | Archive |
| --- | --- |
| Linux X64 | `solidcraft-cli-<version>-linux-x86_64.tar.gz` |
| Linux ARM64 | `solidcraft-cli-<version>-linux-aarch64.tar.gz` |
| macOS ARM64 | `solidcraft-cli-<version>-macos-aarch64.zip` |
| macOS X64 | `solidcraft-cli-<version>-macos-x86_64.zip` |

The step fails when the checksum does not match, when the archive does not contain exactly one `solidcraft-cli` binary, or when `solidcraft-cli --version` does not print the requested version.

## Develop

```bash
make test
```

`make test` checks version parsing, archive names, and checksum verification. It does not download a release. The GitHub workflow installs the CLI on Ubuntu and macOS.

## License

MIT or Apache-2.0, at your option. See [LICENSE-MIT](LICENSE-MIT) and [LICENSE-APACHE](LICENSE-APACHE).
