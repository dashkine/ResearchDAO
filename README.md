# ResearchDAO

On-chain voting platform for research publication decisions and conference presentation selection through multi-reviewer consensus and delegation support.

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

ResearchDAO is a decentralized autonomous organization (DAO) smart contract built on the Stacks blockchain using Clarity. It provides a transparent, on-chain governance system for academic institutions, research organizations, and conferences to make collective decisions about research publications and conference presentations.

The system implements a multi-reviewer consensus mechanism where registered reviewers can vote on proposals, delegate their voting power to trusted peers, and participate in the academic review process in a decentralized manner.

## Features

### Multi-Reviewer Consensus System
- Minimum of 3 reviewers required to reach consensus on proposals
- Weighted voting power system allowing differentiated influence based on expertise or seniority
- Support for three voting options: Approve, Reject, and Abstain

### Dual Proposal Types
- **Publication Proposals**: Submit research papers for community review and approval
- **Conference Proposals**: Submit presentations for conference selection decisions

### Vote Delegation
- Reviewers can delegate their voting power to trusted colleagues
- Circular delegation prevention built into the contract
- Delegation can be revoked at any time
- Delegated power is automatically calculated in vote tallying

### Time-Bounded Voting
- Each proposal has a fixed voting duration of approximately 7 days (1008 blocks)
- Proposals are automatically finalized after the voting period ends
- Clear status tracking: Active, Approved, or Rejected

### Reviewer Management
- Admin-controlled reviewer registration and removal
- Configurable voting power per reviewer
- Tracking of completed reviews per reviewer
- Registration timestamp recording

## Technical Specifications

| Specification | Value |
|---------------|-------|
| Blockchain | Stacks |
| Smart Contract Language | Clarity |
| Contract Version | 1.0.0 |
| Voting Duration | 1008 blocks (~7 days at 10 min/block) |
| Minimum Consensus Reviewers | 3 |
| Title Max Length | 100 characters (ASCII) |
| Description Max Length | 500 characters (ASCII) |

### Constants

| Constant | Value | Description |
|----------|-------|-------------|
| `PROPOSAL-TYPE-PUBLICATION` | u1 | Publication proposal type |
| `PROPOSAL-TYPE-CONFERENCE` | u2 | Conference proposal type |
| `VOTE-APPROVE` | u1 | Approval vote option |
| `VOTE-REJECT` | u2 | Rejection vote option |
| `VOTE-ABSTAIN` | u3 | Abstain vote option |
| `STATUS-ACTIVE` | u1 | Active proposal status |
| `STATUS-APPROVED` | u2 | Approved proposal status |
| `STATUS-REJECTED` | u3 | Rejected proposal status |

### Error Codes

