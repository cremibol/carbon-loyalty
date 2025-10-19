# Carbon Loyalty

A Clarity smart contract for the Stacks blockchain that rewards long-term carbon credit holders with bonus credits and tier-based exclusive access privileges.

## Description

Carbon Loyalty implements a fungible token system for carbon credits with an innovative loyalty rewards program. The contract incentivizes long-term holding by offering tiered bonus credits based on holding duration, while providing exclusive access features for committed participants in carbon credit markets.

## Features

- **Fungible Carbon Credits**: Custom token implementation for tradeable carbon credits
- **Tiered Loyalty System**: Three-tier structure (Bronze, Silver, Gold) based on holding periods
- **Bonus Rewards**: Automatic calculation and distribution of loyalty bonuses (5-20% based on tier)
- **Holding Period Tracking**: Tracks first acquisition time and holding duration for each user
- **Exclusive Access Management**: Grant special privileges to loyal holders
- **Anti-Spam Protection**: Cooldown period between bonus claims (minimum 30 days)
- **Owner Controls**: Administrative functions for minting, bonus pool management, and access control
- **Comprehensive Analytics**: Read-only functions for checking eligibility, balances, and tiers

## Technical Specifications

### Blockchain Platform
- **Network**: Stacks
- **Language**: Clarity
- **Clarity Version**: 3
- **Epoch**: Latest

### Tier Structure

| Tier   | Holding Period | Bonus Rate | Blocks Required |
|--------|---------------|------------|-----------------|
| Bronze | ~30 days      | 5%         | 4,320 blocks    |
| Silver | ~60 days      | 10%        | 8,640 blocks    |
| Gold   | ~120 days     | 20%        | 17,280 blocks   |

Note: Block times are approximate, assuming ~10 minutes per block on Stacks.

