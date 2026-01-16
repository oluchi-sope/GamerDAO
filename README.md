# GamerDAO

A decentralized autonomous organization (DAO) smart contract built on the Stacks blockchain for gaming community governance. GamerDAO enables server rule voting, tournament organization with stakes escrow, permission-based voting, and automated reward distribution.

## Table of Contents

- [Overview](#overview)
- [Features](#features)
- [Technical Specifications](#technical-specifications)
- [Installation](#installation)
- [Usage Examples](#usage-examples)
- [Contract Functions](#contract-functions)
- [Deployment Guide](#deployment-guide)
- [Security Notes](#security-notes)
- [Error Codes Reference](#error-codes-reference)
- [License](#license)

## Overview

GamerDAO provides a comprehensive governance framework for gaming communities, allowing members to:

- Join and participate in a tiered membership system
- Create and vote on governance proposals for server rules, tournaments, and treasury management
- Organize and participate in tournaments with automated stake escrow
- Earn reputation and progress through membership tiers
- Manage a community treasury through democratic voting

## Features

### Membership System

- **Tiered Membership**: Three membership tiers (Basic, Premium, VIP) with increasing voting power
- **Permission-Based Roles**: Granular permissions for proposal creation, tournament organization, and moderation
- **Reputation Tracking**: Members earn reputation through tournament victories
- **Admin Hierarchy**: Contract owner can appoint admins with elevated privileges

### Governance and Voting

- **Multiple Proposal Types**: Support for rule changes, tournament approvals, and treasury allocations
- **Weighted Voting**: Voting power scales with membership tier
- **Time-Locked Voting**: 7-day voting period (~1008 blocks) for all proposals
- **One Vote Per Member**: Prevents double voting on proposals
- **Automatic Execution**: Passed proposals can be executed after the voting period ends

### Tournament Management

- **Stake Escrow**: Entry fees are held securely in the contract until tournament completion
- **Flexible Configuration**: Customizable entry stakes, participant limits, and duration
- **Automated Prize Distribution**: Winner receives 70%, second place 20%, organizer 10%
- **Pre-Tournament Withdrawals**: Participants can withdraw stakes before the tournament starts
- **Tournament Cancellation**: Organizers can cancel and automatically refund participants

### Treasury Management

- **Community Treasury**: Collective fund managed through governance proposals
- **Donation Support**: Members can donate STX to the treasury
- **Proposal-Controlled Spending**: Treasury withdrawals require passed proposals

## Technical Specifications

| Attribute | Value |
|-----------|-------|
| Blockchain | Stacks |
| Language | Clarity 3 |
| Epoch | Latest |
| Voting Duration | 1008 blocks (~7 days) |
| Minimum Tournament Stake | 1,000,000 microSTX (1 STX) |
| Tournament Start Delay | 144 blocks (~1 day) |
| Prize Distribution | 70% winner, 20% second, 10% organizer |

### Membership Tiers

| Tier | ID | Voting Power |
|------|-----|--------------|
| Basic | 1 | 1 |
| Premium | 2 | 2 |
| VIP | 3 | 3 |

### Proposal Types

| Type | ID | Description |
|------|-----|-------------|
| Rule | 1 | Server rule changes |
| Tournament | 2 | Tournament approvals |
| Treasury | 3 | Treasury allocations |

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) v1.0.0 or higher
- [Node.js](https://nodejs.org/) v16 or higher (for testing)

### Setup

1. Clone the repository:

```bash
git clone https://github.com/your-org/GamerDAO.git
cd GamerDAO
```

2. Install Clarinet (if not already installed):

```bash
# macOS
brew install clarinet

# Linux/Windows
# Visit https://github.com/hirosystems/clarinet/releases
```

3. Verify the installation:

```bash
cd GamerDAO_contract
clarinet check
```

4. Run the test suite:

```bash
clarinet test
```

## Usage Examples

### Joining the DAO

```clarity
;; Any user can join as a basic member
(contract-call? .GamerDAO join-dao)
```

### Creating a Governance Proposal

```clarity
;; Create a rule change proposal (type 1)
(contract-call? .GamerDAO create-proposal
  "Update Tournament Rules"
  "Proposal to increase minimum tournament participants from 4 to 8"
  u1  ;; PROPOSAL_TYPE_RULE
  u0  ;; No treasury amount for rule proposals
)

;; Create a treasury proposal (type 3)
(contract-call? .GamerDAO create-proposal
  "Fund Community Event"
  "Allocate 100 STX for the annual gaming championship"
  u3  ;; PROPOSAL_TYPE_TREASURY
  u100000000  ;; 100 STX in microSTX
)
```

### Voting on Proposals

```clarity
;; Vote in favor of proposal ID 1
(contract-call? .GamerDAO vote u1 true)

;; Vote against proposal ID 1
(contract-call? .GamerDAO vote u1 false)
```

### Creating a Tournament

```clarity
;; Create a tournament (requires tournament creation permission)
(contract-call? .GamerDAO create-tournament
  "Weekly Championship"
  u5000000    ;; 5 STX entry stake
  u16         ;; Maximum 16 participants
  u1008       ;; Duration: ~7 days
)
```

### Registering for a Tournament

```clarity
;; Register and stake entry fee for tournament ID 1
(contract-call? .GamerDAO register-for-tournament u1)
```

### Tournament Winner Distribution

```clarity
;; Set winner and distribute prizes (organizer/admin only)
(contract-call? .GamerDAO set-winner-and-distribute
  u1                           ;; Tournament ID
  'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7  ;; Winner
  'SP3FBR2AGK5H9QBDH3EEN6DF8EK8JY7RX8QJ5SVTE  ;; Second place
)
```

### Treasury Operations

```clarity
;; Donate to the community treasury
(contract-call? .GamerDAO donate-to-treasury u10000000)  ;; 10 STX
```

### Admin Operations

```clarity
;; Grant admin role (contract owner only)
(contract-call? .GamerDAO grant-admin 'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7)

;; Upgrade member tier (admin only)
(contract-call? .GamerDAO upgrade-member-tier
  'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7
  u3  ;; VIP tier
)

;; Grant specific permissions (admin only)
(contract-call? .GamerDAO grant-permissions
  'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7
  true   ;; can-create-proposals
  true   ;; can-create-tournaments
  false  ;; can-moderate
)
```

## Contract Functions

### Membership Functions

| Function | Access | Description |
|----------|--------|-------------|
| `join-dao` | Public | Join the DAO as a basic member |
| `upgrade-member-tier` | Admin | Upgrade a member's tier (1-3) |
| `grant-permissions` | Admin | Set member permissions |
| `grant-admin` | Owner | Grant admin role to a member |

### Governance Functions

| Function | Access | Description |
|----------|--------|-------------|
| `create-proposal` | Members with permission | Create a new governance proposal |
| `vote` | Members | Cast a vote on an active proposal |
| `execute-proposal` | Public | Execute a passed proposal after voting ends |

### Tournament Functions

| Function | Access | Description |
|----------|--------|-------------|
| `create-tournament` | Members with permission | Create a new tournament |
| `register-for-tournament` | Members | Register and stake entry fee |
| `withdraw-from-tournament` | Participants | Withdraw before tournament starts |
| `set-winner-and-distribute` | Organizer/Admin | Declare winners and distribute prizes |
| `cancel-tournament` | Organizer/Admin | Cancel tournament and refund participants |

### Treasury Functions

| Function | Access | Description |
|----------|--------|-------------|
| `donate-to-treasury` | Public | Donate STX to the community treasury |

### Read-Only Functions

| Function | Returns | Description |
|----------|---------|-------------|
| `get-member-info` | Member data | Get member's tier, voting power, reputation |
| `get-member-roles` | Role data | Get member's permissions |
| `get-proposal` | Proposal data | Get proposal details |
| `has-voted` | Boolean | Check if user voted on a proposal |
| `get-tournament` | Tournament data | Get tournament details |
| `get-participant-info` | Participant data | Get tournament participant info |
| `get-escrow-balance` | uint | Get participant's escrowed stake |
| `get-total-members` | uint | Total number of DAO members |
| `get-treasury-balance` | uint | Current treasury balance |
| `get-proposal-count` | uint | Total number of proposals created |
| `get-tournament-count` | uint | Total number of tournaments created |
| `proposal-passed` | Boolean | Check if a proposal has passed |
| `is-voting-active` | Boolean | Check if voting is currently active |
| `is-registration-open` | Boolean | Check if tournament registration is open |

## Deployment Guide

### Testnet Deployment

1. Configure your Clarinet.toml for testnet:

```toml
[project]
name = 'GamerDAO_contract'

[contracts.GamerDAO]
path = 'contracts/GamerDAO.clar'
clarity_version = 3
epoch = 'latest'
```

2. Deploy to testnet:

```bash
clarinet deployments generate --testnet
clarinet deployments apply --testnet
```

### Mainnet Deployment

1. Ensure thorough testing on testnet
2. Perform a security audit
3. Generate mainnet deployment plan:

```bash
clarinet deployments generate --mainnet
```

4. Review the deployment plan carefully
5. Apply deployment:

```bash
clarinet deployments apply --mainnet
```

### Post-Deployment Setup

After deploying, the contract owner should:

1. Grant admin roles to trusted community members
2. Set up initial governance parameters
3. Create the first proposal for community review

```clarity
;; Example: Grant admin to a trusted member
(contract-call? .GamerDAO grant-admin 'SP...)
```

## Security Notes

### Access Control

- **Contract Owner**: Has ultimate authority, can grant admin roles
- **Admins**: Can manage members, tiers, and permissions (but cannot grant admin roles)
- **Members**: Can participate based on their assigned permissions
- All sensitive operations are protected by role-based access checks

### Stake Escrow Security

- Tournament entry stakes are transferred to and held by the contract
- Funds are only released through authorized functions (winner distribution, withdrawal, or cancellation)
- Participants can withdraw stakes only before the tournament starts

### Voting Security

- One vote per member per proposal (tracked in `proposal-votes` map)
- Votes cannot be changed once cast
- Voting power is determined at the time of voting
- Proposals can only be executed after the voting period ends

### Known Considerations

1. **Block Height Timing**: Voting and tournament durations are measured in blocks (~10 minutes per block). Plan accordingly for time-sensitive operations.

2. **Tournament Cancellation**: The `cancel-tournament` function processes refunds for a limited number of participants per transaction. For large tournaments, multiple calls may be needed.

3. **Treasury Proposals**: Treasury spending is not automatically transferred; additional implementation may be required for automated disbursement.

4. **Immutable Owner**: The contract owner is set at deployment and cannot be changed.

### Recommended Practices

- Always verify transaction parameters before signing
- Test all operations on testnet before mainnet
- Monitor proposal voting periods closely
- Ensure tournament organizers are trusted community members
- Regular audits of admin roles and permissions

## Error Codes Reference

| Code | Constant | Description |
|------|----------|-------------|
| u100 | ERR_NOT_AUTHORIZED | Caller lacks required permissions |
| u101 | ERR_ALREADY_MEMBER | User is already a DAO member |
| u102 | ERR_NOT_MEMBER | User is not a DAO member |
| u103 | ERR_PROPOSAL_NOT_FOUND | Proposal ID does not exist |
| u104 | ERR_VOTING_CLOSED | Voting period has ended |
| u105 | ERR_ALREADY_VOTED | User has already voted on this proposal |
| u106 | ERR_TOURNAMENT_NOT_FOUND | Tournament ID does not exist |
| u107 | ERR_TOURNAMENT_FULL | Tournament has reached max participants |
| u108 | ERR_ALREADY_REGISTERED | User already registered for tournament |
| u109 | ERR_INSUFFICIENT_STAKE | Stake amount below minimum |
| u110 | ERR_TOURNAMENT_NOT_STARTED | Tournament has already started |
| u111 | ERR_TOURNAMENT_NOT_ENDED | Tournament has not ended yet |
| u112 | ERR_INVALID_WINNER | Winner is not a tournament participant |
| u113 | ERR_REWARDS_ALREADY_DISTRIBUTED | Rewards have already been distributed |
| u114 | ERR_NOT_REGISTERED | User not registered for tournament |
| u115 | ERR_VOTING_NOT_ENDED | Voting period has not ended |
| u116 | ERR_PROPOSAL_ALREADY_EXECUTED | Proposal has already been executed |
| u117 | ERR_INVALID_AMOUNT | Invalid amount specified |
| u118 | ERR_TRANSFER_FAILED | STX transfer failed |

## License

This project is open source. See the LICENSE file for details.

---

Built on the [Stacks](https://www.stacks.co/) blockchain using [Clarity](https://docs.stacks.co/clarity/overview).
