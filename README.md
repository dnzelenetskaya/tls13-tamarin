# TLS 1.3 handshake in Tamarin

A symbolic model of the TLS 1.3 full (EC)DHE handshake ([RFC 8446](https://www.rfc-editor.org/rfc/rfc8446)) for the [Tamarin prover](https://tamarin-prover.com), with machine-checked proofs of key secrecy, forward secrecy, KCI resistance and mutual authentication.

## What is modelled

```text
Client                                              Server
ClientHello (nc, g^x)              ───────▶
                                                    ServerHello (ns, g^y)
                                                    [CertificateRequest]
                                                    Certificate (pk_S)
                                                    CertificateVerify  sig_S(H(CH..Cert))
                                   ◀───────         Finished  mac(fk_S, H(CH..CV))
[Certificate (pk_C)]
[CertificateVerify  sig_C(H(CH..Cert_C))]
Finished  mac(fk_C, H(CH..))       ───────▶
```

- Both key shares, the key schedule with handshake secret, client and server handshake traffic secrets, master secret and application traffic secrets, with labels from RFC 8446, Section 7.1.
- Server authentication with CertificateVerify over the transcript hash.
- Both Finished MACs keyed with keys derived from the handshake traffic secrets.
- Optional client authentication with CertificateRequest, client Certificate and CertificateVerify.

The attacker controls the network (Dolev–Yao) and may corrupt any long-term signing key at any time and reveal the ephemeral DH exponent of any session.

### Abstractions

- HKDF-Extract and HKDF-Expand-Label are one free function `kdf(label, secret, context)`.
- Messages after ServerHello are sent in clear instead of under the handshake traffic key. This only gives the attacker more, so the results carry over to the encrypted handshake.
- A certificate is the binding `!Pk(A, pk(ltk))` created by an honest CA.
- Version and cipher suite negotiation, PSK resumption, 0-RTT, HelloRetryRequest and the record layer are out of scope.

## Results

Tamarin 1.12.0 with Maude 3.5.1, one lemma per process, Apple Silicon laptop.

| Lemma | Property | Result | Time |
|---|---|---|---|
| `executable_server_auth` | an honest server-only handshake completes | verified, 14 steps | 18 s |
| `executable_mutual_auth` | an honest mutually authenticated handshake completes | verified, 16 steps | 15 s |
| `client_key_secrecy_pfs` | the client's traffic secret stays secret even if both long-term keys leak after the handshake (forward secrecy) | verified, 33 steps | 10 s |
| `server_key_secrecy_pfs_kci` | the same for the server in mutual mode, even if the server's own key is compromised (KCI) | verified, 30 steps | 10 s |
| `server_authentication_injective` | injective agreement of the client with the server on nonces, key shares and traffic secrets | verified, 29 steps | 9 s |
| `client_authentication_injective` | injective agreement of the server with the client in mutual mode, KCI included | verified, 18 steps | 9 s |
| `attack_secrecy_without_corruption_guard` | sanity check, a server key leaked before the handshake breaks secrecy | falsified, attack found | 26 s |
| `attack_no_client_auth_in_server_only_mode` | sanity check, a server-only handshake does not authenticate the client | falsified, attack found | 13 s |

The two `attack_` lemmas are expected to fail. They show that the attacker in the model is strong enough and that the corruption guards in the secrecy and authentication lemmas cannot be dropped.

## Running

```bash
brew install tamarin-prover   # or see https://tamarin-prover.com/manual/master/book/002_installation.html
./prove.sh                    # proves every lemma in parallel, logs go to logs/
tamarin-prover interactive .  # browse the proofs and attack traces in the GUI
```

## Related work

C. Cremers, M. Horvat, J. Hoyland, S. Scott, T. van der Merwe. *A Comprehensive Symbolic Analysis of TLS 1.3.* ACM CCS 2017. Their model covers far more of the protocol (PSK, 0-RTT, post-handshake messages). This model is a compact, readable version of the core handshake, written as a teaching example of how to state and prove AKE properties in Tamarin.

## License

MIT
