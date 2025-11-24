# BtcVault

A segregated AMM providing tokenized vault services for sBTC, allowing users to deposit and earn yield. Assets are secured by on-chain smart contracts on the Stacks blockchain.

## Overview

BtcVault is a decentralized vault system that enables users to deposit sBTC (synthetic Bitcoin on Stacks) and receive vault tokens representing their share of the pool. The vault automatically tracks yield generation and allows users to withdraw their assets plus earned yield at any time. The system uses a proportional share mechanism where vault tokens represent ownership in the total pool of assets.

## Features

- **Tokenized Deposits**: Deposit sBTC and receive vault tokens representing your share
- **Yield Generation**: Earn passive yield on deposited sBTC through AMM activities
- **Proportional Shares**: Vault tokens maintain proportional value to total pool assets
- **Transparent Fee Structure**: 0.5% withdrawal fee clearly disclosed
- **Emergency Controls**: Owner-controlled pause mechanism for security
- **Preview Functions**: Calculate expected shares and withdrawals before execution
- **Minimum Deposit Protection**: Enforces minimum deposit of 0.001 sBTC
- **On-Chain Security**: All assets and logic secured by Clarity smart contracts

## Technical Specifications

- **Blockchain**: Stacks
- **Language**: Clarity 3.0
- **Token Standard**: SIP-010 Fungible Token (Vault Tokens)
- **Minimum Deposit**: 0.001 sBTC (100,000 micro-units)
- **Withdrawal Fee**: 0.5% (50 basis points)
- **Clarity Version**: 3
- **Epoch**: Latest

### Contract Constants

```clarity
min-deposit: u100000          // 0.001 sBTC minimum
withdrawal-fee-bps: u50       // 0.5% withdrawal fee
fee-denominator: u10000       // Basis points denominator
```

### State Variables

- `vault-paused`: Emergency pause state (bool)
- `total-sbtc-deposited`: Total sBTC in vault (uint)
- `total-yield-earned`: Cumulative yield earned (uint)
- `vault-token-supply`: Total vault tokens minted (uint)

### Data Maps

