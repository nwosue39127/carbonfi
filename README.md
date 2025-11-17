
CarbonFi is a blockchain-based platform for trading verified carbon offsets in a transparent, secure, and decentralized manner. Built on the Stacks blockchain using Clarity smart contracts, CarbonFi enables organizations and individuals to trade carbon credits directly without intermediaries.

## Overview

The carbon offset market traditionally suffers from opacity, high fees, and limited access. CarbonFi solves these problems by creating an open marketplace where verified carbon offsets can be tokenized, listed, traded, and retired on-chain.

## Core Features

### Carbon Credit Registration
- Register verified carbon offset projects with detailed metadata
- Each credit represents one metric ton of CO2 equivalent offset
- Project verification tracked on-chain with issuer signatures

### Trading Marketplace
- List carbon credits for sale at custom prices
- Buy credits directly from sellers with instant settlement
- Cancel listings at any time before purchase
- Price discovery through open market mechanics

### Credit Retirement
- Permanently retire credits to claim environmental impact
- Retirement tracked on-chain with immutable records
- Transfer credits to other addresses before retirement

### Portfolio Management
- Track owned credits by holder address
- View available balance and retired totals
- Monitor project-specific holdings

## Technical Architecture

The system uses a single smart contract that manages:
- Credit issuance and tracking
- Marketplace listings and order books
- Ownership transfers and retirement
- Project metadata storage
- Transaction history

## Security Features

- Owner-only administrative functions
- Input validation on all public functions
- Balance checks before transfers
- Atomic transactions preventing double-spend
- Immutable retirement records

## Getting Started

### Prerequisites
- Clarinet CLI installed
- Node.js and npm

### Installation

```bash
cd carbonfi
npm install
```

### Running Tests

```bash
clarinet check
clarinet test
```

### Contract Deployment

Deploy to testnet:
```bash
clarinet deploy --testnet
```

Deploy to mainnet:
```bash
clarinet deploy --mainnet
```

## Usage Examples

### Register Carbon Credits
Issuers can register new carbon offset projects with verified credits.

### List Credits for Sale
Holders can list any quantity of their credits at a desired price per ton.

### Purchase Credits
Buyers can purchase listed credits instantly with STX payment.

### Retire Credits
Holders can permanently retire credits to claim environmental benefits.

## Contract Functions

### Administrative
- `register-project` - Register new verified carbon projects
- `issue-credits` - Mint credits for verified projects

### Trading
- `list-credits` - Create marketplace listing
- `cancel-listing` - Remove active listing
- `buy-credits` - Purchase listed credits

### Transfers & Retirement
- `transfer-credits` - Send credits to another address
- `retire-credits` - Permanently retire credits

### Read-Only
- `get-balance` - Check credit balance
- `get-listing` - View listing details
- `get-project-info` - Read project metadata

## Data Structures

### Projects
Stores project ID, name, issuer, verification standard, and total supply.

### Balances
Maps holder addresses to credit quantities by project.

### Listings
Contains seller address, project, amount, price, and status.

### Retirements
Records permanent retirement events with timestamp and reason.

## Standards Compliance

CarbonFi supports multiple carbon verification standards:
- VCS (Verified Carbon Standard)
- Gold Standard
- CDM (Clean Development Mechanism)
- CAR (Climate Action Reserve)

## Future Enhancements

- Fractional credit trading
- Batch operations for multiple projects
- Price oracle integration
- Automated market maker pools
- Cross-chain bridges
- DAO governance for verification

## License

MIT License - see LICENSE file for details

## Contributing

Contributions welcome. Please submit pull requests with comprehensive tests.

## Contact

For questions or support, open an issue in the repository.
