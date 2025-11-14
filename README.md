# Smart Prenuptial Agreement Contract

A comprehensive Clarity smart contract for creating and managing legally-binding prenuptial agreements on the Stacks blockchain.

## Overview

This contract enables couples to create immutable, transparent prenuptial agreements with asset distribution terms, debt responsibilities, custody arrangements, and dispute resolution mechanisms. All agreements are stored on-chain and require mutual consent to become active.

## Features

### Core Functionality
- **Agreement Creation**: Define asset splits, debt responsibilities, and custody terms
- **Two-Party Signature System**: Requires both parties to sign before activation
- **Asset Registry**: Track individual assets with valuations and ownership
- **Debt Management**: Record debts and assign responsibility to parties
- **Amendment Proposals**: Suggest changes to active agreements with approval tracking
- **Dispute Filing & Resolution**: Built-in dispute mechanism with contract owner arbitration
- **Agreement Termination**: Either party can terminate the agreement

### Security Features
- Input validation for all user-provided data
- Authorization checks ensuring only agreement parties can modify terms
- Percentage validation (asset/debt splits must total 100%)
- Status-based access control (modifications only during "pending" state)
- Bounds checking on numeric inputs
- String length validation

## Contract Structure

### Data Maps

| Map | Purpose |
|-----|---------|
| `agreements` | Stores main agreement details and status |
| `agreement-assets` | Registry of assets per agreement |
| `agreement-debts` | Registry of debts per agreement |
| `amendments` | History of proposed changes |
| `disputes` | Record of filed disputes |

### Agreement Statuses
- **pending**: Created but awaiting Party B signature
- **active**: Fully signed and enforceable
- **disputed**: Under dispute resolution
- **terminated**: Ended by either party

## Usage Guide

### Creating an Agreement

```clarity
(contract-call? .prenup-contract create-agreement
    'ST2PARTY-B-ADDRESS
    u60  ;; Party A gets 60% of assets
    u40  ;; Party B gets 40% of assets
    u50  ;; Party A responsible for 50% of debts
    u50  ;; Party B responsible for 50% of debts
    "Joint custody alternating weeks")
```

**Requirements**:
- Asset splits must total 100%
- Debt responsibilities must total 100%
- Party B must be different from caller
- Custody terms must be non-empty

### Signing an Agreement

```clarity
(contract-call? .prenup-contract sign-agreement u1)
```

**Requirements**:
- Must be called by Party B
- Agreement must be in "pending" status
- Party B hasn't already signed

### Adding Assets

```clarity
(contract-call? .prenup-contract add-asset
    u1  ;; agreement-id
    "Family Home"
    u500000  ;; $500,000 value
    'ST2OWNER-ADDRESS
    "3-bedroom house at 123 Main St")
```

**Requirements**:
- Caller must be Party A or Party B
- Agreement must be "pending"
- Owner must be one of the parties
- Asset value must not exceed max limit

### Adding Debts

```clarity
(contract-call? .prenup-contract add-debt
    u1  ;; agreement-id
    "Student Loan"
    u50000  ;; $50,000 debt
    'ST2RESPONSIBLE-PARTY
    "MBA program loan from 2020")
```

**Requirements**:
- Caller must be Party A or Party B
- Agreement must be "pending"
- Responsible party must be one of the parties

### Proposing Amendments

```clarity
(contract-call? .prenup-contract propose-amendment
    u1  ;; agreement-id
    "Change asset split to 70/30 due to inheritance")
```

**Requirements**:
- Agreement must be "active"
- Caller must be Party A or Party B

### Filing Disputes

```clarity
(contract-call? .prenup-contract file-dispute
    u1  ;; agreement-id
    "Party B violated custody terms outlined in agreement")
```

**Requirements**:
- Caller must be Party A or Party B
- Automatically changes agreement status to "disputed"

### Resolving Disputes (Contract Owner Only)

```clarity
(contract-call? .prenup-contract resolve-dispute u1 u1)
```

**Requirements**:
- Must be called by contract owner
- Returns agreement to "active" status

### Terminating Agreement

```clarity
(contract-call? .prenup-contract terminate-agreement u1)
```

**Requirements**:
- Caller must be Party A or Party B

## Read-Only Functions

Query contract data without making transactions:

```clarity
;; Get agreement details
(contract-call? .prenup-contract get-agreement u1)

;; Get specific asset
(contract-call? .prenup-contract get-asset u1 u1)

;; Get specific debt
(contract-call? .prenup-contract get-debt u1 u1)

;; Count assets in agreement
(contract-call? .prenup-contract get-asset-count u1)

;; Count debts in agreement
(contract-call? .prenup-contract get-debt-count u1)

;; Get amendment details
(contract-call? .prenup-contract get-amendment u1 u1)

;; Get dispute details
(contract-call? .prenup-contract get-dispute u1 u1)

;; Check if address is party to agreement
(contract-call? .prenup-contract is-party-to-agreement u1 'ST2ADDRESS)
```

## Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u100 | `err-owner-only` | Action requires contract owner |
| u101 | `err-not-found` | Agreement/asset/debt not found |
| u102 | `err-unauthorized` | Caller not authorized |
| u103 | `err-already-exists` | Item already exists |
| u104 | `err-invalid-status` | Invalid agreement status for action |
| u105 | `err-both-must-sign` | Both parties must sign |
| u106 | `err-already-signed` | Party already signed |
| u107 | `err-not-active` | Agreement not active |
| u108 | `err-invalid-percentage` | Percentages don't total 100% |
| u109 | `err-cannot-modify` | Cannot modify active agreement |
| u110 | `err-invalid-input` | Invalid input data |

## Limitations

- Assets and debts can only be added during "pending" status
- Active agreements cannot be modified (only amended)
- No built-in token transfers (off-chain execution required)
- Contract owner is set at deployment and cannot be changed
- Maximum value for assets/debts: 1,000,000,000,000 units
- String length limits: 100 chars (names), 256 chars (descriptions), 500 chars (amendments/disputes)

## Best Practices

1. **Review Thoroughly**: Ensure all terms are correct before Party B signs
2. **Document Assets**: Add detailed descriptions for each asset
3. **Clear Custody Terms**: Be specific with custody arrangements
4. **Regular Audits**: Periodically review agreement status
5. **Proper Valuation**: Use accurate asset valuations at time of creation
6. **Amendment Tracking**: Keep detailed records of proposed amendments
7. **Dispute Resolution**: Use disputes for formal disagreements only

## Security Considerations

- All data is publicly visible on the blockchain
- Once signed, agreements cannot be deleted (only terminated)
- Contract owner has arbitration power over disputes
- No automatic token transfers - execution requires off-chain coordination
- Ensure private keys are secure for both parties
- Consider legal counsel before creating on-chain agreements

## Development

**Testing**: Deploy to testnet before mainnet
**Deployment**: Use Clarinet or Stacks CLI
**Network**: Compatible with Stacks 2.0+