### Token Standard
- **Type**: Fungible Token (SIP-010 compatible)
- **Name**: carbon-credit
- **Decimals**: Standard Clarity uint (no decimals)

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) (v2.0.0 or later)
- [Node.js](https://nodejs.org/) (v16 or later, optional for testing)

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd carbon-loyalty
```

2. Navigate to the contract directory:
```bash
cd carbon-loyalty_contract
```

3. Verify the installation:
```bash
clarinet --version
```

4. Check the contract syntax:
```bash
clarinet check
```

## Usage Examples

### Minting Carbon Credits

Only the contract owner can mint new carbon credits:

```clarity
(contract-call? .carbon-loyalty mint u1000 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)
```

### Transferring Credits

Users can transfer credits to other principals:

```clarity
(contract-call? .carbon-loyalty transfer
    u100
    tx-sender
    'ST2CY5V39NHDPWSXMW9QDT3HC3GD6Q6XX4CFRK9AG)
```

### Claiming Loyalty Bonus

Eligible users can claim their loyalty bonus:

```clarity
(contract-call? .carbon-loyalty claim-loyalty-bonus)
```

### Checking Balance

View carbon credit balance for any account:

```clarity
(contract-call? .carbon-loyalty get-balance 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)
```

### Checking Tier Status

Retrieve the current tier for a user:

```clarity
(contract-call? .carbon-loyalty get-user-tier tx-sender)
```

### Checking Eligibility

Verify if a user is eligible to claim bonus:

```clarity
(contract-call? .carbon-loyalty is-eligible-for-bonus tx-sender)
```

## Contract Functions Documentation

### Public Functions

#### mint
```clarity
(define-public (mint (amount uint) (recipient principal)))
```
Mints new carbon credits to a recipient address. Owner only.

- **Parameters**:
  - `amount`: Number of credits to mint
  - `recipient`: Principal receiving the credits
- **Returns**: `(ok uint)` - Amount minted
- **Errors**: `err-owner-only`, `err-invalid-amount`

#### transfer
```clarity
(define-public (transfer (amount uint) (sender principal) (recipient principal)))
```
Transfers carbon credits from sender to recipient.

- **Parameters**:
  - `amount`: Number of credits to transfer
  - `sender`: Principal sending the credits (must be tx-sender)
  - `recipient`: Principal receiving the credits
- **Returns**: `(ok uint)` - Amount transferred
- **Errors**: `err-not-authorized`, `err-invalid-amount`, `err-insufficient-balance`

#### claim-loyalty-bonus
```clarity
(define-public (claim-loyalty-bonus))
```
Claims loyalty bonus based on holding period. Requires minimum 30-day holding period and 30-day cooldown between claims.

- **Returns**: `(ok uint)` - Bonus amount received
- **Errors**: `err-not-eligible`, `err-insufficient-balance`, `err-already-claimed`

#### grant-exclusive-access
```clarity
(define-public (grant-exclusive-access (user principal)))
```
Grants exclusive access to a user. Owner can grant to anyone; users can self-grant if they have a tier.

- **Parameters**: `user` - Principal to grant access
- **Returns**: `(ok bool)`
- **Errors**: `err-not-authorized`

#### revoke-exclusive-access
```clarity
(define-public (revoke-exclusive-access (user principal)))
```
Revokes exclusive access from a user. Owner only.

- **Parameters**: `user` - Principal to revoke access from
- **Returns**: `(ok bool)`
- **Errors**: `err-owner-only`

#### fund-bonus-pool
```clarity
(define-public (fund-bonus-pool (amount uint)))
```
Adds funds to the bonus pool tracking variable. Owner only.

- **Parameters**: `amount` - Amount to add to pool
- **Returns**: `(ok uint)` - New pool total
- **Errors**: `err-owner-only`

#### toggle-rewards
```clarity
(define-public (toggle-rewards (enabled bool)))
```
Enables or disables the rewards system. Owner only.

- **Parameters**: `enabled` - Boolean to enable/disable rewards
- **Returns**: `(ok bool)`
- **Errors**: `err-owner-only`

### Read-Only Functions

#### get-balance
```clarity
(define-read-only (get-balance (account principal)))
```
Returns the carbon credit balance for an account.

#### get-total-supply
```clarity
(define-read-only (get-total-supply))
```
Returns the total supply of carbon credits.

#### get-user-holdings
```clarity
(define-read-only (get-user-holdings (user principal)))
```
Returns detailed holding information including balance, acquisition time, claim history, and total bonuses earned.

#### get-user-tier
```clarity
(define-read-only (get-user-tier (user principal)))
```
Returns the current tier (bronze, silver, gold, or none) for a user.

#### has-exclusive-access
```clarity
(define-read-only (has-exclusive-access (user principal)))
```
Checks if a user has exclusive access privileges.

#### get-potential-bonus
```clarity
(define-read-only (get-potential-bonus (user principal)))
```
Calculates the potential bonus amount a user could claim based on current holdings and holding period.

#### get-holding-period
```clarity
(define-read-only (get-holding-period (user principal)))
```
Returns the holding period in blocks for a user.

#### is-eligible-for-bonus
```clarity
(define-read-only (is-eligible-for-bonus (user principal)))
```
Checks if a user is eligible to claim a loyalty bonus.

#### get-contract-stats
```clarity
(define-read-only (get-contract-stats))
```
Returns overall contract statistics including total minted, supply, bonus pool, and rewards status.

### Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u100 | err-owner-only | Operation restricted to contract owner |
| u101 | err-not-authorized | Sender not authorized for this operation |
| u102 | err-insufficient-balance | Insufficient carbon credit balance |
| u103 | err-invalid-amount | Invalid amount (zero or negative) |
| u104 | err-transfer-failed | Transfer operation failed |
| u105 | err-already-claimed | Bonus already claimed (cooldown active) |
| u106 | err-not-eligible | User not eligible for this operation |

## Deployment Guide

### Local Development

1. Start a local Clarinet console:
```bash
clarinet console
```

2. Test contract functions interactively in the console.

### Testnet Deployment

1. Configure your testnet settings in `settings/Testnet.toml`

2. Deploy to testnet:
```bash
clarinet deployments generate --testnet
clarinet deployments apply --testnet
```

### Mainnet Deployment

1. Configure your mainnet settings in `settings/Mainnet.toml`

2. Review the deployment plan:
```bash
clarinet deployments generate --mainnet
```

3. Deploy to mainnet:
```bash
clarinet deployments apply --mainnet
```

## Testing

Run the test suite:
```bash
clarinet test
```

Check contract for common issues:
```bash
clarinet check
```

## Security Notes

### Access Control
- Critical functions (mint, toggle-rewards, fund-bonus-pool, revoke-exclusive-access) are restricted to the contract owner
- The contract owner is set at deployment time and cannot be changed
- Transfer function includes sender authorization check

### Anti-Spam Measures
- Minimum 30-day cooldown between bonus claims prevents gaming the system
- First acquisition time is immutable once set for a user

### Best Practices
- Always verify tier eligibility before attempting to claim bonuses
- Monitor the bonus pool if implementing actual token backing
- Consider the implications of the holding period reset on transfers
- Test thoroughly on devnet/testnet before mainnet deployment

### Known Considerations
- Holding period is tracked from first acquisition; transfers reset this for recipients
- Bonus calculations use integer division; small balances may receive zero bonus
- The bonus pool variable is for tracking only; actual bonuses are minted on demand
- No built-in mechanism to burn or reduce total supply

### Audit Status
This contract has not been professionally audited. Users should conduct their own security review before deploying to production.

## License

Please refer to the repository license file for licensing information.

## Contributing

Contributions are welcome. Please ensure all tests pass and follow Clarity best practices when submitting pull requests.

## Support

For issues, questions, or contributions, please open an issue in the repository.
