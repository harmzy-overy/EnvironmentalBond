# EnvironmentalBond

A multi-signature wallet smart contract for environmental cleanup projects requiring approval from both an environmental agency and a contractor before funds can be disbursed.

## Overview

EnvironmentalBond is a Clarity smart contract deployed on the Stacks blockchain that implements a 2-of-2 multi-signature wallet specifically designed for managing environmental cleanup project funds. The contract ensures that both the environmental agency and the contractor must approve any transaction before funds can be released, providing transparency and security for environmental remediation projects.

## Features

- **Multi-Signature Authorization**: Requires signatures from both the environmental agency and contractor to execute transactions
- **Secure Fund Management**: Funds are held in the contract and can only be released with proper authorization
- **Transaction Proposals**: Either party can propose transactions with detailed descriptions
- **Signature Tracking**: Track which parties have signed each proposed transaction
- **Signature Revocation**: Signers can revoke their signatures before transaction execution
- **Transparent Balance Queries**: Anyone can check the contract balance and transaction status
- **One-Time Initialization**: Contract can only be initialized once to set the authorized parties
- **Auto-Signing**: Transaction proposer automatically signs their proposed transaction
- **Flexible Deposits**: Anyone can deposit funds into the contract

## Technical Specifications

- **Blockchain**: Stacks
- **Language**: Clarity
- **Clarity Version**: 2
- **Epoch**: 2.5
- **Contract Version**: 1.0.0

### Contract Architecture

The contract uses the following data structures:

- **Data Variables**:
  - `agency`: Principal address of the environmental agency
  - `contractor`: Principal address of the contractor
  - `initialized`: Boolean flag to ensure single initialization
  - `transaction-nonce`: Counter for transaction IDs