- `user-deposits`: Tracks total deposited amount per user
- `user-vault-shares`: Tracks vault token shares per user
- `user-last-deposit-height`: Records last deposit block height

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) v1.0.0 or higher
- [Node.js](https://nodejs.org/) v16 or higher (optional, for testing)

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd BtcVault
```

2. Navigate to the contract directory:
```bash
cd BtcVault_contract
```

3. Install dependencies (if using Node.js tooling):
```bash
npm install
```

4. Check contract syntax:
```bash
clarinet check
```

5. Run tests:
```bash
clarinet test
```

## Usage Examples

### Depositing sBTC

Deposit sBTC into the vault and receive vault tokens:

```clarity
;; Deposit 1 sBTC (1,000,000 micro-units)
(contract-call? .BtcVault deposit u1000000)

;; Returns:
;; {
;;   deposited: u1000000,
;;   shares-minted: u1000000,
;;   total-shares: u1000000
;; }
```

### Preview Deposit

Calculate shares before depositing:

```clarity
;; Preview deposit of 0.5 sBTC
(contract-call? .BtcVault preview-deposit u500000)

;; Returns the number of vault tokens that would be minted
```

### Withdrawing Assets

Withdraw sBTC by burning vault tokens:

```clarity
;; Withdraw by burning 500,000 vault tokens
(contract-call? .BtcVault withdraw u500000)

;; Returns:
;; {
;;   shares-burned: u500000,
;;   sbtc-returned: u497500,  // After 0.5% fee
;;   fee-charged: u2500
;; }
```

### Preview Withdrawal

Calculate withdrawal amount before executing:

```clarity
;; Preview withdrawal of 1,000,000 vault tokens
(contract-call? .BtcVault preview-withdraw u1000000)

;; Returns:
;; {
;;   sbtc-amount: u1000000,
;;   fee: u5000,
;;   amount-after-fee: u995000
;; }
```

### Checking Vault Statistics

View overall vault metrics:

```clarity
(contract-call? .BtcVault get-vault-stats)

;; Returns:
;; {
;;   total-sbtc-deposited: uint,
;;   total-yield-earned: uint,
;;   vault-token-supply: uint,
;;   is-paused: bool
;; }
```

### Checking User Balance

View user's vault token balance and deposit info:

```clarity
;; Check vault token balance
(contract-call? .BtcVault get-balance 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)

;; Check detailed deposit information
(contract-call? .BtcVault get-user-deposit 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)

;; Returns:
;; {
;;   total-deposited: uint,
;;   vault-shares: uint,
;;   last-deposit-height: uint
;; }
```

### Getting Exchange Rate

Check current sBTC to vault token exchange rate:

```clarity
(contract-call? .BtcVault get-exchange-rate)

;; Returns rate scaled by 1,000,000 for precision
;; e.g., u1000000 = 1:1 ratio
;; u1100000 = 1.1 sBTC per vault token (10% yield accrued)
```

## Contract Functions Documentation

### Public Functions

#### `deposit (amount uint)`

Deposits sBTC into the vault and mints vault tokens.

**Parameters:**
- `amount`: Amount of sBTC to deposit (micro-units)

**Returns:**
- `ok` response with deposit details
- Error codes: `err-vault-paused`, `err-zero-amount`, `err-invalid-amount`

**Requirements:**
- Vault must not be paused
- Amount must be greater than 0
- Amount must meet minimum deposit requirement (0.001 sBTC)

---

#### `withdraw (shares uint)`

Withdraws sBTC by burning vault tokens.

**Parameters:**
- `shares`: Number of vault tokens to burn

**Returns:**
- `ok` response with withdrawal details including fee
- Error codes: `err-vault-paused`, `err-zero-amount`, `err-insufficient-balance`

**Requirements:**
- Vault must not be paused
- Shares must be greater than 0
- User must have sufficient vault token balance

---

#### `add-yield (amount uint)`

Adds yield to the vault (owner only). Simulates yield generation from AMM activities.

**Parameters:**
- `amount`: Amount of yield to add (micro-units)

**Returns:**
- `ok` response with amount added
- Error codes: `err-owner-only`, `err-zero-amount`

**Requirements:**
- Must be called by contract owner
- Amount must be greater than 0

---

#### `set-vault-paused (paused bool)`

Emergency pause/unpause function (owner only).

**Parameters:**
- `paused`: Boolean to pause (true) or unpause (false) the vault

**Returns:**
- `ok` response with new pause state
- Error codes: `err-owner-only`

**Requirements:**
- Must be called by contract owner

---

### Read-Only Functions

#### `get-balance (account principal)`

Returns the vault token balance for an account.

**Parameters:**
- `account`: Principal address to query

**Returns:**
- Vault token balance (uint)

---

#### `get-user-deposit (account principal)`

Returns detailed deposit information for a user.

**Parameters:**
- `account`: Principal address to query

**Returns:**
- Object containing total deposited, vault shares, and last deposit height

---

#### `get-vault-stats ()`

Returns overall vault statistics.

**Returns:**
- Object with total sBTC deposited, total yield earned, vault token supply, and pause status

---

#### `preview-withdraw (shares uint)`

Calculates expected sBTC return for a withdrawal without executing.

**Parameters:**
- `shares`: Number of vault tokens to preview withdrawal for

**Returns:**
- Object with sBTC amount, fee, and amount after fee

---

#### `preview-deposit (amount uint)`

Calculates expected vault tokens for a deposit without executing.

**Parameters:**
- `amount`: Amount of sBTC to preview deposit for

**Returns:**
- Number of vault tokens that would be minted

---

#### `get-exchange-rate ()`

Returns the current exchange rate (sBTC per vault token).

**Returns:**
- Exchange rate scaled by 1,000,000 for precision

---

#### `is-paused ()`

Checks if the vault is currently paused.

**Returns:**
- Boolean indicating pause status

---

#### `get-contract-owner ()`

Returns the contract owner address.

**Returns:**
- Principal address of contract owner

---

## Deployment Guide

### Devnet Deployment

1. Start Clarinet console:
```bash
clarinet console
```

2. Deploy the contract:
```clarity
(contract-call? .BtcVault get-vault-stats)
```

### Testnet Deployment

1. Configure your testnet settings in `settings/Testnet.toml`

2. Deploy using Clarinet:
```bash
clarinet deploy --testnet
```

3. Verify deployment:
```bash
clarinet contracts check-contract BtcVault --testnet
```

### Mainnet Deployment

1. Review and test thoroughly on testnet

2. Configure mainnet settings in `settings/Mainnet.toml`

3. Deploy using Clarinet:
```bash
clarinet deploy --mainnet
```

4. Verify contract on explorer:
   - Visit [Stacks Explorer](https://explorer.stacks.co/)
   - Search for your contract address

### Post-Deployment Checklist

- [ ] Verify contract owner is correct
- [ ] Test deposit function with minimum amount
- [ ] Test withdrawal function
- [ ] Verify fee calculations
- [ ] Monitor initial deposits
- [ ] Set up event monitoring
- [ ] Document contract address

## Security Notes

### Security Features

1. **Owner Controls**: Critical functions restricted to contract owner
2. **Pause Mechanism**: Emergency pause capability for security incidents
3. **Input Validation**: All inputs validated for correctness
4. **Minimum Deposits**: Prevents dust attacks and spam
5. **Balance Checks**: Ensures users have sufficient balance before operations
6. **Fee Transparency**: Clear fee structure and preview functions

### Important Considerations

1. **Production Integration**: This implementation tracks deposits in contract state. Production deployment should integrate with actual sBTC token contract using trait-based token transfers.

2. **Yield Mechanism**: The `add-yield` function simulates yield generation. In production, this should be integrated with actual AMM yield generation mechanisms or automated strategies.

3. **Token Transfers**: Currently, the contract does not execute actual sBTC token transfers. Integration with sBTC token contract (SIP-010) is required for production use.

4. **Audit Required**: Smart contract should undergo professional security audit before mainnet deployment with real assets.

5. **Owner Key Security**: The contract owner has privileged access. Use multi-sig wallet or secure key management solution.

6. **Pause State**: Owner can pause deposits and withdrawals. Ensure proper governance for this capability.

### Known Limitations

- No integration with external sBTC token contract (requires implementation)
- Yield addition is manual via owner function (could be automated)
- No slippage protection on deposits (consider adding for production)
- No time-lock or withdrawal cooldown period
- Exchange rate calculation uses integer division (may have rounding)

### Best Practices

1. **Test Thoroughly**: Test all functions on devnet and testnet before mainnet
2. **Start Small**: Begin with small deposits to verify functionality
3. **Monitor Regularly**: Track vault statistics and user activities
4. **Backup Keys**: Securely backup owner private keys
5. **Document Changes**: Keep detailed records of all contract interactions
6. **User Education**: Educate users about fees and withdrawal mechanics

### Error Codes Reference

- `u100` - `err-owner-only`: Function requires owner privileges
- `u101` - `err-insufficient-balance`: Insufficient vault token balance
- `u102` - `err-invalid-amount`: Amount below minimum deposit requirement
- `u103` - `err-vault-paused`: Vault is currently paused
- `u104` - `err-transfer-failed`: Token transfer failed
- `u105` - `err-zero-amount`: Amount cannot be zero
- `u106` - `err-slippage-too-high`: Slippage exceeds acceptable limit

## Contributing

Contributions are welcome! Please follow these guidelines:

1. Fork the repository
2. Create a feature branch
3. Write tests for new functionality
4. Ensure all tests pass
5. Submit a pull request with detailed description

## License

This project is licensed under the terms specified in the LICENSE file.

## Support

For issues, questions, or contributions, please open an issue in the repository.

## Disclaimer

This smart contract is provided as-is. Users should conduct their own security review and testing before deploying to mainnet or using with real assets. The authors are not responsible for any losses incurred through the use of this contract.