| Error Code | Constant | Description |
|------------|----------|-------------|
| u100 | `ERR-NOT-AUTHORIZED` | Caller is not authorized for this action |
| u101 | `ERR-ALREADY-REVIEWER` | Principal is already registered as a reviewer |
| u102 | `ERR-NOT-REVIEWER` | Principal is not a registered reviewer |
| u103 | `ERR-PROPOSAL-NOT-FOUND` | Proposal with given ID does not exist |
| u104 | `ERR-ALREADY-VOTED` | Caller has already voted on this proposal |
| u105 | `ERR-VOTING-CLOSED` | Voting period has ended |
| u106 | `ERR-INVALID-PROPOSAL-TYPE` | Invalid proposal type specified |
| u107 | `ERR-ALREADY-DELEGATED` | Caller has already delegated their vote |
| u108 | `ERR-SELF-DELEGATION` | Cannot delegate to self |
| u109 | `ERR-DELEGATION-NOT-FOUND` | No delegation found for caller |
| u110 | `ERR-PROPOSAL-ALREADY-FINALIZED` | Proposal has already been finalized |
| u111 | `ERR-VOTING-NOT-ENDED` | Voting period has not ended yet |
| u112 | `ERR-INVALID-TITLE` | Title is empty or invalid |
| u113 | `ERR-INVALID-DESCRIPTION` | Description is empty or invalid |
| u114 | `ERR-CIRCULAR-DELEGATION` | Delegation would create a circular chain |

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) (v1.0.0 or later)
- [Node.js](https://nodejs.org/) (v16 or later)
- [npm](https://www.npmjs.com/) or [yarn](https://yarnpkg.com/)

### Setup

1. Clone the repository:
```bash
git clone https://github.com/your-org/ResearchDAO.git
cd ResearchDAO
```

2. Install dependencies:
```bash
cd ResearchDAO_contract
npm install
```

3. Run Clarinet console for local development:
```bash
clarinet console
```

4. Run tests:
```bash
npm test
```

Or using Clarinet directly:
```bash
clarinet test
```

## Usage Examples

### Registering a Reviewer (Admin Only)

```clarity
;; Register a new reviewer with voting power of 10
(contract-call? .ResearchDAO register-reviewer 'ST1REVIEWER... u10)
```

### Submitting a Publication Proposal

```clarity
;; Submit a research publication proposal
(contract-call? .ResearchDAO submit-publication-proposal
    "Novel Approach to Distributed Consensus"
    "This paper presents a new algorithm for achieving Byzantine fault tolerance in distributed systems with reduced message complexity.")
```

### Submitting a Conference Proposal

```clarity
;; Submit a conference presentation proposal
(contract-call? .ResearchDAO submit-conference-proposal
    "Blockchain Scalability Solutions"
    "Presentation covering Layer 2 solutions, sharding approaches, and performance benchmarks for enterprise blockchain adoption.")
```

### Voting on a Proposal

```clarity
;; Vote to approve proposal ID 1
(contract-call? .ResearchDAO vote u1 u1)

;; Vote to reject proposal ID 1
(contract-call? .ResearchDAO vote u1 u2)

;; Abstain from voting on proposal ID 1
(contract-call? .ResearchDAO vote u1 u3)
```

### Delegating Voting Power

```clarity
;; Delegate voting power to another reviewer
(contract-call? .ResearchDAO delegate-vote 'ST1TRUSTED-REVIEWER...)

;; Revoke delegation
(contract-call? .ResearchDAO revoke-delegation)
```

### Finalizing a Proposal

```clarity
;; Finalize proposal after voting period ends
(contract-call? .ResearchDAO finalize-proposal u1)
```

### Reading Proposal Information

```clarity
;; Get proposal details
(contract-call? .ResearchDAO get-proposal u1)

;; Check if voting is active
(contract-call? .ResearchDAO check-voting-active u1)

;; Check if consensus has been reached
(contract-call? .ResearchDAO has-reached-consensus u1)

;; Get proposal status as human-readable string
(contract-call? .ResearchDAO get-proposal-status-name u1)
```

## Contract Functions

### Admin Functions

| Function | Parameters | Description |
|----------|------------|-------------|
| `register-reviewer` | `(reviewer principal) (initial-voting-power uint)` | Register a new reviewer with specified voting power |
| `remove-reviewer` | `(reviewer principal)` | Remove a registered reviewer |
| `update-voting-power` | `(reviewer principal) (new-power uint)` | Update a reviewer's voting power |

### Proposal Functions

| Function | Parameters | Description |
|----------|------------|-------------|
| `submit-publication-proposal` | `(title string-ascii) (description string-ascii)` | Submit a new publication proposal |
| `submit-conference-proposal` | `(title string-ascii) (description string-ascii)` | Submit a new conference proposal |
| `finalize-proposal` | `(proposal-id uint)` | Finalize proposal after voting ends |

### Voting Functions

| Function | Parameters | Description |
|----------|------------|-------------|
| `vote` | `(proposal-id uint) (vote-option uint)` | Cast a vote on a proposal (1=Approve, 2=Reject, 3=Abstain) |

### Delegation Functions

| Function | Parameters | Description |
|----------|------------|-------------|
| `delegate-vote` | `(delegate-to principal)` | Delegate voting power to another reviewer |
| `revoke-delegation` | None | Revoke existing delegation |

### Read-Only Functions

| Function | Parameters | Returns | Description |
|----------|------------|---------|-------------|
| `get-proposal` | `(proposal-id uint)` | `optional proposal` | Get proposal details |
| `get-reviewer` | `(reviewer principal)` | `optional reviewer` | Get reviewer details |
| `get-vote` | `(proposal-id uint) (voter principal)` | `optional vote` | Get vote details |
| `get-delegation` | `(delegator principal)` | `optional principal` | Get delegation target |
| `get-delegated-power-received` | `(reviewer principal)` | `uint` | Get total delegated power received |
| `get-reviewer-total-power` | `(reviewer principal)` | `uint` | Get total voting power (base + delegated) |
| `get-proposal-count` | None | `uint` | Get total number of proposals |
| `get-total-reviewers` | None | `uint` | Get total number of registered reviewers |
| `check-is-reviewer` | `(who principal)` | `bool` | Check if address is a reviewer |
| `check-voting-active` | `(proposal-id uint)` | `bool` | Check if voting is still active |
| `has-reached-consensus` | `(proposal-id uint)` | `bool` | Check if minimum consensus reached |
| `get-proposal-status-name` | `(proposal-id uint)` | `string` | Get status as string |
| `get-proposal-type-name` | `(proposal-id uint)` | `string` | Get type as string |

## Deployment Guide

### Local Development (Devnet)

1. Start the Clarinet development environment:
```bash
cd ResearchDAO_contract
clarinet integrate
```

2. The contract will be deployed automatically to your local devnet.

### Testnet Deployment

1. Configure your deployment settings in `settings/Testnet.toml`

2. Deploy using Clarinet:
```bash
clarinet deployments apply --deployment-plan deployments/default.testnet-plan.yaml
```

3. Alternatively, deploy manually using the Stacks CLI or a wallet like Hiro Wallet.

### Mainnet Deployment

1. Configure your mainnet settings in `settings/Mainnet.toml`

2. Ensure you have sufficient STX for deployment fees

3. Deploy using Clarinet:
```bash
clarinet deployments apply --deployment-plan deployments/default.mainnet-plan.yaml
```

### Post-Deployment Setup

After deployment, the contract owner (deployer) should:

1. Register initial reviewers:
```clarity
(contract-call? .ResearchDAO register-reviewer 'SP1REVIEWER1... u10)
(contract-call? .ResearchDAO register-reviewer 'SP1REVIEWER2... u10)
(contract-call? .ResearchDAO register-reviewer 'SP1REVIEWER3... u10)
```

2. Verify deployment:
```clarity
(contract-call? .ResearchDAO get-total-reviewers)
;; Should return u3
```

## Security Notes

### Access Control
- Only the contract owner (deployer) can register/remove reviewers and update voting power
- Only registered reviewers can submit proposals and vote
- Each reviewer can only vote once per proposal

### Delegation Security
- Self-delegation is explicitly prevented
- Circular delegation detection prevents infinite loops in delegation chains
- Delegated power is properly tracked and updated on revocation

### Voting Integrity
- Votes cannot be changed once cast
- Proposals cannot be finalized before the voting period ends
- Proposals can only be finalized once
- Vote counts are weighted by voting power

### Input Validation
- Proposal titles and descriptions must be non-empty
- Proposal types are restricted to predefined constants
- Vote options are restricted to valid values (1, 2, or 3)

### Considerations for Production Use
- The contract owner has significant administrative power; consider implementing multi-sig governance for production
- Voting duration is fixed at deployment; consider parameterizing this for flexibility
- No quorum requirement beyond minimum reviewer consensus; consider adding quorum checks for important decisions
- Proposal content is stored on-chain; for large documents, consider storing only hashes and using off-chain storage

### Audit Recommendations
Before mainnet deployment, it is recommended to:
1. Conduct a professional security audit
2. Perform extensive testing on testnet
3. Implement monitoring for unusual voting patterns
4. Consider implementing pause/emergency stop functionality
5. Review and test all edge cases around delegation chains

## License

This project is open source. See the LICENSE file for details.
