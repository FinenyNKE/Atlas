# Atlas Protocol - Decentralized Resource Resolution System

## Introduction

Atlas Protocol is a Bitcoin-secured smart contract system for transparent community resource allocation through stake-weighted resolution signing. Built on Stacks, Atlas enables decentralized communities to collectively govern resource distribution with cryptographic certainty and complete transparency.

## Philosophy

Atlas embodies the principles of:
- **Transparency**: All resolutions and signatures are permanently recorded on-chain
- **Accountability**: Contributors must stake tokens to participate
- **Democracy**: Voting power proportional to economic commitment
- **Efficiency**: Automated resolution cycles prevent indefinite debate
- **Fairness**: One signature per contributor per resolution

## Key Features

### 🎯 Resolution-Based Governance
Submit and track resource allocation resolutions with clear outcomes

### 🔐 Stake-Weighted Signatures
Signature power proportional to staked STX tokens

### ⏰ Fixed Resolution Cycles
7-day (~1008 block) cycles ensure timely decisions

### 🚫 Anti-Gaming Mechanisms
- Minimum stake requirements
- One signature per resolution
- Immutable signatures
- Time-locked finalization

### 📊 Complete Transparency
All data queryable on-chain for audit and analysis

### 🏗️ Multi-Class Support
Community grants, development funds, and ecosystem support

## Getting Started

### Prerequisites

- Stacks wallet with STX tokens
- Access to Stacks blockchain (mainnet or testnet)
- Basic understanding of smart contracts

## Usage Guide

### Step 1: Stake STX Tokens

Contributors must stake STX to participate in governance:

```clarity
;; Stake 1 STX (1,000,000 micro-STX)
(contract-call? .atlas-protocol register-contributor-stake u1000000)
```

**Benefits of staking:**
- Gain voting power proportional to stake
- Submit new resolutions
- Sign existing resolutions
- Earn governance reputation

### Step 2: Submit a Resolution

Create a new resource allocation resolution:

```clarity
(contract-call? .atlas-protocol submit-resource-resolution
  "Q4 2025 Developer Grants"
  "Allocate 50,000 STX for open-source developers building critical infrastructure"
  "development-fund")
```

**Resolution classes:**
- `community-grant` - Community events, education, outreach
- `development-fund` - Core development and infrastructure
- `ecosystem-support` - Partnerships, integrations, growth initiatives

### Step 3: Sign Resolutions

Participate by signing resolutions during the cycle:

```clarity
;; Endorse a resolution
(contract-call? .atlas-protocol sign-resolution u1 "endorse")

;; Reject a resolution
(contract-call? .atlas-protocol sign-resolution u2 "reject")
```

**Important notes:**
- Each contributor can sign once per resolution
- Signature power equals staked amount
- Signatures are immutable once cast

### Step 4: Finalize Resolution

After the cycle closes, anyone can finalize:

```clarity
(contract-call? .atlas-protocol finalize-resolution-cycle u1)
```

**Outcomes:**
- `approved` - Affirmative tally exceeds negative tally
- `denied` - Negative tally exceeds or equals affirmative tally

### Step 5: Withdraw Stake

Unlock your staked STX when desired:

```clarity
;; Withdraw 1 STX
(contract-call? .atlas-protocol withdraw-contributor-stake u1000000)
```

## Configuration

### System Constants

| Constant | Value | Description |
|----------|-------|-------------|
| `ATLAS-OPERATOR` | tx-sender | Contract deployer address |
| `RESOLUTION-CYCLE` | 1008 blocks | Approximately 7 days |
| `MIN-CONTRIBUTOR-STAKE` | 1,000,000 µSTX | 1 STX minimum stake |

### Error Reference

| Code | Error Name | Description |
|------|-----------|-------------|
| 100 | ERR-PERMISSION-DENIED | Unauthorized operation |
| 101 | ERR-RESOLUTION-NOT-FOUND | Invalid resolution number |
| 102 | ERR-CYCLE-EXPIRED | Resolution cycle timing issue |
| 103 | ERR-CONTRIBUTOR-ALREADY-SIGNED | Duplicate signature attempt |
| 104 | ERR-INSUFFICIENT-CONTRIBUTOR-STAKE | Not enough staked STX |
| 105 | ERR-INVALID-RESOLUTION-CLASS | Unrecognized resolution type |

