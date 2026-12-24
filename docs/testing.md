# Testing SafariHome

## Local checks

Run `./scripts/test.sh` to check URL acceptance, type-check the Swift sources, and validate Info.plist. This does not control Safari or change the default browser.

Run `./build.sh universal` to compile and verify both slices of the app bundle. The archive is suitable for local testing. Ad hoc signing does not verify the identity of the publisher.

## Check the downloaded archive

Download the ZIP and the matching SHA256SUMS file from the [same release](https://github.com/zv3zdochka/SafariHome/releases). In the folder containing both files, run the following command before extracting the app.

```sh
shasum -a 256 -c SHA256SUMS
```

Expect `SafariHome-universal.zip: OK`. If Safari extracted the archive automatically, download the ZIP again with automatic opening of downloaded files disabled. The checksum checks file integrity. It cannot authenticate the publisher.

## Manual system test

Install and enable SafariHome as described in the [README](../README.md#install). Use a regular window and a disposable group with two tabs. Record the initial number of windows and visible tabs. Use a fresh fragment on each run to tell test pages apart.

```sh
open "https://example.com/#safarihome-$(uuidgen)"
```

| Starting state | Expected result |
| --- | --- |
| Regular tabs | One additional regular tab in the same window. |
| A named group | One additional regular tab. The named group retains its two tabs. |
| A minimized group window | The original window returns and displays the test tab. |
| A hidden sidebar | The sidebar returns to its hidden state. |
| Two minimized windows | One existing window opens. The overall window count stays unchanged. |

Close only the tabs created for testing. If a check fails, include the macOS and Safari versions, the starting window state, and the expected and observed behavior in a [new issue](https://github.com/zv3zdochka/SafariHome/issues/new). Use example.com to reproduce the problem and omit private links and screenshots of personal tabs.

## Scope of verification

The routing logic used by this release was exercised with macOS 26.5.2 on Apple silicon in the local 1.0.2 build. A separate process passed HTTPS links to the macOS default handler. Each of the 11 named groups and the regular tabs was tested with both windows minimized. All 12 cases preserved the set of window UUIDs, restored the target window, and opened the unique test URL in one new regular tab.

The public 1.0.3 build adds English dialogs, artwork and universal packaging. The archive passed local input, compilation, architecture and signature checks. The public binary has its own signature and requires its own Accessibility grant. The full window test has not been repeated with that signature. Intel hardware and older macOS releases have not been tested.
