# GreenYield

A decentralized finance (DeFi) protocol for generating synthetic yield through carbon credit lending and borrowing on the Stacks blockchain.

## Overview

GreenYield is a smart contract protocol that enables carbon credit holders to earn yield by supplying their credits to a lending pool, while allowing borrowers to access carbon credits using STX as collateral. The protocol implements a collateralized lending system with interest accrual, liquidation mechanisms, and credit scoring.

## Features

- **Carbon Credit Management**: Mint, transfer, and track carbon credit balances
- **Lending Pool**: Supply carbon credits to earn interest from borrowers
- **Collateralized Borrowing**: Borrow carbon credits against STX collateral
- **Interest Accrual**: Automatic interest calculation based on time and rates
- **Liquidation System**: Automatic liquidation of undercollateralized positions
- **Credit Scoring**: Track user creditworthiness with dynamic score adjustments
- **Protocol Reserves**: Accumulate interest fees for protocol sustainability

## Technical Specifications

**Blockchain**: Stacks
**Language**: Clarity
**Version**: 1.0.0
**Contract Type**: DeFi Lending Protocol

### Key Parameters

- **Collateral Ratio**: 150% (minimum collateral required)
- **Liquidation Threshold**: 120% (health ratio trigger for liquidation)
- **Base Interest Rate**: 5% annual
- **Block Time**: ~10 minutes (Stacks network)
- **Blocks Per Year**: ~52,560

### Error Codes

