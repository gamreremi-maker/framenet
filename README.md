
FrameNet is a decentralized smart ownership registry for animation intellectual property on the Stacks blockchain. It provides creators with an immutable, transparent system to register, track, and manage ownership rights for their animation works.

## Overview

Animation creators face challenges in proving ownership, tracking usage rights, and managing licensing for their creative works. FrameNet solves this by providing a blockchain-based registry that records ownership, transfer history, and licensing terms for animation IP.

## Core Features

### Ownership Registration
- Register new animation IP with comprehensive metadata
- Store creator information, titles, descriptions, and creation timestamps
- Generate unique identifiers for each registered work
- Immutable proof of creation and ownership

### Transfer Management
- Transfer ownership rights between parties
- Maintain complete transfer history on-chain
- Verify ownership before transfers
- Track current and previous owners

### Licensing System
- Grant time-bound licenses to third parties
- Define licensing terms and expiration dates
- Check active licenses for any registered work
- Revoke licenses when needed

### Metadata & Discovery
- Retrieve complete information about registered works
- Query ownership details and transfer history
- Check creator portfolios
- Validate license status

## Smart Contract Architecture

The FrameNet contract implements:
- **IP Registry**: Core storage for animation works with unique identifiers
- **Ownership Tracking**: Current owner mapping and transfer records
- **License Management**: Active licenses with expiration tracking
- **Access Control**: Owner-only operations with validation
- **Statistics**: Total registrations and transfer counts

## Use Cases

1. **Independent Animators**: Register original characters and series to establish ownership
2. **Animation Studios**: Manage portfolios of IP assets on-chain
3. **Licensing Agents**: Grant and track usage rights for animation properties
4. **Collectors**: Acquire and transfer ownership of animation IP rights
5. **Legal Verification**: Provide immutable proof of ownership and creation date

## Technical Details

Built with Clarity smart contract language on the Stacks blockchain, FrameNet leverages:
- Non-Fungible Token patterns for unique IP identification
- Map-based storage for efficient data retrieval
- Principal-based access control for security
- Block height timestamps for chronological tracking

## Getting Started

### Prerequisites
- Clarinet CLI installed
- Stacks wallet for contract deployment

### Development Setup

```bash
# Check contract syntax
clarinet check

# Run contract tests
clarinet test

# Deploy to devnet
clarinet integrate
```

## Contract Functions

### Public Functions
- `register-animation-ip`: Register new animation work
- `transfer-ownership`: Transfer IP to new owner
- `grant-license`: Issue time-bound license
- `revoke-license`: Cancel active license

### Read-Only Functions
- `get-ip-details`: Retrieve work information
- `get-owner`: Check current owner
- `get-license-info`: View license details
- `get-creator-works`: List creator's registered IPs

## Security Considerations

- Only current owners can transfer or license their works
- All ownership changes are permanently recorded
- License expirations are enforced via block height
- No privileged admin accounts or centralized control

## License

This project is open source and available for use in building decentralized IP management systems.

## Contact

For questions about FrameNet or to report issues, please open an issue in the project repository.
