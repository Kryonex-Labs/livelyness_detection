# Server-side verification

The liveness check runs on a device you do not control. Anything it reports can be forged. If the result feeds a security decision, the decision must be made on your server.

## Threat model

Assume an attacker can:

- patch or instrument the app and call your API directly, without the package;
- feed a virtual camera or injected frames to the package;
- edit `CapturedImage` fields (`completedSteps`, `didCaptureAutomatically`) or swap the JPEG;
- replay an old, legitimate result.

`completedSteps` and `didCaptureAutomatically` therefore prove nothing on their own. See [security-and-anti-spoofing.md](security-and-anti-spoofing.md).

## Recommended design

1. **Server-issued challenge.** The server creates a random, single-use challenge for the session: a nonce plus an ordered step list (for example `[turnLeft, blink, smile]`), with a short TTL.
2. **Run the challenge.** The app passes that list as `DetectionConfig.steps`, in the order received, and calls `LivelynessDetection.detect()`.
3. **Upload the image.** The app sends the nonce, the JPEG bytes and the `completedSteps` it got. Upload the image itself, not only a result.
4. **Check on the server.**
   - The nonce exists, is unexpired, belongs to this session/user, and has not been used. Mark it used atomically.
   - `completedSteps` matches the issued sequence.
   - Compute the image hash on the server from the uploaded bytes. Do not trust a hash supplied by the client.
   - Inspect the image: format, size, decodability, face present, and whatever server-side face or PAD analysis you run.
   - Record the server timestamps for issue and receipt and reject results that took implausibly long or short.
5. **Bind and store the outcome.** Tie nonce, session, user, server-computed image hash and timestamps together in one record. Make the decision from that record.
6. **Delete the image** after verification unless you have a documented need and consent to keep it. See [privacy-and-consent.md](privacy-and-consent.md).

A server-issued nonce only limits replay of old results. It does not stop a live attacker who relays the challenge to a prepared video or a deepfake; that needs server-side PAD.

## Sequence

```
App                              Server
 |  POST /liveness/session         |
 |-------------------------------->|  create nonce, steps, TTL (e.g. 60s), single use
 |  {nonce, steps}                 |
 |<--------------------------------|
 |  detect(steps = steps)          |
 |  (user completes steps)         |
 |  POST /liveness/verify          |
 |  nonce, JPEG, completedSteps    |
 |-------------------------------->|  check nonce unused/unexpired/session-bound
 |                                 |  mark nonce used
 |                                 |  hash JPEG bytes, inspect image
 |                                 |  compare completedSteps to issued steps
 |                                 |  store {nonce, session, hash, times}
 |  result                         |  delete image
 |<--------------------------------|
 |  capturedImage.delete()         |
```

## Device and app attestation

Play Integrity (Android) and App Attest (iOS) can tell your server that the request came from your genuine app on a genuine device. They attest the app, not the face: they do not show that the person in front of the camera is live or that the frames came from a real camera. Use them to raise the cost of running a patched client, alongside, not instead of, image-level checks.

## Why not an HMAC in the client

Signing the result with an HMAC whose secret ships inside the app does not add security. The secret can be extracted from the binary, after which an attacker can sign any forged result. The signature then proves nothing about the face or the device. Issue #40 was closed for this reason. If you need tamper evidence, it has to come from the server (nonce, server-side hashing) or from platform attestation.

## Checklist

- [ ] Nonce is random, server-generated, single use, short TTL, bound to session.
- [ ] Steps come from the server and are compared with `completedSteps`.
- [ ] Image hashed and analysed on the server, not trusted from the client.
- [ ] Attestation (Play Integrity / App Attest) verified server-side, if used.
- [ ] Image deleted after verification; no image or path in logs.