- **Data Maps**:
  - `transactions`: Stores transaction details (amount, recipient, executed status, description, creation block)
  - `signatures`: Tracks which principals have signed which transactions

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) - Clarity development environment
- [Node.js](https://nodejs.org/) (v18 or higher) - For running tests
- [npm](https://www.npmjs.com/) - Node package manager

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd EnvironmentalBond
```

2. Install dependencies:
```bash
cd EnvironmentalBond_contract
npm install
```

3. Verify installation:
```bash
clarinet --version
```

## Usage Examples

### Initialization

Initialize the contract with agency and contractor addresses (can only be done once):

```clarity
(contract-call? .EnvironmentalBond initialize 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM 'ST2CY5V39NHDPWSXMW9QDT3HC3GD6Q6XX4CFRK9AG)
```

### Depositing Funds

Deposit STX into the contract:

```clarity
(contract-call? .EnvironmentalBond deposit u1000000)
```

### Proposing a Transaction

Propose a transaction to release funds (requires authorization):

```clarity
(contract-call? .EnvironmentalBond propose-transaction
  u500000
  'ST2JHG361ZXG51QTKY2NQCVBPPRRE2KZB1HR05NNC
  "Payment for Phase 1 cleanup")
```

### Signing a Transaction

Sign a proposed transaction (the other party must sign):

```clarity
(contract-call? .EnvironmentalBond sign-transaction u0)
```

### Executing a Transaction

Execute a transaction after both parties have signed:

```clarity
(contract-call? .EnvironmentalBond execute-transaction u0)
```

### Revoking a Signature

Revoke your signature before execution:

```clarity
(contract-call? .EnvironmentalBond revoke-signature u0)
```

### Query Functions

Check contract balance:
```clarity
(contract-call? .EnvironmentalBond get-balance)
```

Get transaction details:
```clarity
(contract-call? .EnvironmentalBond get-transaction u0)
```

Check if a principal has signed:
```clarity
(contract-call? .EnvironmentalBond has-signed u0 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)
```

Get signature count:
```clarity
(contract-call? .EnvironmentalBond get-signature-count u0)
```

## Contract Functions Documentation

### Read-Only Functions

#### `get-agency`
Returns the principal address of the environmental agency.
- **Returns**: `principal`

#### `get-contractor`
Returns the principal address of the contractor.
- **Returns**: `principal`

#### `get-balance`
Returns the current STX balance held by the contract.
- **Returns**: `uint`

#### `get-transaction (tx-id uint)`
Retrieves details of a specific transaction.
- **Parameters**: `tx-id` - Transaction ID
- **Returns**: `(optional { amount: uint, recipient: principal, executed: bool, description: (string-ascii 256), created-at: uint })`

#### `has-signed (tx-id uint) (signer principal)`
Checks if a principal has signed a specific transaction.
- **Parameters**:
  - `tx-id` - Transaction ID
  - `signer` - Principal address to check
- **Returns**: `bool`

#### `get-transaction-nonce`
Returns the current transaction nonce (next transaction ID).
- **Returns**: `uint`

#### `is-initialized`
Checks if the contract has been initialized.
- **Returns**: `bool`

#### `get-signature-count (tx-id uint)`
Returns the number of signatures a transaction has received.
- **Parameters**: `tx-id` - Transaction ID
- **Returns**: `uint` (0, 1, or 2)

### Public Functions

#### `initialize (agency-address principal) (contractor-address principal)`
Initializes the contract with authorized parties. Can only be called once by the deployer.
- **Parameters**:
  - `agency-address` - Environmental agency principal
  - `contractor-address` - Contractor principal
- **Returns**: `(response bool uint)`
- **Errors**:
  - `ERR-ALREADY-INITIALIZED (u111)` - Contract already initialized
  - `ERR-NOT-AUTHORIZED (u100)` - Caller not authorized

#### `deposit (amount uint)`
Deposits STX into the contract. Anyone can deposit funds.
- **Parameters**: `amount` - Amount in microSTX to deposit
- **Returns**: `(response bool uint)`
- **Errors**:
  - `ERR-INVALID-AMOUNT (u103)` - Amount must be greater than zero

#### `propose-transaction (amount uint) (recipient principal) (description (string-ascii 256))`
Proposes a new transaction. Only agency or contractor can propose. Proposer automatically signs.
- **Parameters**:
  - `amount` - Amount in microSTX to transfer
  - `recipient` - Principal to receive funds
  - `description` - Description of the transaction (max 256 characters)
- **Returns**: `(response uint uint)` - Returns transaction ID on success
- **Errors**:
  - `ERR-NOT-AUTHORIZED (u100)` - Caller not authorized
  - `ERR-INVALID-AMOUNT (u103)` - Amount must be greater than zero
  - `ERR-INVALID-RECIPIENT (u109)` - Recipient cannot be the contract itself
  - `ERR-INSUFFICIENT-BALANCE (u104)` - Contract balance too low

#### `sign-transaction (tx-id uint)`
Signs a proposed transaction. Only agency or contractor can sign.
- **Parameters**: `tx-id` - Transaction ID to sign
- **Returns**: `(response bool uint)`
- **Errors**:
  - `ERR-NOT-AUTHORIZED (u100)` - Caller not authorized
  - `ERR-TRANSACTION-NOT-FOUND (u105)` - Transaction does not exist
  - `ERR-ALREADY-EXECUTED (u108)` - Transaction already executed
  - `ERR-ALREADY-SIGNED (u106)` - Caller already signed this transaction

#### `execute-transaction (tx-id uint)`
Executes a transaction after both parties have signed. Anyone can execute once requirements are met.
- **Parameters**: `tx-id` - Transaction ID to execute
- **Returns**: `(response bool uint)`
- **Errors**:
  - `ERR-TRANSACTION-NOT-FOUND (u105)` - Transaction does not exist
  - `ERR-ALREADY-EXECUTED (u108)` - Transaction already executed
  - `ERR-NOT-ENOUGH-SIGNATURES (u107)` - Missing required signatures
  - `ERR-TRANSFER-FAILED (u110)` - STX transfer failed

#### `revoke-signature (tx-id uint)`
Revokes the caller's signature from a transaction before execution.
- **Parameters**: `tx-id` - Transaction ID
- **Returns**: `(response bool uint)`
- **Errors**:
  - `ERR-NOT-AUTHORIZED (u100)` - Caller not authorized or hasn't signed
  - `ERR-TRANSACTION-NOT-FOUND (u105)` - Transaction does not exist
  - `ERR-ALREADY-EXECUTED (u108)` - Transaction already executed

## Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u100 | ERR-NOT-AUTHORIZED | Caller is not authorized to perform this action |
| u101 | ERR-NOT-AGENCY | Caller is not the agency |
| u102 | ERR-NOT-CONTRACTOR | Caller is not the contractor |
| u103 | ERR-INVALID-AMOUNT | Amount must be greater than zero |
| u104 | ERR-INSUFFICIENT-BALANCE | Contract does not have sufficient balance |
| u105 | ERR-TRANSACTION-NOT-FOUND | Transaction ID does not exist |
| u106 | ERR-ALREADY-SIGNED | Principal has already signed this transaction |
| u107 | ERR-NOT-ENOUGH-SIGNATURES | Transaction requires more signatures |
| u108 | ERR-ALREADY-EXECUTED | Transaction has already been executed |
| u109 | ERR-INVALID-RECIPIENT | Recipient address is invalid |
| u110 | ERR-TRANSFER-FAILED | STX transfer failed |
| u111 | ERR-ALREADY-INITIALIZED | Contract has already been initialized |

## Testing

Run the test suite:

```bash
cd EnvironmentalBond_contract
npm test
```

Run tests with coverage report:

```bash
npm run test:report
```

Run tests in watch mode:

```bash
npm run test:watch
```

## Deployment Guide

### Local Development (Devnet)

1. Start the local Clarinet console:
```bash
cd EnvironmentalBond_contract
clarinet console
```

2. Deploy and interact with the contract in the console.

### Testnet Deployment

1. Configure your testnet settings in `settings/Testnet.toml`

2. Deploy to testnet:
```bash
clarinet deployments generate --testnet
clarinet deployments apply --testnet
```

### Mainnet Deployment

1. Configure your mainnet settings in `settings/Mainnet.toml`

2. Thoroughly test on testnet before mainnet deployment

3. Deploy to mainnet:
```bash
clarinet deployments generate --mainnet
clarinet deployments apply --mainnet
```

4. Verify the contract deployment on a Stacks blockchain explorer

## Security Notes

### Security Features

1. **Immutable Authorization**: Once initialized, the agency and contractor addresses cannot be changed
2. **Multi-Signature Requirement**: Both parties must sign before any funds are released
3. **Balance Checks**: Contract validates sufficient balance before allowing transaction proposals
4. **Execution Protection**: Transactions can only be executed once
5. **Signature Revocation**: Parties can revoke signatures before execution to prevent unwanted transfers

### Best Practices

1. **Initialization**: Carefully verify agency and contractor addresses during initialization. This cannot be changed.
2. **Transaction Descriptions**: Use clear, detailed descriptions for all transactions for audit purposes
3. **Balance Management**: Ensure adequate balance before proposing transactions
4. **Signature Review**: Review all transaction details before signing
5. **Execution Timing**: Execute transactions promptly after both parties have signed
6. **Private Key Security**: Protect private keys for both agency and contractor accounts
7. **Testing**: Thoroughly test on devnet and testnet before mainnet deployment

### Known Limitations

1. **Fixed Parties**: Agency and contractor cannot be changed after initialization
2. **No Timelock**: Transactions do not have expiration dates
3. **No Transaction Cancellation**: Transactions can only be prevented by not signing or revoking signatures
4. **2-of-2 Only**: The contract always requires both parties; no flexibility for different signature thresholds
5. **Single Currency**: Only supports STX tokens, not other SIP-010 tokens

### Audit Recommendations

Before production use:
- Conduct a professional security audit
- Test all edge cases extensively
- Verify proper key management procedures
- Establish clear operational procedures for both parties
- Document emergency response procedures

## Contributing

Contributions are welcome. Please ensure all tests pass and follow the existing code style.

## License

ISC

## Support

For issues, questions, or contributions, please refer to the project repository.

---

**Disclaimer**: This smart contract handles financial transactions. Users should understand the code, test thoroughly, and consider a professional audit before deploying to mainnet with significant funds.
