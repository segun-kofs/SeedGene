# SeedGene

A Clarity smart contract for tokenizing agricultural seed batches with on-chain genetic verification data and verifiable origin metadata on the Stacks blockchain.

## Overview

SeedGene provides a decentralized solution for tracking and verifying agricultural seed batches throughout the supply chain. Each seed batch is tokenized as a non-fungible token (NFT), enabling transparent ownership tracking, genetic verification, and complete traceability from farm to distribution.

## Features

- **NFT-Based Seed Batch Certificates**: Each seed batch is represented as a unique NFT, providing proof of ownership and authenticity
- **Genetic Verification System**: Authorized verifiers can validate genetic data with cryptographic hashes and lab verification records
- **Complete Traceability**: Full ownership transfer history is maintained on-chain for supply chain transparency
- **Verifier Authorization**: Contract owner can manage a whitelist of authorized genetic verification entities
- **Metadata Support**: Optional external metadata URI for extended off-chain information
- **Origin Documentation**: Records harvest date, location, seed variety, and quantity for each batch

## Technical Specifications

| Specification | Details |
|--------------|---------|
| Blockchain | Stacks |
| Language | Clarity |
| Version | 1.0.0 |
| Token Standard | Non-Fungible Token (NFT) |
| Contract Name | SeedGene |

### Data Structures

**Seed Batch Record:**
- `owner`: Principal address of the batch owner
- `seed-variety`: Seed type identifier (64 ASCII characters max)
- `genetic-hash`: 32-byte cryptographic hash of genetic data
- `origin-location`: Geographic origin (128 ASCII characters max)
- `harvest-date`: Block height or timestamp of harvest
- `quantity-kg`: Batch quantity in kilograms
- `is-verified`: Boolean verification status
- `verified-by`: Optional principal of the verifier
- `verification-date`: Optional block height of verification
- `created-at`: Block height at registration
- `metadata-uri`: Optional external metadata link (256 ASCII characters max)

### Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u100 | ERR_NOT_AUTHORIZED | Caller lacks required permissions |
| u101 | ERR_BATCH_NOT_FOUND | Specified batch ID does not exist |
| u102 | ERR_BATCH_ALREADY_EXISTS | Batch ID already registered |
| u103 | ERR_INVALID_GENETIC_HASH | Genetic hash is empty or invalid |
| u104 | ERR_INVALID_BATCH_ID | Invalid batch identifier |
| u105 | ERR_NOT_BATCH_OWNER | Caller is not the batch owner |
| u106 | ERR_BATCH_ALREADY_VERIFIED | Batch has already been verified |
| u107 | ERR_NOT_VERIFIER | Caller is not an authorized verifier |
| u108 | ERR_TRANSFER_FAILED | NFT transfer operation failed |

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) (v1.0.0 or later)
- [Node.js](https://nodejs.org/) (v16 or later)
- [Stacks Wallet](https://www.hiro.so/wallet) for deployment

### Setup

1. Clone the repository:
```bash
git clone https://github.com/your-org/SeedGene.git
cd SeedGene
```

2. Install dependencies:
```bash
cd SeedGene_contract
npm install
```

3. Verify the installation:
```bash
clarinet check
```

## Usage Examples

### Register a New Seed Batch

```clarity
(contract-call? .SeedGene register-seed-batch
    "Wheat-HRW-2024"                           ;; seed-variety
    0x1234567890abcdef1234567890abcdef1234567890abcdef1234567890abcdef  ;; genetic-hash (32 bytes)
    "Kansas, USA - Farm District 7"            ;; origin-location
    u175000                                    ;; harvest-date (block height)
    u5000                                      ;; quantity-kg
    (some "ipfs://QmXyz...")                   ;; metadata-uri (optional)
)
```

### Transfer Batch Ownership

```clarity
(contract-call? .SeedGene transfer-batch
    u1                                         ;; batch-id
    'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKQ9H6DPR  ;; new-owner
)
```

### Verify Genetic Data (Authorized Verifiers Only)

```clarity
(contract-call? .SeedGene verify-genetic-data
    u1                                         ;; batch-id
    "PCR-DNA-Sequencing"                       ;; verification-method
    "LAB-USDA-2024-001"                        ;; lab-id
    0xabcdef1234567890abcdef1234567890abcdef1234567890abcdef1234567890  ;; test-results-hash
)
```

### Query Batch Information

```clarity
;; Get full batch details
(contract-call? .SeedGene get-seed-batch u1)

;; Check verification status
(contract-call? .SeedGene is-batch-verified u1)

;; Get verification record
(contract-call? .SeedGene get-verification-record u1)

;; Verify a genetic hash matches stored data
(contract-call? .SeedGene verify-genetic-hash u1 0x1234...)

;; Get transfer history
(contract-call? .SeedGene get-transfer-record u1 u0)  ;; First transfer
(contract-call? .SeedGene get-transfer-count u1)      ;; Total transfers
```

### Manage Verifiers (Contract Owner Only)

```clarity
;; Add an authorized verifier
(contract-call? .SeedGene add-verifier 'SP3FBR2AGK5H9QBDH3EEN6DF8EK8JY7RX8QJ5SVTE)

;; Remove a verifier
(contract-call? .SeedGene remove-verifier 'SP3FBR2AGK5H9QBDH3EEN6DF8EK8JY7RX8QJ5SVTE)

;; Check if address is a verifier
(contract-call? .SeedGene is-verifier 'SP3FBR2AGK5H9QBDH3EEN6DF8EK8JY7RX8QJ5SVTE)
```

## Contract Functions Documentation

### Public Functions

| Function | Parameters | Description |
|----------|------------|-------------|
| `register-seed-batch` | seed-variety, genetic-hash, origin-location, harvest-date, quantity-kg, metadata-uri | Registers a new seed batch and mints an NFT certificate |
| `transfer-batch` | batch-id, new-owner | Transfers batch ownership to a new address |
| `add-verifier` | verifier | Adds an authorized verifier (owner only) |
| `remove-verifier` | verifier | Removes an authorized verifier (owner only) |
| `verify-genetic-data` | batch-id, verification-method, lab-id, test-results-hash | Records genetic verification for a batch |
| `update-metadata-uri` | batch-id, new-uri | Updates the metadata URI for a batch |

### Read-Only Functions

| Function | Parameters | Returns |
|----------|------------|---------|
| `get-seed-batch` | batch-id | Full batch record or none |
| `get-batch-owner` | batch-id | Owner principal or error |
| `is-batch-verified` | batch-id | Boolean verification status |
| `get-verification-record` | batch-id | Verification details or none |
| `is-verifier` | address | Boolean verifier status |
| `get-total-batches` | none | Total registered batch count |
| `get-transfer-record` | batch-id, transfer-index | Transfer record or none |
| `get-transfer-count` | batch-id | Number of transfers for batch |
| `verify-genetic-hash` | batch-id, hash-to-verify | Boolean hash match result |
| `get-batch-by-token-id` | token-id | Batch record by NFT ID |
| `get-contract-owner` | none | Contract owner principal |

## Deployment Guide

### Local Testing with Clarinet

1. Start the Clarinet console:
```bash
cd SeedGene_contract
clarinet console
```

2. Run the test suite:
```bash
clarinet test
```

Or using Vitest:
```bash
npm test
```

### Testnet Deployment

1. Configure your deployment settings in `settings/Testnet.toml`

2. Deploy to testnet:
```bash
clarinet deployments generate --testnet
clarinet deployments apply -p deployments/default.testnet-plan.yaml
```

### Mainnet Deployment

1. Configure mainnet settings in `settings/Mainnet.toml`

2. Ensure sufficient STX balance for deployment fees

3. Deploy to mainnet:
```bash
clarinet deployments generate --mainnet
clarinet deployments apply -p deployments/default.mainnet-plan.yaml
```

## Project Structure

```
SeedGene/
├── README.md
├── SeedGene_contract/
│   ├── Clarinet.toml           # Clarinet project configuration
│   ├── contracts/
│   │   └── SeedGene.clar       # Main smart contract
│   ├── settings/               # Network deployment settings
│   ├── tests/                  # Contract test files
│   ├── package.json            # Node.js dependencies
│   ├── tsconfig.json           # TypeScript configuration
│   └── vitest.config.js        # Test runner configuration
```

## Security Notes

### Access Control
- Only the contract owner can add or remove authorized verifiers
- Only batch owners can transfer their batches or update metadata
- Only authorized verifiers can verify genetic data
- Batches can only be verified once to prevent tampering

### Data Integrity
- Genetic hashes are stored as 32-byte buffers for cryptographic verification
- Transfer history is immutable once recorded
- Verification records cannot be modified after creation

### Best Practices
- Verify the contract address before interacting
- Use hardware wallets for high-value batch management
- Validate genetic hashes off-chain before on-chain verification
- Regularly audit the list of authorized verifiers
- Store backup copies of metadata URIs off-chain

### Limitations
- Genetic hash validation occurs off-chain; the contract only stores and compares hashes
- Metadata URIs point to external storage; availability depends on external systems
- Contract does not include pause functionality for emergency stops

## License

This project is open source. See the LICENSE file for details.

## Contributing

Contributions are welcome. Please submit pull requests with clear descriptions of changes and ensure all tests pass before submission.