## Smart Contract API

### Public Functions

#### Write Operations

**`register-contributor-stake(amount: uint)`**
Lock STX tokens to gain governance power
- **Parameters**: `amount` - micro-STX to stake
- **Returns**: `(ok true)` on success
- **Effects**: Increases stake balance and aggregate staked amount

**`submit-resource-resolution(heading, description, class)`**
Create a new resource resolution
- **Parameters**: 
  - `heading` - Title (max 256 chars)
  - `description` - Details (max 1024 chars)
  - `class` - Resolution type
- **Returns**: `(ok resolution-number)` on success
- **Requirements**: Minimum stake balance

**`sign-resolution(resolution-number: uint, signature-stance: string)`**
Cast your signature on a resolution
- **Parameters**: 
  - `resolution-number` - Resolution ID
  - `signature-stance` - "endorse" or "reject"
- **Returns**: `(ok true)` on success
- **Requirements**: Active resolution, no prior signature, sufficient stake

**`finalize-resolution-cycle(resolution-number: uint)`**
Close and determine resolution outcome
- **Parameters**: `resolution-number` - Resolution ID
- **Returns**: `(ok true)` on success
- **Requirements**: Cycle must be complete

**`withdraw-contributor-stake(amount: uint)`**
Unlock staked STX tokens
- **Parameters**: `amount` - micro-STX to withdraw
- **Returns**: `(ok true)` on success
- **Requirements**: Sufficient staked balance

#### Read-Only Operations

**`get-resolution-data(resolution-number: uint)`**
Retrieve complete resolution information
- **Returns**: Resolution record or none

**`get-contributor-signature(resolution-number: uint, contributor: principal)`**
Check if and how a contributor signed
- **Returns**: Signature record or none

**`get-contributor-stake(contributor: principal)`**
View contributor's staked amount
- **Returns**: Stake record or none

**`get-aggregate-staked()`**
Total STX locked in protocol
- **Returns**: uint (micro-STX)

**`get-total-resolutions()`**
Count of all resolutions created
- **Returns**: uint

## Data Structures

### Resolution Record

```clarity
{
  author: principal,
  resolution-heading: (string-ascii 256),
  resolution-description: (string-ascii 1024),
  affirmative-tally: uint,
  negative-tally: uint,
  created-height: uint,
  closing-height: uint,
  resolution-outcome: (string-ascii 16),
  resolution-class: (string-ascii 32),
  auxiliary-data: (optional (buff 256))
}
```

### Signature Record

```clarity
{
  signature-stance: (string-ascii 8),
  signature-magnitude: uint
}
```

### Stake Record

```clarity
{
  stake-total: uint,
  stake-timestamp: uint
}
```

## Security Model

### Economic Security
Contributors must lock real value (STX) to participate, creating skin-in-the-game

### Temporal Security
Time-locked cycles prevent premature finalization and rushed decisions

### Cryptographic Security
All operations secured by Bitcoin's proof-of-work through Stacks

### Smart Contract Security
- No admin privileges
- No upgrade mechanisms (immutable once deployed)
- Safe arithmetic operations
- Comprehensive input validation
- Clear error handling

## Use Cases

### 1. DAO Treasury Management
Decentralized organizations can use Atlas to democratically allocate treasury funds with full transparency and accountability.

### 2. Public Goods Funding
Communities can pool resources and collectively decide which public goods projects receive funding based on merit and community support.

### 3. Grant Programs
Run transparent grant programs where applicants submit resolutions and the community votes based on proposal quality and alignment with values.

### 4. Protocol Governance
Make collective decisions about protocol parameters, upgrades, and strategic direction through formal resolution processes.

### 5. Community Resource Allocation
Any community with shared resources can use Atlas to democratically distribute those resources fairly and transparently.

## Contributing

We welcome contributions from the community!

### How to Contribute

1. **Fork** the repository
2. **Create** a feature branch (`git checkout -b feature/amazing-feature`)
3. **Commit** your changes (`git commit -m 'Add amazing feature'`)
4. **Push** to the branch (`git push origin feature/amazing-feature`)
5. **Open** a Pull Request