- `u100`: Owner-only function
- `u101`: Resource not found
- `u102`: Insufficient balance
- `u103`: Insufficient collateral
- `u104`: Loan already exists
- `u105`: No active loan
- `u106`: Loan is healthy (cannot liquidate)
- `u107`: Unauthorized access
- `u108`: Invalid amount
- `u109`: Pool depleted

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) - Clarity smart contract development tool
- Node.js (v18 or higher)
- npm or yarn

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd GreenYield
```

2. Navigate to the contract directory:
```bash
cd GreenYield_contract
```

3. Install dependencies:
```bash
npm install
```

4. Run tests:
```bash
npm test
```

5. Run tests with coverage:
```bash
npm run test:report
```

6. Watch mode for development:
```bash
npm run test:watch
```

## Usage Examples

### For Lenders (Supply Side)

#### 1. Supply Carbon Credits to Pool

```clarity
;; Supply 1000 carbon credits to earn interest
(contract-call? .GreenYield supply-to-pool u1000)
```

#### 2. Withdraw from Pool

```clarity
;; Withdraw 500 credits plus accrued interest
(contract-call? .GreenYield withdraw-from-pool u500)
```

#### 3. Check Deposit Balance

```clarity
;; View your current deposit
(contract-call? .GreenYield get-lender-deposit tx-sender)
```

### For Borrowers

#### 1. Borrow Carbon Credits

```clarity
;; Borrow 100 credits with 200 STX collateral (150% ratio)
(contract-call? .GreenYield borrow-credits u100 u200)
```

#### 2. Repay Loan

```clarity
;; Repay 50 credits towards loan
(contract-call? .GreenYield repay-loan u50)
```

#### 3. Check Loan Health

```clarity
;; Monitor loan health ratio
(contract-call? .GreenYield get-loan-health tx-sender)
```

### For All Users

#### Transfer Carbon Credits

```clarity
;; Transfer 100 credits to another user
(contract-call? .GreenYield transfer-credits 'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7 u100)
```

#### Check Balance

```clarity
;; View carbon credit balance
(contract-call? .GreenYield get-carbon-balance tx-sender)
```

## Contract Functions Documentation

### Read-Only Functions

#### `get-carbon-balance`
Returns the carbon credit balance for a given account.

**Parameters:**
- `account` (principal): The account to query

**Returns:** `uint` - Balance amount

---

#### `get-lender-deposit`
Returns deposit information for a lender.

**Parameters:**
- `account` (principal): The lender account

**Returns:** `(optional {amount: uint, timestamp: uint})`

---

#### `get-active-loan`
Returns active loan details for a borrower.

**Parameters:**
- `account` (principal): The borrower account

**Returns:** `(optional {borrowed-amount: uint, collateral-amount: uint, interest-rate: uint, start-block: uint, last-interaction: uint})`

---

#### `get-credit-score`
Returns the credit score for an account (default: 50).

**Parameters:**
- `account` (principal): The account to query

**Returns:** `uint` - Credit score

---

#### `get-total-supplied`
Returns the total amount supplied to the lending pool.

**Returns:** `uint`

---

#### `get-total-borrowed`
Returns the total amount currently borrowed.

**Returns:** `uint`

---

#### `get-protocol-reserves`
Returns accumulated protocol reserves from interest.

**Returns:** `uint`

---

#### `calculate-interest`
Calculates interest for a given amount, time period, and rate.

**Parameters:**
- `borrowed-amount` (uint): Principal amount
- `blocks-elapsed` (uint): Time period in blocks
- `interest-rate` (uint): Annual interest rate

**Returns:** `uint` - Interest amount

**Formula:** `(amount * rate * blocks) / (100 * 52560)`

---

#### `get-loan-health`
Calculates the health ratio of a loan.

**Parameters:**
- `borrower` (principal): The borrower account

**Returns:** `(response uint uint)` - Health ratio (collateral * 100 / total-debt)

---

#### `calculate-max-borrow`
Calculates maximum borrowable amount for given collateral.

**Parameters:**
- `collateral-amount` (uint): Collateral provided

**Returns:** `uint` - Maximum borrow amount

**Formula:** `(collateral * 100) / 150`

---

### Public Functions

#### `mint-carbon-credits`
Mints new carbon credits to a recipient (owner only).

**Parameters:**
- `recipient` (principal): Recipient address
- `amount` (uint): Amount to mint

**Returns:** `(response bool uint)`

**Access:** Contract owner only

---

#### `transfer-credits`
Transfers carbon credits to another account.

**Parameters:**
- `recipient` (principal): Recipient address
- `amount` (uint): Amount to transfer

**Returns:** `(response bool uint)`

**Errors:**
- `err-insufficient-balance`: Sender has insufficient credits
- `err-invalid-amount`: Amount must be greater than 0

---

#### `supply-to-pool`
Supplies carbon credits to the lending pool to earn interest.

**Parameters:**
- `amount` (uint): Amount to supply

**Returns:** `(response bool uint)`

**Errors:**
- `err-insufficient-balance`: Insufficient credits
- `err-invalid-amount`: Invalid amount

---

#### `withdraw-from-pool`
Withdraws supplied credits plus accrued interest.

**Parameters:**
- `amount` (uint): Amount to withdraw

**Returns:** `(response bool uint)`

**Errors:**
- `err-not-found`: No deposit found
- `err-insufficient-balance`: Insufficient deposit
- `err-pool-depleted`: Insufficient liquidity
- `err-invalid-amount`: Invalid amount

---

#### `borrow-credits`
Borrows carbon credits using STX as collateral.

**Parameters:**
- `borrow-amount` (uint): Amount to borrow
- `collateral-amount` (uint): STX collateral

**Returns:** `(response bool uint)`

**Requirements:**
- No existing loan
- Collateral meets 150% ratio
- Sufficient pool liquidity

**Errors:**
- `err-loan-exists`: User already has an active loan
- `err-insufficient-collateral`: Collateral below required ratio
- `err-pool-depleted`: Insufficient pool liquidity
- `err-invalid-amount`: Invalid amount

---

#### `repay-loan`
Repays an active loan (partial or full).

**Parameters:**
- `repay-amount` (uint): Amount to repay

**Returns:** `(response bool uint)`

**Effects:**
- Partial repayment: Updates loan amount
- Full repayment: Closes loan and returns collateral

**Errors:**
- `err-no-loan`: No active loan found
- `err-insufficient-balance`: Insufficient credits
- `err-invalid-amount`: Invalid amount

---

#### `liquidate-loan`
Liquidates an undercollateralized loan.

**Parameters:**
- `borrower` (principal): The borrower to liquidate

**Returns:** `(response bool uint)`

**Requirements:**
- Loan health ratio < 120%

**Effects:**
- Closes the loan
- Transfers collateral to liquidator
- Updates credit scores

**Errors:**
- `err-no-loan`: No active loan
- `err-loan-healthy`: Loan is sufficiently collateralized

---

#### `update-credit-score`
Updates a user's credit score (owner only).

**Parameters:**
- `account` (principal): User account
- `score` (uint): New credit score

**Returns:** `(response bool uint)`

**Access:** Contract owner only

---

#### `initialize`
Initializes the contract (owner only).

**Returns:** `(response bool uint)`

**Access:** Contract owner only

## Deployment Guide

### Local Development

1. Start Clarinet console:
```bash
clarinet console
```

2. Deploy contract in console:
```clarity
(contract-call? .GreenYield initialize)
```

3. Mint initial carbon credits:
```clarity
(contract-call? .GreenYield mint-carbon-credits tx-sender u10000)
```

### Testnet Deployment

1. Configure your testnet account in `Clarinet.toml`

2. Deploy to testnet:
```bash
clarinet deployments generate --testnet
clarinet deployments apply -p testnet
```

3. Verify deployment:
```bash
clarinet deployments check -p testnet
```

### Mainnet Deployment

1. Thoroughly test on testnet

2. Audit the contract code

3. Configure mainnet deployment:
```bash
clarinet deployments generate --mainnet
```

4. Review deployment plan carefully

5. Deploy to mainnet:
```bash
clarinet deployments apply -p mainnet
```

## Security Notes

### Smart Contract Security

- **Reentrancy**: Not vulnerable - Clarity prevents reentrancy by design
- **Integer Overflow**: Protected by Clarity's built-in safe arithmetic
- **Access Control**: Owner-only functions properly gated with assertions
- **State Consistency**: All state changes are atomic

### Known Limitations

1. **Collateral Handling**: Current implementation simulates STX collateral transfers. Production deployment should use `stx-transfer?` for actual collateral movement.

2. **Interest Calculation**: Uses simple interest model. Consider implementing compound interest for more accurate yield calculations.

3. **Oracle Dependency**: No price oracle integration. Real-world deployment needs carbon credit and STX price feeds for accurate collateralization.

4. **Single Loan Limit**: Users can only have one active loan at a time. Consider allowing multiple loans if business requirements change.

5. **Fixed Interest Rate**: All loans use the base rate. Future versions could implement variable rates based on utilization or credit scores.

### Best Practices

- **Always Check Balances**: Verify sufficient balance before transactions
- **Monitor Loan Health**: Borrowers should regularly check their loan health ratio to avoid liquidation
- **Test Thoroughly**: Use testnet extensively before mainnet deployment
- **Gradual Rollout**: Start with limited supply and gradually increase as protocol proves stable
- **Emergency Procedures**: Establish procedures for handling edge cases and potential issues

### Audit Recommendations

Before production deployment:

1. Conduct professional smart contract audit
2. Implement comprehensive test coverage (unit, integration, stress tests)
3. Perform economic modeling and game theory analysis
4. Set up monitoring and alerting systems
5. Create incident response procedures
6. Implement circuit breakers or pause functionality for emergencies

## Protocol Economics

### Interest Mechanism

Lenders earn interest based on:
- Time credits are supplied (in blocks)
- Base interest rate (5% annual)
- Protocol utilization rate

Interest Formula:
```
Interest = (Amount × Rate × Blocks) / (100 × 52560)
```

### Collateralization

Borrowers must maintain:
- **Initial**: 150% collateral ratio
- **Maintenance**: Above 120% to avoid liquidation

Example:
- To borrow 100 credits
- Need collateral worth 150 STX
- Liquidation triggers at 120 STX equivalent

### Liquidation Incentives

- Liquidators can claim collateral from unhealthy loans
- Credit score increases by 5 points for successful liquidation
- Liquidated borrowers lose 10 credit score points
- Encourages protocol health maintenance

## Contributing

Contributions are welcome. Please:

1. Fork the repository
2. Create a feature branch
3. Add tests for new functionality
4. Ensure all tests pass
5. Submit a pull request

## License

ISC

## Support

For questions, issues, or contributions, please open an issue in the repository.

## Disclaimer

This smart contract is provided as-is. Users should conduct their own research and risk assessment before interacting with the protocol. Carbon credit values and DeFi lending carry inherent risks including but not limited to smart contract vulnerabilities, market volatility, and liquidation risk.
