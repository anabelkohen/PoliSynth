# PoliSynth

A synthetic regulatory exposure protocol that tokenizes government policy impact through oracle feeds tracking legislative changes and compliance environment shifts on the Stacks blockchain.

## Overview

PoliSynth enables users to gain synthetic exposure to government policy changes through tokenized positions. The protocol leverages authorized oracles that provide real-time data on legislative activity and compliance burdens, allowing participants to track and respond to regulatory shifts across different policy areas.

## Features

- **Synthetic Token Positions**: Open leveraged positions (1-10x) on policy impact indices
- **Oracle-Driven Data**: Authorized oracles provide legislative index and compliance burden metrics
- **Multi-Policy Tracking**: Monitor exposure across different policy areas simultaneously
- **Real-Time Settlement**: Calculate profit/loss based on current vs. entry legislative indices
- **SIP-010 Compliance**: Fungible token standard for synthetic policy tokens
- **Position Management**: Track and manage multiple synthetic exposure positions
- **Data Freshness Verification**: Automatic staleness checks (24-hour maximum)
- **Emergency Controls**: Protocol pause/resume functionality for risk management

## Technical Specifications

### Blockchain
- **Network**: Stacks
- **Language**: Clarity
- **Token Standard**: SIP-010 Fungible Token

### Smart Contract Details
- **Contract Name**: PoliSynth
- **Version**: 1.0.0
- **Token**: polisynth-token (fungible)

### Key Parameters
- **Maximum Data Staleness**: 144 blocks (~24 hours at 10 min/block)
- **Impact Score Range**: 0-1000
- **Compliance Burden Range**: 0-1000
- **Legislative Index Range**: 0-∞ (unbounded)
- **Position Multiplier Range**: 1-10x leverage

### Data Structures

#### Oracles Map
```clarity
{
  authorized: bool,
  reputation: uint,
  last-update: uint
}
```

#### Policies Map
```clarity
{
  name: (string-ascii 64),
  description: (string-ascii 256),
  oracle: principal,
  impact-score: uint,
  last-updated: uint,
  active: bool
}
```

#### Oracle Feeds Map
```clarity
{
  legislative-index: uint,
  compliance-burden: uint,
  timestamp: uint,
  block-height: uint
}
```

