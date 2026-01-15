# InvestorVault

A decentralized investor voting protocol built on the Stacks blockchain using Clarity smart contracts. InvestorVault tokenizes shareholder rights with delegation support and on-chain vote aggregation for collective decision-making.

## Table of Contents

- [Overview](#overview)
- [Features](#features)
- [Technical Specifications](#technical-specifications)
- [Installation](#installation)
- [Usage Examples](#usage-examples)
- [Contract Functions](#contract-functions)
- [Deployment Guide](#deployment-guide)
- [Security Notes](#security-notes)
- [License](#license)

## Overview

InvestorVault enables organizations to manage shareholder voting rights on-chain. Token holders can create proposals, vote on active proposals, and delegate their voting power to trusted representatives. The protocol implements quorum requirements and automatic vote tallying for transparent governance.

## Features

### Core Functionality

- **Shareholder Token System**: Fungible token representing voting rights and ownership stake
- **Proposal Management**: Create, track, and finalize governance proposals with configurable voting periods
- **Three-Option Voting**: Support for FOR, AGAINST, and ABSTAIN vote options
- **Vote Delegation**: Delegate voting power to trusted representatives while retaining token ownership
- **Quorum Enforcement**: Minimum participation threshold ensures proposal legitimacy
- **On-Chain Vote Aggregation**: Transparent vote counting with real-time tallies

### Governance Mechanisms

- **Proposal Threshold**: Minimum token holding required to create proposals (100 tokens)
- **Time-Bound Voting**: Proposals have defined start and end blocks (~10 days voting period)
- **Automatic Status Transitions**: Proposals move through ACTIVE, PASSED, REJECTED, and EXECUTED states
- **Weighted Voting**: Vote power equals token balance plus delegated power

## Technical Specifications

| Parameter | Value | Description |
|-----------|-------|-------------|
| Blockchain | Stacks | Bitcoin Layer 2 |
| Language | Clarity | Smart contract language |
| Token Standard | SIP-010 Compatible | Fungible token |
| Proposal Duration | 1440 blocks | ~10 days at 10 min/block |
| Minimum Proposal Threshold | 100 tokens | Required to create proposals |
| Quorum Percentage | 20% | Minimum participation required |

### Status Codes

| Status | Code | Description |
|--------|------|-------------|
| ACTIVE | 1 | Proposal is open for voting |
| PASSED | 2 | Proposal approved by voters |
| REJECTED | 3 | Proposal rejected or quorum not met |
| EXECUTED | 4 | Passed proposal has been executed |

### Error Codes

| Error | Code | Description |
|-------|------|-------------|
| ERR-NOT-AUTHORIZED | u100 | Caller lacks required permissions |
| ERR-PROPOSAL-NOT-FOUND | u101 | Specified proposal does not exist |
| ERR-PROPOSAL-EXPIRED | u102 | Voting period has ended |
| ERR-PROPOSAL-NOT-ACTIVE | u103 | Proposal is not in active status |
| ERR-ALREADY-VOTED | u104 | Address has already voted on proposal |
| ERR-NO-VOTING-POWER | u105 | Caller has no voting power |
| ERR-INVALID-DELEGATION | u106 | Delegation operation is invalid |
| ERR-SELF-DELEGATION | u107 | Cannot delegate to self |
| ERR-INSUFFICIENT-TOKENS | u108 | Insufficient token balance |
| ERR-PROPOSAL-STILL-ACTIVE | u109 | Proposal voting period not ended |
| ERR-INVALID-AMOUNT | u110 | Invalid token amount specified |
| ERR-ALREADY-EXECUTED | u111 | Proposal already executed |
| ERR-QUORUM-NOT-MET | u112 | Minimum participation not reached |

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) v1.0.0 or higher
- [Node.js](https://nodejs.org/) v16 or higher
- [npm](https://www.npmjs.com/) or [yarn](https://yarnpkg.com/)

### Setup

1. Clone the repository:

```bash
git clone https://github.com/your-org/InvestorVault.git
cd InvestorVault
```

2. Install dependencies:

```bash
cd InvestorVault_contract
npm install
```

3. Verify the Clarinet configuration:

```bash
clarinet check
```

4. Run tests:

```bash
npm test
```

## Usage Examples

### Minting Shareholder Tokens (Admin Only)

```clarity
;; Mint 1000 tokens to a new shareholder
(contract-call? .InvestorVault mint-tokens 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM u1000)
```

### Transferring Tokens

```clarity
;; Transfer 100 tokens to another address
(contract-call? .InvestorVault transfer-tokens u100 tx-sender 'ST2CY5V39NHDPWSXMW9QDT3HC3GD6Q6XX4CFRK9AG)
```

### Delegating Voting Power

```clarity
;; Delegate all voting power to a trusted representative
(contract-call? .InvestorVault delegate-votes 'ST2CY5V39NHDPWSXMW9QDT3HC3GD6Q6XX4CFRK9AG)

;; Revoke delegation and reclaim voting power
(contract-call? .InvestorVault revoke-delegation)
```

### Creating a Proposal

```clarity
;; Create a new governance proposal
(contract-call? .InvestorVault create-proposal
    "Increase Marketing Budget"
    u"Proposal to allocate 10% of treasury funds to marketing initiatives for Q2 2024.")
```

### Voting on a Proposal

```clarity
;; Vote FOR a proposal (proposal-id: u1)
(contract-call? .InvestorVault cast-vote u1 u1)

;; Vote AGAINST a proposal
(contract-call? .InvestorVault cast-vote u1 u2)

;; Vote ABSTAIN on a proposal
(contract-call? .InvestorVault cast-vote u1 u3)
```

### Finalizing and Executing a Proposal

```clarity
;; Finalize a proposal after voting period ends
(contract-call? .InvestorVault finalize-proposal u1)

;; Execute a passed proposal
(contract-call? .InvestorVault execute-proposal u1)
```

### Querying Contract State

```clarity
;; Get proposal details
(contract-call? .InvestorVault get-proposal u1)

;; Check voting power for an address
(contract-call? .InvestorVault get-voting-power 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)

;; Get vote summary for a proposal
(contract-call? .InvestorVault get-vote-summary u1)

;; Check if an address has voted on a proposal
(contract-call? .InvestorVault has-voted u1 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)
```

## Contract Functions

### Administrative Functions

| Function | Parameters | Description |
|----------|------------|-------------|
| `mint-tokens` | `recipient: principal, amount: uint` | Mint shareholder tokens (admin only) |
| `transfer-ownership` | `new-owner: principal` | Transfer contract ownership (admin only) |

### Token Functions

| Function | Parameters | Description |
|----------|------------|-------------|
| `transfer-tokens` | `amount: uint, sender: principal, recipient: principal` | Transfer tokens between addresses |

### Delegation Functions

| Function | Parameters | Description |
|----------|------------|-------------|
| `delegate-votes` | `delegate: principal` | Delegate voting power to another address |
| `revoke-delegation` | None | Revoke existing delegation |

### Proposal Functions

| Function | Parameters | Description |
|----------|------------|-------------|
| `create-proposal` | `title: string-ascii, description: string-utf8` | Create a new governance proposal |
| `cast-vote` | `proposal-id: uint, vote-option: uint` | Cast vote on an active proposal |
| `finalize-proposal` | `proposal-id: uint` | Finalize proposal after voting ends |
| `execute-proposal` | `proposal-id: uint` | Mark passed proposal as executed |

### Read-Only Functions

| Function | Parameters | Returns |
|----------|------------|---------|
| `get-proposal` | `proposal-id: uint` | Proposal details or none |
| `get-shareholder-info` | `shareholder: principal` | Shareholder data including balance and delegation |
| `get-voting-power` | `voter: principal` | Effective voting power (balance + delegated) |
| `get-vote` | `proposal-id: uint, voter: principal` | Vote details for specific voter |
| `has-voted` | `proposal-id: uint, voter: principal` | Boolean indicating if address has voted |
| `get-delegate` | `delegator: principal` | Delegation target or none |
| `get-proposal-count` | None | Total number of proposals created |
| `get-total-supply` | None | Total token supply |
| `get-contract-owner` | None | Current contract owner |
| `get-token-balance` | `account: principal` | Token balance for account |
| `is-proposal-active` | `proposal-id: uint` | Boolean indicating if proposal is active |
| `get-vote-summary` | `proposal-id: uint` | Vote counts, quorum status, and proposal status |
| `get-quorum-percentage` | None | Current quorum percentage (20) |
| `get-min-proposal-threshold` | None | Minimum tokens to create proposal (100) |

## Deployment Guide

### Local Development

1. Start a local Clarinet console:

```bash
cd InvestorVault_contract
clarinet console
```

2. Deploy and interact with the contract in the REPL.

### Testnet Deployment

1. Configure your Clarinet.toml with testnet settings:

```toml
[network]
name = "testnet"
deployment_fee_rate = 10

[accounts.deployer]
mnemonic = "<your-testnet-mnemonic>"
```

2. Deploy to testnet:

```bash
clarinet deployments generate --testnet
clarinet deployments apply --testnet
```

### Mainnet Deployment

1. Configure mainnet settings in Clarinet.toml:

```toml
[network]
name = "mainnet"
deployment_fee_rate = 10

[accounts.deployer]
mnemonic = "<your-mainnet-mnemonic>"
```

2. Deploy to mainnet:

```bash
clarinet deployments generate --mainnet
clarinet deployments apply --mainnet
```

**Important**: Ensure thorough testing on testnet before mainnet deployment. Verify contract ownership and initial token distribution carefully.

## Security Notes

### Access Control

- Token minting is restricted to the contract owner
- Ownership transfer is admin-only and irreversible
- Token transfers require sender authorization

### Voting Security

- Each address can only vote once per proposal
- Voting power is calculated at vote time (not snapshot-based)
- Delegated votes cannot be used by the delegator

### Delegation Considerations

- Self-delegation is explicitly prohibited
- Delegation can be revoked at any time
- Previous delegations are automatically cleared when delegating to a new address

### Known Limitations

- Vote power is not snapshot-based; token transfers during voting period affect voting power
- No support for multi-sig proposal execution
- Delegation is single-level (no transitive delegation)

### Audit Recommendations

Before production deployment:

1. Conduct a professional security audit
2. Test all edge cases for delegation and voting
3. Verify quorum calculations with various supply levels
4. Test proposal lifecycle under different scenarios
5. Validate token transfer behavior during active proposals

### Best Practices

- Keep private keys secure; contract owner has significant privileges
- Monitor proposals and voting activity
- Consider implementing timelock for proposal execution
- Document any off-chain execution requirements for passed proposals

## License

This project is licensed under the MIT License. See the LICENSE file for details.

---

Built with Clarity on Stacks
