## Overview

This PR introduces the Branch Hygiene Guardian smart contract system, a decentralized solution for automated branch management on the Stacks blockchain.

## What's New

### Stale Branch Detector Contract
A monitoring system that tracks branch activity and identifies branches that have become inactive or drifted from the main branch.

**Core Capabilities:**
- Register and monitor branches with unique IDs
- Track last commit timestamps and activity logs
- Calculate staleness scores based on configurable thresholds
- Detect drift between feature branches and main
- Maintain comprehensive activity history for each branch
- Batch processing for checking multiple branches simultaneously

**Data Structures:**
- Branch registry with metadata (name, commit hash, drift score, owner, timestamps)
- Activity logs tracking all branch interactions
- Configurable staleness thresholds (default: 30 days worth of blocks)
- Branch-to-ID mappings for efficient lookups

### Safe Pruner Contract
An archival and pruning system that ensures branches can be safely removed while preserving full restoration capabilities.

**Core Capabilities:**
- Archive branch metadata before deletion
- Generate detailed restore instructions with commands
- Track complete pruning history with audit trails
- Support branch restoration from archives
- Batch archive multiple branches in single transaction
- Owner and authorized user access controls
- Toggle pruning on/off globally

**Data Structures:**
- Archive registry with original branch data
- Restore instruction storage (up to 1024 character instructions)
- Complete pruning history with timestamps and actors
- Restoration tracking with success flags
- PR reference storage for documentation

## Technical Implementation

### Architecture

The system uses a clean two-contract separation:
1. **Detector**: Identifies branches needing attention
2. **Pruner**: Safely handles archival and removal

This design enables independent operation and future extensibility.

### Key Features

**Security:**
- Owner-only administrative functions
- Per-archive authorization checks
- Protected state mutations
- Immutable audit trails

**Flexibility:**
- Configurable staleness thresholds
- Custom metadata support
- Batch operations for efficiency
- Reversible archival operations

**Data Integrity:**
- Comprehensive activity logging
- Full restore instruction generation
- Timestamp tracking at block height precision
- Duplicate prevention mechanisms

## Contract Specifications

**stale-branch-detector.clar**
- 277 lines of Clarity code
- 8 data maps for comprehensive tracking
- 11 public functions
- 10 read-only query functions
- Staleness threshold: 4320 blocks (~30 days)

**safe-pruner.clar**
- 295 lines of Clarity code
- 5 data maps for archive management
- 6 public functions
- 8 read-only query functions
- Support for batch operations (up to 5 branches)

## Testing

Contracts validated with `clarinet check` - all syntax checks passing successfully.

Test scaffolding generated for both contracts using Clarinet's testing framework.

## Configuration

Updated `Clarinet.toml` with both contract registrations.
Updated `package.json` with project dependencies.

## Use Cases

1. **Repository Maintenance**: Automatically identify and safely archive stale feature branches
2. **Compliance**: Maintain immutable audit trails of all branch management actions
3. **Team Coordination**: Track branch ownership and activity across distributed teams
4. **Safe Cleanup**: Archive branches with confidence knowing they can be restored
5. **Drift Detection**: Identify branches that have fallen behind main branch

## Future Enhancements

- Integration with GitHub webhooks for automatic branch registration
- Notification system for stale branch alerts
- Analytics dashboard for branch health metrics
- Cross-contract calls between detector and pruner
- Automated pruning based on staleness scores

## Notes

- All contracts use `stacks-block-height` for blockchain height references
- Warnings for unchecked data are expected in user-input functions
- Contract deployment requires Stacks wallet with STX for transaction fees
- Default staleness threshold assumes 10-minute block times