#### Positions Map
```clarity
{
  synthetic-balance: uint,
  entry-index: uint,
  entry-block: uint,
  multiplier: uint
}
```

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) - Clarity development environment
- [Node.js](https://nodejs.org/) v16 or higher
- [Stacks Wallet](https://www.hiro.so/wallet) for testnet/mainnet interactions

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd PoliSynth
```

2. Install dependencies:
```bash
cd PoliSynth_contract
npm install
```

3. Run tests:
```bash
npm test
```

4. Run tests with coverage:
```bash
npm run test:report
```

5. Watch mode for development:
```bash
npm run test:watch
```

## Usage Examples

### For Contract Owner

#### 1. Register an Oracle
```clarity
(contract-call? .PoliSynth register-oracle 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)
```

#### 2. Create a Policy
```clarity
(contract-call? .PoliSynth create-policy
  "Environmental Policy"
  "Tracking EPA regulations and climate legislation"
  'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)
```

#### 3. Deactivate a Policy
```clarity
(contract-call? .PoliSynth deactivate-policy u1)
```

#### 4. Pause Protocol (Emergency)
```clarity
(contract-call? .PoliSynth pause-protocol)
```

#### 5. Resume Protocol
```clarity
(contract-call? .PoliSynth resume-protocol)
```

### For Oracles

#### Submit Data Update
```clarity
(contract-call? .PoliSynth submit-oracle-data
  u1                    ;; policy-id
  u750                  ;; legislative-index
  u600)                 ;; compliance-burden
```

### For Users

#### 1. Open a Position
```clarity
(contract-call? .PoliSynth open-position
  u1                    ;; policy-id
  u1000                 ;; amount
  u5)                   ;; multiplier (5x leverage)
```

#### 2. Close a Position
```clarity
(contract-call? .PoliSynth close-position u1)
```

#### 3. Transfer Synthetic Tokens
```clarity
(contract-call? .PoliSynth transfer
  u500
  tx-sender
  'ST2CY5V39NHDPWSXMW9QDT3HC3GD6Q6XX4CFRK9AG)
```

#### 4. Check Position Details
```clarity
(contract-call? .PoliSynth get-position
  tx-sender
  u1)
```

#### 5. Check Current PnL
```clarity
(contract-call? .PoliSynth get-position-pnl
  tx-sender
  u1)
```

## Contract Functions Documentation

### Public Functions

#### Oracle Management

**`register-oracle (oracle principal)`**
- **Access**: Contract owner only
- **Purpose**: Authorize a new oracle to submit data feeds
- **Returns**: `(response bool uint)`

**`revoke-oracle (oracle principal)`**
- **Access**: Contract owner only
- **Purpose**: Revoke authorization from an oracle
- **Returns**: `(response bool uint)`

#### Policy Management

**`create-policy (name (string-ascii 64)) (description (string-ascii 256)) (oracle principal)`**
- **Access**: Contract owner only
- **Purpose**: Create a new policy tracking area
- **Returns**: `(response bool uint)`
- **Notes**: Oracle must be authorized; initial impact score set to 500

**`deactivate-policy (policy-id uint)`**
- **Access**: Contract owner only
- **Purpose**: Deactivate a policy (prevents new positions)
- **Returns**: `(response bool uint)`

#### Oracle Data Feed Updates

**`submit-oracle-data (policy-id uint) (legislative-index uint) (compliance-burden uint)`**
- **Access**: Authorized oracle only
- **Purpose**: Submit updated legislative data for a policy
- **Returns**: `(response bool uint)`
- **Notes**: Updates policy impact score using weighted calculation (60% legislative, 40% compliance)

#### Position Management

**`open-position (policy-id uint) (amount uint) (multiplier uint)`**
- **Access**: Any user
- **Purpose**: Open a synthetic exposure position on a policy
- **Parameters**:
  - `policy-id`: Target policy ID
  - `amount`: Base token amount
  - `multiplier`: Leverage (1-10x)
- **Returns**: `(response uint uint)` - synthetic amount minted
- **Requirements**: Protocol not paused, policy active, fresh oracle data

**`close-position (policy-id uint)`**
- **Access**: Position owner only
- **Purpose**: Close position and realize PnL
- **Returns**: `(response uint uint)` - calculated PnL
- **Requirements**: Protocol not paused, fresh oracle data

**`transfer (amount uint) (sender principal) (recipient principal)`**
- **Access**: Token holder
- **Purpose**: Transfer synthetic tokens between accounts
- **Returns**: `(response bool uint)`

#### Admin Functions

**`pause-protocol ()`**
- **Access**: Contract owner only
- **Purpose**: Pause all position operations (emergency use)
- **Returns**: `(response bool uint)`

**`resume-protocol ()`**
- **Access**: Contract owner only
- **Purpose**: Resume protocol operations
- **Returns**: `(response bool uint)`

### Read-Only Functions

**`get-policy (policy-id uint)`**
- **Purpose**: Retrieve policy details
- **Returns**: Policy data or none

**`get-oracle-info (oracle principal)`**
- **Purpose**: Retrieve oracle information
- **Returns**: Oracle data or none

**`get-feed-data (oracle principal) (policy-id uint)`**
- **Purpose**: Retrieve latest oracle feed data
- **Returns**: Feed data or none

**`get-position (user principal) (policy-id uint)`**
- **Purpose**: Retrieve user's position details
- **Returns**: Position data or none

**`get-user-position-count (user principal)`**
- **Purpose**: Get total number of positions for a user
- **Returns**: `uint`

**`get-balance (account principal)`**
- **Purpose**: Get synthetic token balance
- **Returns**: `(response uint uint)`

**`get-total-supply ()`**
- **Purpose**: Get total synthetic token supply
- **Returns**: `(response uint uint)`

**`is-paused ()`**
- **Purpose**: Check if protocol is paused
- **Returns**: `bool`

**`get-policy-count ()`**
- **Purpose**: Get total number of policies created
- **Returns**: `uint`

**`get-position-pnl (user principal) (policy-id uint)`**
- **Purpose**: Calculate current profit/loss for a position
- **Returns**: `(response uint uint)`

### Private Functions

**`is-oracle-authorized (oracle principal)`**
- **Purpose**: Check if oracle is authorized
- **Returns**: `bool`

**`is-data-fresh (data-block-height uint)`**
- **Purpose**: Verify oracle data is not stale
- **Returns**: `bool`

**`get-latest-feed-data (policy-id uint)`**
- **Purpose**: Fetch latest feed data for policy's oracle
- **Returns**: Feed data or none

**`calculate-impact-score (legislative-index uint) (compliance-burden uint)`**
- **Purpose**: Calculate weighted impact score
- **Formula**: (legislative-index * 60% + compliance-burden * 40%)
- **Returns**: `uint`

**`calculate-pnl (entry-index uint) (current-index uint) (multiplier uint)`**
- **Purpose**: Calculate position profit/loss
- **Formula**: (current-index - entry-index) * multiplier
- **Returns**: `uint`

## Deployment Guide

### Testnet Deployment

1. Configure your Clarinet.toml with testnet settings:
```toml
[network]
name = "testnet"
```

2. Check the contract:
```bash
clarinet check
```

3. Deploy to testnet:
```bash
clarinet deployments generate --testnet
clarinet deployments apply --testnet
```

### Mainnet Deployment

1. Update network configuration:
```toml
[network]
name = "mainnet"
```

2. Audit the contract thoroughly

3. Deploy to mainnet:
```bash
clarinet deployments generate --mainnet
clarinet deployments apply --mainnet
```

4. Verify deployment:
```bash
clarinet deployments verify --mainnet
```

## Security Notes

### Critical Security Considerations

1. **Oracle Trust**: The protocol relies entirely on authorized oracles for data integrity. Compromised oracles can manipulate legislative indices and impact scores.

2. **Data Staleness**: Oracle data older than 144 blocks (~24 hours) is rejected. Ensure oracles maintain regular update schedules.

3. **Centralization Risk**: Contract owner has significant control:
   - Oracle authorization/revocation
   - Policy creation and deactivation
   - Protocol pause/resume
   - Consider multi-sig or DAO governance for production

4. **Leverage Risk**: 10x maximum multiplier can lead to significant losses if legislative indices move unfavorably.

5. **PnL Calculation**: Current implementation only accounts for positive index changes. Negative movements result in zero PnL rather than losses.

6. **No Collateral System**: Positions are opened by minting synthetic tokens without requiring collateral deposits. Consider implementing collateralization for production use.

7. **Integer Overflow**: Clarity provides automatic overflow protection, but validate input ranges for legislative-index and compliance-burden values.

8. **Reentrancy**: Clarity's design prevents reentrancy attacks, but verify all state changes occur before external calls.

### Recommended Audits

- Third-party smart contract audit before mainnet deployment
- Oracle feed reliability testing
- Stress testing with extreme legislative index values
- Multi-user position interaction testing
- Emergency pause/resume procedure validation

### Best Practices

1. **Oracle Selection**: Only authorize reputable data providers with proven track records
2. **Monitoring**: Implement off-chain monitoring for oracle data anomalies
3. **Gradual Rollout**: Start with low position limits and gradually increase
4. **Documentation**: Clearly communicate risks to users, especially regarding leverage
5. **Upgrade Path**: Consider implementing upgradeability or migration mechanisms
6. **Insurance Fund**: Establish protocol reserves for extreme market events

## Error Codes

- `u100` - err-owner-only: Caller is not contract owner
- `u101` - err-not-authorized: Caller not authorized for action
- `u102` - err-invalid-oracle: Oracle not authorized or invalid
- `u103` - err-insufficient-balance: Insufficient token balance
- `u104` - err-invalid-amount: Invalid amount (must be > 0)
- `u105` - err-policy-not-found: Policy does not exist or inactive
- `u106` - err-oracle-not-found: No oracle data available
- `u107` - err-stale-data: Oracle data too old (>144 blocks)
- `u108` - err-position-not-found: Position does not exist
- `u109` - err-invalid-multiplier: Multiplier outside 1-10 range

## Contributing

Contributions are welcome. Please ensure:
- All tests pass before submitting PRs
- Code follows Clarity best practices
- Documentation is updated for new features
- Security implications are clearly described

## License

ISC License

## Contact

For questions, issues, or collaboration inquiries, please open an issue in the repository.

---

**Disclaimer**: This protocol involves significant risks including smart contract vulnerabilities, oracle failures, and leverage-related losses. Use at your own risk. This is experimental software provided as-is without warranties.
