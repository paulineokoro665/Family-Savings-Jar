# Family Savings Jar Smart Contract

A robust Clarity smart contract for managing family savings goals on the Stacks blockchain. This contract enables families to create shared savings jars, track contributions, and manage funds collaboratively.

## Overview

The Family Savings Jar contract provides a transparent and secure way for families to save together towards common goals. Each jar has an owner (typically a parent or guardian) who can manage members and withdrawals, while all family members can contribute and track progress.

## Key Features

### 🏺 Jar Management
- **Create Savings Jars**: Set a goal amount, deadline, and descriptive name
- **Lock/Unlock Mechanism**: Control when contributions are allowed
- **Goal Tracking**: Monitor progress with real-time percentage calculations
- **Completion Status**: Mark jars as completed when goals are reached

### 👨‍👩‍👧‍👦 Family Member System
- **Multi-Member Support**: Add up to 100 family members per jar
- **Member Authorization**: Only active members can contribute
- **Individual Tracking**: Each member's contributions are recorded separately
- **Member Management**: Owners can add/remove members as needed

### 💰 Contribution System
- **STX Contributions**: Members contribute STX tokens to jars
- **Contribution Notes**: Add optional messages with each contribution
- **Full History**: Complete audit trail of all contributions with timestamps
- **Contribution Stats**: View total contributed and contribution count per member

### 🔒 Security Features
- **Owner Controls**: Administrative functions restricted to jar owners
- **Deadline Enforcement**: Prevents contributions after deadline expires
- **Locked Jar Protection**: No contributions allowed when jar is locked
- **Emergency Withdrawal**: Owner can retrieve all funds in emergencies

## Contract Functions

### Public Functions

#### `create-jar`
```clarity
(create-jar (name (string-ascii 50)) (goal-amount uint) (deadline uint))
```
Creates a new savings jar with specified parameters. Returns the jar ID.

#### `add-member`
```clarity
(add-member (jar-id uint) (member principal))
```
Adds a family member to an existing jar. Owner only.

#### `remove-member`
```clarity
(remove-member (jar-id uint) (member principal))
```
Deactivates a member's access to the jar. Owner only (cannot remove self).

#### `contribute`
```clarity
(contribute (jar-id uint) (amount uint) (note (string-ascii 100)))
```
Contributes STX to a jar with an optional note. Returns new total amount.

#### `lock-jar`
```clarity
(lock-jar (jar-id uint))
```
Prevents further contributions to the jar. Owner only.

#### `unlock-jar`
```clarity
(unlock-jar (jar-id uint))
```
Allows contributions to resume. Owner only.

#### `withdraw`
```clarity
(withdraw (jar-id uint) (amount uint))
```
Withdraws specified amount from the jar. Owner only.

#### `complete-jar`
```clarity
(complete-jar (jar-id uint))
```
Marks jar as completed when goal is reached. Automatically locks the jar.

#### `emergency-withdraw`
```clarity
(emergency-withdraw (jar-id uint))
```
Withdraws all funds and closes the jar. Owner only.

### Read-Only Functions

#### `get-jar-info`
Returns complete jar details including name, owner, amounts, and status.

#### `get-member-stats`
Returns statistics for a specific member's contributions to a jar.

#### `get-contribution`
Retrieves details of a specific contribution by ID.

#### `get-jar-progress`
Calculates and returns current progress, goal, percentage, and remaining amount.

#### `get-member-jars`
Lists all jar IDs that a member belongs to.

#### `is-member`
Checks if a principal is an active member of a jar.

#### `get-jar-count`
Returns the total number of jars created.

## Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u100 | `err-owner-only` | Action requires owner privileges |
| u101 | `err-not-found` | Jar or record not found |
| u102 | `err-unauthorized` | User not authorized for action |
| u103 | `err-insufficient-funds` | Not enough funds for withdrawal |
| u104 | `err-invalid-amount` | Invalid amount or deadline |
| u105 | `err-goal-reached` | Goal already completed |
| u106 | `err-goal-not-reached` | Goal not yet reached |
| u107 | `err-jar-locked` | Jar is locked |
| u108 | `err-invalid-member` | Invalid member operation |
| u109 | `err-already-exists` | Member already added |
| u110 | `err-jar-not-locked` | Jar must be locked first |
| u111 | `err-list-overflow` | Too many jars for member |

## Usage Example

```clarity
;; 1. Create a family savings jar for vacation
(contract-call? .family-savings-jar create-jar "Summer Vacation" u1000000 u52560)

;; 2. Add family members
(contract-call? .family-savings-jar add-member u1 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)

;; 3. Members contribute to the jar
(contract-call? .family-savings-jar contribute u1 u100000 "Monthly savings")

;; 4. Check progress
(contract-call? .family-savings-jar get-jar-progress u1)

;; 5. When goal is reached, complete and withdraw
(contract-call? .family-savings-jar complete-jar u1)
(contract-call? .family-savings-jar withdraw u1 u1000000)
```

## Data Structures

### Savings Jar
- `name`: Descriptive name (max 50 characters)
- `owner`: Principal address of jar creator
- `goal-amount`: Target savings amount in microSTX
- `current-amount`: Current total saved
- `created-at`: Block height at creation
- `deadline`: Block height deadline
- `is-locked`: Lock status
- `is-completed`: Completion status

### Member Record
- `total-contributed`: Cumulative contribution amount
- `contribution-count`: Number of contributions made
- `is-active`: Active membership status

### Contribution Record
- `contributor`: Principal who contributed
- `amount`: Contribution amount in microSTX
- `timestamp`: Block height of contribution
- `note`: Optional message (max 100 characters)

## Security Considerations

1. **Owner Privileges**: Only jar owners can perform administrative actions
2. **Fund Safety**: All STX are held by the contract until withdrawal
3. **Member Verification**: Contributions require active membership
4. **Deadline Enforcement**: No contributions accepted after deadline
5. **Lock Mechanism**: Prevents unwanted contributions when jar is locked

## Deployment

Deploy using Clarinet or Stacks CLI:

```bash
clarinet contract deploy family-savings-jar
```

## Testing

The contract includes comprehensive validation for:
- Amount validation (must be > 0)
- Authorization checks
- Status validations (locked, completed)
- Deadline enforcement
- Member management rules
