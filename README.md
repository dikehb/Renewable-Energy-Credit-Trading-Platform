# EcoToken - Renewable Energy Credit Trading Platform

A decentralized platform built on Stacks blockchain for trading renewable energy credits. EcoToken enables transparent, secure trading of energy credits with built-in staking, reputation systems, and verification mechanisms.

## Overview

EcoToken provides a comprehensive marketplace for renewable energy credits where verified producers can list credits, buyers can purchase them, and participants can stake their holdings to earn rewards. The platform includes governance features, reputation tracking, and flexible credit management.

## Key Features

### Core Trading Functions
- **List Credits**: Energy credit holders can list their credits for sale at custom rates
- **Purchase Credits**: Buy credits from verified sellers with automated fee calculation
- **Delist Credits**: Remove credits from marketplace listings
- **Buyback Program**: Sell credits back to the platform at guaranteed rates

### Advanced Features
- **Staking System**: Lock credits to earn passive rewards based on duration
- **Credit Locking**: Time-lock credits for enhanced security and better rates
- **Verification System**: Admin-verified holders receive reputation boosts and rewards
- **Reputation Tracking**: Build trust through successful transactions
- **Batch Transfers**: Send credits to multiple recipients in a single transaction

## Smart Contract Functions

### Admin Functions

#### `update-credit-value (new-value uint)`
Updates the base value of energy credits.
- **Parameters**: `new-value` - New credit value (must be > 0)
- **Access**: Admin only

#### `update-platform-fee (new-fee uint)`
Updates the platform transaction fee percentage.
- **Parameters**: `new-fee` - Fee percentage (0-100)
- **Access**: Admin only

#### `update-buyback-percentage (new-pct uint)`
Sets the buyback rate as percentage of credit value.
- **Parameters**: `new-pct` - Percentage (0-100)
- **Access**: Admin only

#### `update-global-cap (new-cap uint)`
Sets the maximum total credits that can be issued.
- **Parameters**: `new-cap` - New cap (must be >= current issued credits)
- **Access**: Admin only

#### `verify-holder (holder principal)`
Verifies a holder, granting reputation boost and reward.
- **Parameters**: `holder` - Principal address to verify
- **Access**: Admin only
- **Rewards**: +100 reputation, verification bonus funds

#### `set-staking-reward-rate (new-rate uint)`
Updates the staking reward rate.
- **Parameters**: `new-rate` - Reward rate (0-100)
- **Access**: Admin only

### Public Trading Functions

#### `list-credits (qty uint) (rate uint)`
List energy credits for sale on the marketplace.
- **Parameters**: 
  - `qty` - Quantity of credits to list
  - `rate` - Price per credit
- **Requirements**: Must own sufficient credits

#### `delist-credits (qty uint)`
Remove credits from marketplace listings.
- **Parameters**: `qty` - Quantity to delist
- **Requirements**: Must have credits listed

#### `purchase-credits (vendor principal) (qty uint)`
Purchase credits from a vendor.
- **Parameters**:
  - `vendor` - Seller's principal address
  - `qty` - Quantity to purchase
- **Requirements**: Sufficient funds, cannot self-trade
- **Effects**: Transfers credits, deducts payment + fee, increases vendor reputation

#### `buyback-credits (qty uint)`
Sell credits back to the platform.
- **Parameters**: `qty` - Quantity to sell back
- **Requirements**: Sufficient credits, platform has funds
- **Returns**: 90% of credit value (default)

### Staking Functions

#### `stake-credits (qty uint)`
Stake credits to earn rewards over time.
- **Parameters**: `qty` - Quantity to stake
- **Requirements**: Sufficient unstaked credits
- **Benefits**: Earn rewards proportional to stake duration

#### `unstake-credits (qty uint)`
Unstake credits and claim accumulated rewards.
- **Parameters**: `qty` - Quantity to unstake
- **Requirements**: Sufficient staked credits
- **Returns**: Original credits + calculated rewards

