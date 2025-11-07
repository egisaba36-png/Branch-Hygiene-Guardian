# Branch Hygiene Guardian

A smart contract system designed to maintain repository health by detecting stale branches and safely pruning them with proper archival and restoration capabilities.

## Overview

Branch Hygiene Guardian is a decentralized branch management system built on Stacks blockchain using Clarity smart contracts. The system provides automated detection of inactive branches and implements safe pruning mechanisms with full restore capabilities.

## Core Features

### Stale Branch Detection
- Monitors branch activity and tracks last commit timestamps
- Identifies branches with prolonged inactivity periods
- Detects open drift between branches and main
- Configurable staleness thresholds
- Activity tracking and reporting

### Safe Pruning
- Creates pull requests for branch closure
- Archives branch metadata before deletion
- Generates restore instructions automatically
- Maintains audit trail of all pruning operations
- Reversible operations with full history

## Smart Contracts

### 1. Stale Branch Detector
Responsible for identifying inactive branches and tracking their status.

**Key Functions:**
- Register branches for monitoring
- Update branch activity timestamps
- Check staleness status
- Report drift metrics
- Query branch health status

### 2. Safe Pruner
Handles the safe archival and pruning of stale branches with restore capabilities.

**Key Functions:**
- Archive branch metadata
- Generate restore instructions
- Execute safe pruning
- Retrieve archived branch data
- Restore branches from archive

## Architecture

The system uses a two-contract architecture:
1. **Detector Contract**: Monitors and identifies stale branches
2. **Pruner Contract**: Safely archives and prunes identified branches

This separation ensures clean responsibility boundaries and enables independent upgrades of each component.

## Data Structures

### Branch Record
- Branch name
- Last activity timestamp
- Commit hash
- Activity score
- Status flags

### Archive Entry
- Original branch data
- Restore instructions
- Archival timestamp
- Pruning reason
- Metadata preservation

## Usage

### Registering a Branch
Register a branch to begin monitoring its activity status.

### Checking Staleness
Query the detector contract to determine if a branch has become stale based on configured thresholds.

### Archiving and Pruning
When a branch is identified as stale, use the pruner contract to safely archive and remove it while maintaining restoration capabilities.

### Restoring Branches
Archived branches can be restored using the generated restore instructions stored in the contract.

## Security Features

- Owner-only administrative functions
- Read-only public query functions
- Immutable audit trail
- Protected archival operations
- Validated state transitions

## Configuration

Staleness thresholds and activity scoring parameters can be configured by contract owners to match repository policies.

## Development

Built with:
- **Clarity**: Smart contract language
- **Clarinet**: Development and testing framework
- **Stacks Blockchain**: Layer-1 blockchain platform

## Testing

Run the test suite:
```bash
clarinet test
```

Verify contract syntax:
```bash
clarinet check
```

## License

MIT License

## Contributing

Contributions are welcome! Please ensure all contracts pass `clarinet check` before submitting pull requests.

## Support

For issues and questions, please open a GitHub issue in the repository.
