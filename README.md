# Sigil

Brand identity and visual trademark ledger built on the Stacks blockchain. Sigil enables creators, studios, and organizations to register logos, color systems, typography, and design language as immutable on-chain records. Every registration captures the Stacks block height at the moment of submission, providing a tamper-proof timestamp that establishes provenance and priority without relying on any centralized authority.

---

## Table of Contents

- [Overview](#overview)
- [Features](#features)
- [Contract Architecture](#contract-architecture)
  - [Categories](#categories)
  - [Limits](#limits)
  - [Error Codes](#error-codes)
  - [Data Maps](#data-maps)
- [Contract Functions](#contract-functions)
  - [Public Functions](#public-functions)
  - [Read-Only Functions](#read-only-functions)
- [Installation](#installation)
- [Running Tests](#running-tests)
- [Deployment](#deployment)
- [Usage Examples](#usage-examples)
- [Security Considerations](#security-considerations)
- [License](#license)

---

## Overview

Sigil is a Clarity smart contract deployed on the Stacks blockchain. It acts as a decentralized registry for brand identity assets. Registrants submit a SHA-256 hash or IPFS CID of their primary asset alongside a metadata URI, which anchors the off-chain creative work to an immutable on-chain record. The contract supports full version histories, color palette storage, typography entries, classification tags, peer endorsements, and two-step ownership transfers.

Because Clarity is a decidable language that executes on Stacks, every registration inherits Bitcoin-grade finality through Stacks' Proof of Transfer consensus mechanism.

---

## Features

**Immutable Registration**
Each sigil is recorded with the Stacks block height at the time of submission. This timestamp cannot be altered after the fact and establishes a clear chain of priority for brand identity claims.

**Version History**
Owners can append versioned snapshots to any registered sigil. Every version stores its own asset hash, metadata URI, change notes, block height, and the principal who created it. The full history is retained on-chain.

**Color Palette Registry**
Up to 16 color entries can be attached to a sigil. Each entry stores a hex value, a human-readable name, and a semantic role such as primary, accent, or background.

**Typography Registry**
Up to 8 font entries can be attached to a sigil. Each entry records the font name, its role in the design system (heading, body, display), and an external URI for the font asset.

**Classification Tags**
Up to 8 tags can be added to a sigil for categorization and discoverability.

**Peer Endorsements**
Any Stacks principal can endorse a sigil once. Endorsements include a short note and are timestamped by block height, enabling a community-driven authenticity layer.

**Two-Step Ownership Transfer**
Ownership transfers require two transactions: the current owner proposes a recipient, and the recipient must explicitly accept. This prevents accidental or malicious transfers. The originating owner can cancel a pending request at any time.

**Permanent Revocation**
An owner can irreversibly revoke a sigil. Revocation sets a permanent flag and records the block height. Any pending transfer request is automatically cleared. Revoked sigils cannot be updated, versioned, endorsed, or transferred.

**Admin Transferability Control**
The contract deployer retains the ability to toggle the transferability flag on any sigil, providing an emergency override for compliance or dispute scenarios.

**Name Uniqueness**
Sigil names are globally unique within the registry. Attempting to register a name that is already taken returns an error before any state changes occur.

---

## Contract Architecture

### Categories

Each sigil must be assigned one of the following categories at registration time. Categories are represented as unsigned integers.

| Constant | Value | Description |
|---|---|---|
| CATEGORY-LOGO | 1 | Wordmarks, pictorial marks, combination marks |
| CATEGORY-COLOR | 2 | Standalone color system or palette |
| CATEGORY-TYPOGRAPHY | 3 | Type system or font family |
| CATEGORY-ICON | 4 | Icon set or individual icon |
| CATEGORY-MOTION | 5 | Animation, transition, or motion language |
| CATEGORY-SYSTEM | 6 | Full design system encompassing multiple elements |

### Limits

| Constant | Value | Scope |
|---|---|---|
| MAX-TAGS | 8 | Maximum tags per sigil |
| MAX-COLORS | 16 | Maximum color palette entries per sigil |
| MAX-FONTS | 8 | Maximum typography entries per sigil |

### Error Codes

| Constant | Code | Trigger Condition |
|---|---|---|
| ERR-NOT-AUTHORIZED | u100 | Caller lacks the required role (e.g., non-admin calling admin function, non-recipient accepting transfer) |
| ERR-ALREADY-REGISTERED | u101 | A sigil with the provided name already exists |
| ERR-NOT-FOUND | u102 | The requested sigil, version, color, or transfer record does not exist |
| ERR-INVALID-INPUT | u103 | A required field is empty, an invalid category was supplied, or a limit was exceeded |
| ERR-NOT-OWNER | u104 | The caller is not the owner of the sigil |
| ERR-TRANSFER-BLOCKED | u105 | The sigil is marked as non-transferable |
| ERR-ALREADY-REVOKED | u106 | The sigil has already been revoked |
| ERR-VERSION-EXISTS | u107 | A version with the computed version number already exists |
| ERR-ENDORSEMENT-EXISTS | u108 | The caller has already endorsed this sigil |

### Data Maps

**sigils** — The primary registry. Keyed by `sigil-id`. Stores owner, name, description, category, asset hash, metadata URI, registration and update block heights, revocation state, transferability flag, and version count.

**name-registry** — Maps a sigil name string to its `sigil-id`. Enforces global name uniqueness.

**owner-sigil-count** — Tracks how many sigils a given principal owns.

**owner-sigils** — An enumerable index mapping `(owner, index)` to `sigil-id`, allowing iteration over all sigils held by an address.

**sigil-versions** — Stores versioned snapshots keyed by `version-id`. Each record contains the parent `sigil-id`, version number, asset hash, metadata URI, change notes, block height, and the principal who created the version.

**sigil-version-index** — Maps `(sigil-id, version-number)` to `version-id` for direct lookup.

**sigil-colors** — Stores color palette entries keyed by `(sigil-id, color-index)`.

**sigil-color-count** — Tracks the number of color entries per sigil.

**sigil-fonts** — Stores typography entries keyed by `(sigil-id, font-index)`.

**sigil-font-count** — Tracks the number of font entries per sigil.

**sigil-tags** — Stores classification tags keyed by `(sigil-id, tag-index)`.

**sigil-tag-count** — Tracks the number of tags per sigil.

**endorsements** — Stores endorsement records keyed by `(sigil-id, endorser)`. Each record holds a block height and a short note.

**sigil-endorsement-count** — Tracks the number of endorsements per sigil.

**transfer-requests** — Stores pending two-step transfer proposals keyed by `sigil-id`. Each record holds the originating owner, the intended recipient, and the block height of the request.

---

## Contract Functions

### Public Functions

---

#### `register-sigil`

Registers a new brand identity asset. The caller becomes the owner. Returns the new `sigil-id` on success.

| Parameter | Type | Description |
|---|---|---|
| name | string-ascii 64 | Globally unique display name for the sigil |
| description | string-ascii 256 | Human-readable description of the brand asset |
| category | uint | One of the six category constants (1-6) |
| asset-hash | string-ascii 64 | SHA-256 hash or IPFS CID of the primary asset file |
| metadata-uri | string-ascii 256 | URI pointing to the off-chain metadata document |
| transferable | bool | Whether the sigil can be transferred to another owner |

Errors: `ERR-INVALID-INPUT`, `ERR-ALREADY-REGISTERED`

---

#### `update-sigil-metadata`

Updates the description and metadata URI of an existing sigil. The asset hash is intentionally immutable through this function; use `add-version` to record a new asset hash. Only the current owner may call this. Returns `(ok true)` on success.

| Parameter | Type | Description |
|---|---|---|
| sigil-id | uint | The ID of the sigil to update |
| description | string-ascii 256 | Updated description |
| metadata-uri | string-ascii 256 | Updated metadata URI |

Errors: `ERR-NOT-FOUND`, `ERR-NOT-OWNER`, `ERR-ALREADY-REVOKED`

---

#### `add-version`

Appends a new versioned snapshot to the sigil's history. Increments the sigil's `version-count` and updates the top-level `asset-hash` and `metadata-uri` to reflect the latest version. Only the current owner may call this. Returns the new `version-id` on success.

| Parameter | Type | Description |
|---|---|---|
| sigil-id | uint | The ID of the sigil to version |
| asset-hash | string-ascii 64 | SHA-256 hash or IPFS CID of the updated asset |
| metadata-uri | string-ascii 256 | URI for the updated metadata document |
| change-notes | string-ascii 256 | Notes describing what changed in this version |

Errors: `ERR-NOT-FOUND`, `ERR-NOT-OWNER`, `ERR-ALREADY-REVOKED`, `ERR-INVALID-INPUT`, `ERR-VERSION-EXISTS`

---

#### `add-color`

Adds a color entry to the sigil's palette. A maximum of 16 entries are permitted. Returns the zero-based `color-index` of the new entry on success.

| Parameter | Type | Description |
|---|---|---|
| sigil-id | uint | The ID of the sigil |
| hex-value | string-ascii 7 | Hex color string, e.g. `#FF5733` |
| color-name | string-ascii 32 | Human-readable color name |
| color-role | string-ascii 32 | Semantic role, e.g. `primary`, `accent`, `background` |

Errors: `ERR-NOT-FOUND`, `ERR-NOT-OWNER`, `ERR-ALREADY-REVOKED`, `ERR-INVALID-INPUT`

---

#### `update-color`

Updates an existing color entry in the sigil's palette. The `color-index` must refer to an entry that was previously added. Returns `(ok true)` on success.

| Parameter | Type | Description |
|---|---|---|
| sigil-id | uint | The ID of the sigil |
| color-index | uint | Zero-based index of the color entry to update |
| hex-value | string-ascii 7 | Updated hex color string |
| color-name | string-ascii 32 | Updated color name |
| color-role | string-ascii 32 | Updated semantic role |

Errors: `ERR-NOT-FOUND`, `ERR-NOT-OWNER`, `ERR-ALREADY-REVOKED`, `ERR-INVALID-INPUT`

---

#### `add-font`

Adds a typography entry to the sigil. A maximum of 8 entries are permitted. Returns the zero-based `font-index` of the new entry on success.

| Parameter | Type | Description |
|---|---|---|
| sigil-id | uint | The ID of the sigil |
| font-name | string-ascii 64 | Name of the typeface |
| font-role | string-ascii 32 | Semantic role, e.g. `heading`, `body`, `display` |
| font-uri | string-ascii 256 | URI linking to the font asset or license |

Errors: `ERR-NOT-FOUND`, `ERR-NOT-OWNER`, `ERR-ALREADY-REVOKED`, `ERR-INVALID-INPUT`

---

#### `add-tag`

Adds a classification tag to the sigil. A maximum of 8 tags are permitted. Returns the zero-based `tag-index` on success.

| Parameter | Type | Description |
|---|---|---|
| sigil-id | uint | The ID of the sigil |
| tag | string-ascii 32 | Classification tag string |

Errors: `ERR-NOT-FOUND`, `ERR-NOT-OWNER`, `ERR-ALREADY-REVOKED`, `ERR-INVALID-INPUT`

---

#### `endorse-sigil`

Records a one-time endorsement from the calling principal. Any Stacks address can endorse any active sigil, but only once. Endorsements are permanently stored on-chain and cannot be retracted. Returns `(ok true)` on success.

| Parameter | Type | Description |
|---|---|---|
| sigil-id | uint | The ID of the sigil to endorse |
| note | string-ascii 128 | A short note accompanying the endorsement |

Errors: `ERR-NOT-FOUND`, `ERR-ALREADY-REVOKED`, `ERR-ENDORSEMENT-EXISTS`

---

#### `request-transfer`

Initiates a two-step ownership transfer by recording a pending request. The sigil must be marked as transferable. The caller must be the current owner and cannot request a transfer to themselves. Returns `(ok true)` on success.

| Parameter | Type | Description |
|---|---|---|
| sigil-id | uint | The ID of the sigil to transfer |
| to | principal | The intended new owner |

Errors: `ERR-NOT-FOUND`, `ERR-NOT-OWNER`, `ERR-ALREADY-REVOKED`, `ERR-TRANSFER-BLOCKED`, `ERR-INVALID-INPUT`

---

#### `accept-transfer`

Completes a pending ownership transfer. Must be called by the principal named as the recipient in the corresponding `transfer-requests` entry. Updates the sigil owner, records the new owner in the owner index, and deletes the transfer request. Returns `(ok true)` on success.

| Parameter | Type | Description |
|---|---|---|
| sigil-id | uint | The ID of the sigil being transferred |

Errors: `ERR-NOT-FOUND`, `ERR-NOT-AUTHORIZED`, `ERR-ALREADY-REVOKED`

---

#### `cancel-transfer`

Cancels a pending transfer request. Must be called by the principal who originally submitted the request. Returns `(ok true)` on success.

| Parameter | Type | Description |
|---|---|---|
| sigil-id | uint | The ID of the sigil whose transfer request should be cancelled |

Errors: `ERR-NOT-FOUND`, `ERR-NOT-AUTHORIZED`

---

#### `revoke-sigil`

Permanently revokes a sigil. This action is irreversible. The sigil's `is-revoked` flag is set to `true`, the block height is recorded in `revoked-at`, and any pending transfer request is deleted. After revocation the sigil cannot be updated, versioned, endorsed, or transferred. Only the current owner may revoke. Returns `(ok true)` on success.

| Parameter | Type | Description |
|---|---|---|
| sigil-id | uint | The ID of the sigil to revoke |

Errors: `ERR-NOT-FOUND`, `ERR-NOT-OWNER`, `ERR-ALREADY-REVOKED`

---

#### `admin-set-transferable`

Allows the contract owner (the principal that deployed the contract) to set the transferability flag on any sigil. This is an administrative override intended for compliance or dispute resolution. Returns `(ok true)` on success.

| Parameter | Type | Description |
|---|---|---|
| sigil-id | uint | The ID of the sigil to modify |
| transferable | bool | The new transferability state |

Errors: `ERR-NOT-AUTHORIZED`, `ERR-NOT-FOUND`

---

### Read-Only Functions

These functions do not modify state and can be called without submitting a transaction.

| Function | Parameters | Returns | Description |
|---|---|---|---|
| `get-sigil` | sigil-id: uint | optional sigil tuple | Returns the full sigil record for the given ID |
| `get-sigil-by-name` | name: string-ascii 64 | optional sigil tuple | Looks up a sigil by its unique name |
| `get-sigil-id-by-name` | name: string-ascii 64 | optional `{sigil-id: uint}` | Returns the ID associated with a name |
| `get-version` | version-id: uint | optional version tuple | Returns a version record by its global version ID |
| `get-sigil-version` | sigil-id: uint, version-number: uint | optional version tuple | Returns a specific version of a sigil by version number |
| `get-color` | sigil-id: uint, color-index: uint | optional color tuple | Returns a color palette entry |
| `get-font` | sigil-id: uint, font-index: uint | optional font tuple | Returns a typography entry |
| `get-tag` | sigil-id: uint, tag-index: uint | optional tag tuple | Returns a tag entry |
| `get-endorsement` | sigil-id: uint, endorser: principal | optional endorsement tuple | Returns an endorsement record |
| `get-transfer-request` | sigil-id: uint | optional transfer-request tuple | Returns a pending transfer request |
| `get-owner-sigil-at-index` | owner: principal, index: uint | optional `{sigil-id: uint}` | Returns the sigil ID at a given index in the owner's collection |
| `get-owner-total` | owner: principal | uint | Returns the total number of sigils registered by an owner |
| `get-total-registered` | — | uint | Returns the total number of sigils ever registered |
| `get-total-revoked` | — | uint | Returns the total number of sigils that have been revoked |
| `get-next-sigil-id` | — | uint | Returns the ID that will be assigned to the next registration |
| `get-color-count-for` | sigil-id: uint | uint | Returns the number of color entries for a sigil |
| `get-font-count-for` | sigil-id: uint | uint | Returns the number of font entries for a sigil |
| `get-tag-count-for` | sigil-id: uint | uint | Returns the number of tags for a sigil |
| `get-endorsement-count-for` | sigil-id: uint | uint | Returns the number of endorsements for a sigil |
| `is-name-taken` | name: string-ascii 64 | bool | Returns true if the name is already registered |
| `get-revoke-status` | sigil-id: uint | bool | Returns the revocation state of a sigil |
| `sigil-owner` | sigil-id: uint | optional principal | Returns the current owner of a sigil |

---

## Installation

### Prerequisites

- [Clarinet](https://docs.hiro.so/clarinet/getting-started) version 2.0.0 or later
- [Node.js](https://nodejs.org/) 18 or later (required for the Clarinet test runner)
- Git

### Install Clarinet

**macOS (Homebrew)**

```bash
brew install clarinet
```

**Linux and Windows (via cargo)**

```bash
cargo install clarinet
```

Verify the installation:

```bash
clarinet --version
```

### Clone the Repository

```bash
git clone https://github.com/your-org/sigil.git
cd sigil
```

### Project Structure

```
sigil/
  contracts/
    sigil.clar
  tests/
    sigil.test.ts
  Clarinet.toml
  package.json
  README.md
```

### Initialize Dependencies

```bash
npm install
```

---

## Running Tests

Clarinet provides a built-in test harness powered by Deno. Tests are written in TypeScript using the Clarinet SDK.

Run all tests:

```bash
clarinet test
```

Run a specific test file:

```bash
clarinet test tests/sigil.test.ts
```

Check the contract for syntax and type errors without running tests:

```bash
clarinet check
```

Launch an interactive REPL session to call functions manually:

```bash
clarinet console
```

Example REPL session:

```
>> (contract-call? .sigil register-sigil "AcmeCorp" "Primary brand identity" u1 "abc123def456..." "ipfs://Qm..." true)
(ok u1)

>> (contract-call? .sigil get-sigil u1)
(some {owner: ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM, name: "AcmeCorp", ...})
```

---

## Deployment

### Testnet Deployment

1. Generate or import a Stacks testnet account and fund it with testnet STX from the [Stacks testnet faucet](https://explorer.hiro.so/sandbox/faucet?chain=testnet).

2. Configure your deployer account in `Clarinet.toml` under `[accounts]` or set the private key in your environment.

3. Deploy using the Clarinet CLI:

```bash
clarinet deployments generate --low-cost --testnet
clarinet deployments apply -p deployments/default.testnet-plan.yaml
```

4. Confirm the deployment by looking up the contract on the [Stacks Explorer](https://explorer.hiro.so/?chain=testnet).

### Mainnet Deployment

1. Ensure your deployer wallet holds sufficient STX to cover the transaction fee. Large contracts typically require between 1 and 5 STX.

2. Generate the mainnet deployment plan:

```bash
clarinet deployments generate --low-cost --mainnet
```

3. Review the generated plan file under `deployments/` to confirm the contract source and fee estimate.

4. Apply the deployment:

```bash
clarinet deployments apply -p deployments/default.mainnet-plan.yaml
```

5. The contract address will follow the pattern `<deployer-address>.sigil`. Verify the deployment on the [Stacks Mainnet Explorer](https://explorer.hiro.so/).

### Post-Deployment Verification

After deployment, confirm the contract is live by calling a read-only function:

```bash
curl https://api.mainnet.hiro.so/v2/contracts/call-read/<deployer-address>/sigil/get-total-registered \
  -X POST \
  -H "Content-Type: application/json" \
  -d '{"sender": "<deployer-address>", "arguments": []}'
```

---

## Usage Examples

### Register a Logo

```clarity
(contract-call? .sigil register-sigil
  "NovaBrand-Logo"
  "Primary wordmark for NovaBrand Inc."
  u1
  "e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855"
  "ipfs://QmYwAPJzv5CZsnA625s3Xf2nemtYgPpHdWEz79ojWnPbdG"
  true
)
```

### Add a Color Palette Entry

```clarity
(contract-call? .sigil add-color
  u1
  "#1A1A2E"
  "Midnight Navy"
  "primary"
)
```

### Add a Font Entry

```clarity
(contract-call? .sigil add-font
  u1
  "Inter"
  "body"
  "https://fonts.google.com/specimen/Inter"
)
```

### Publish a New Version

```clarity
(contract-call? .sigil add-version
  u1
  "a665a45920422f9d417e4867efdc4fb8a04a1f3fff1fa07e998e86f7f7a27ae3"
  "ipfs://QmNewVersionCID"
  "Refined letterforms and updated color contrast ratios"
)
```

### Initiate and Accept a Transfer

```clarity
;; Owner initiates
(contract-call? .sigil request-transfer
  u1
  'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKQVX8X0G
)

;; Recipient accepts (called by the recipient's wallet)
(contract-call? .sigil accept-transfer u1)
```

### Endorse a Sigil

```clarity
(contract-call? .sigil endorse-sigil
  u1
  "Verified this mark at the NovaBrand brand launch event, March 2026."
)
```

---

## Security Considerations

**Immutable Timestamps**
Block heights recorded at registration, versioning, and revocation cannot be altered. However, the `asset-hash` field on the top-level sigil record is updated when `add-version` is called. To recover any historical asset hash, query the `sigil-versions` map using the appropriate version number.

**Asset Hash Responsibility**
The contract stores the hash you provide but does not verify that it corresponds to any real file. It is the registrant's responsibility to compute a correct SHA-256 hash or IPFS CID of the asset and to ensure the underlying file is stored durably off-chain.

**Revocation is Irreversible**
Once `revoke-sigil` is called there is no recovery path. Ownership cannot be transferred and the sigil cannot be updated. Consider this carefully before revoking a production brand asset.

**Contract Owner Privilege**
The `CONTRACT-OWNER` constant is bound to `tx-sender` at deployment time. This principal has the exclusive ability to call `admin-set-transferable`. Control over the deploying wallet is therefore critical to the expected governance of the registry.

**Two-Step Transfers**
The transfer mechanism requires explicit acceptance by the recipient. This protects against transfers to contracts that cannot call `accept-transfer` and against accidental sends to wrong addresses. Always verify the recipient address before calling `request-transfer`.

**Name Squatting**
Name registration is first-come, first-served with no dispute resolution built into the contract. Registrants should record their sigil as early as possible to establish on-chain priority.

---

## License

This project is released under the MIT License. See `LICENSE` for full terms.