### Locking Functions

#### `lock-credits (qty uint) (blocks uint)`
Lock credits for a specified period.
- **Parameters**:
  - `qty` - Quantity to lock
  - `blocks` - Number of blocks until unlock
- **Use Case**: Enhanced security, potentially better trading rates

#### `unlock-credits ()`
Unlock credits after lock period expires.
- **Requirements**: Lock period must be complete
- **Returns**: All locked credits

### Batch Operations

#### `batch-transfer (recipients (list 10 {recipient: principal, amount: uint}))`
Transfer credits to multiple recipients in one transaction.
- **Parameters**: `recipients` - List of up to 10 recipient/amount pairs
- **Requirements**: Sufficient credits for total transfer
- **Example**:
```clarity
(batch-transfer (list 
  {recipient: 'ST1..., amount: u100}
  {recipient: 'ST2..., amount: u50}
))
```

## Read-Only Functions

- `get-credit-value` - Current credit value
- `get-platform-fee` - Platform fee percentage
- `get-buyback-percentage` - Buyback rate percentage
- `get-holder-credits (holder)` - Credits owned by holder
- `get-holder-funds (holder)` - Funds balance of holder
- `get-credit-listing (holder)` - Active listing by holder
- `get-staked-credits (holder)` - Staked credits info
- `get-locked-credits (holder)` - Locked credits info
- `get-holder-reputation (holder)` - Reputation score
- `is-verified (holder)` - Verification status
- `get-total-credits-issued` - Total credits in circulation
- `get-global-credit-cap` - Maximum allowed credits

## Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u100 | err-unauthorized | Action requires admin privileges |
| u101 | err-insufficient-credits | Not enough credits |
| u102 | err-tx-failed | Transaction failed |
| u103 | err-bad-price | Invalid price value |
| u104 | err-bad-quantity | Invalid quantity |
| u105 | err-bad-percentage | Invalid percentage (must be 0-100) |
| u106 | err-buyback-failed | Buyback failed (insufficient platform funds) |
| u107 | err-self-trade | Cannot trade with yourself |
| u108 | err-cap-exceeded | Global credit cap exceeded |
| u109 | err-invalid-cap | Invalid cap (must be >= issued credits) |
| u110 | err-locked | Credits still locked |
| u111 | err-not-verified | Holder not verified |
| u112 | err-already-verified | Holder already verified |
| u113 | err-reward-failed | Reward distribution failed |

## Usage Examples

### Listing Credits
```clarity
;; List 1000 credits at 150 units per credit
(contract-call? .ecotoken list-credits u1000 u150)
```

### Purchasing Credits
```clarity
;; Purchase 100 credits from vendor
(contract-call? .ecotoken purchase-credits 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM u100)
```

### Staking for Rewards
```clarity
;; Stake 500 credits
(contract-call? .ecotoken stake-credits u500)

;; Later, unstake and claim rewards
(contract-call? .ecotoken unstake-credits u500)
```

### Batch Transfer
```clarity
;; Send credits to multiple recipients
(contract-call? .ecotoken batch-transfer (list
  {recipient: 'ST1..., amount: u100}
  {recipient: 'ST2..., amount: u200}
  {recipient: 'ST3..., amount: u150}
))
```

## Security Features

- **Self-Trade Prevention**: Users cannot purchase from themselves
- **Authorization Checks**: Admin functions protected
- **Credit Supply Control**: Global cap prevents inflation
- **Lock Mechanisms**: Time-locked credits for enhanced security
- **Reputation System**: Track reliable traders

## Platform Economics

- **Default Platform Fee**: 5% on trades
- **Default Buyback Rate**: 90% of credit value
- **Staking Rewards**: Configurable APY through admin settings
- **Verification Rewards**: Bonus for verified holders

## Deployment

1. Deploy contract to Stacks blockchain
2. Admin initializes platform parameters
3. Verify initial credit producers
4. Begin marketplace operations