# Focus-Tab-Overpopulation-Control

**Implements humane tab-culling practices.**

## Overview

Focus-Tab-Overpopulation-Control is a blockchain-based smart contract system designed to manage digital resource allocation through incentivized behavioral modification. This project implements two core contracts that work together to encourage better digital habits and resource management.

## Concept

In the modern digital age, browser tabs proliferate unchecked, consuming mental bandwidth and system resources. This project brings blockchain accountability to tab management through two innovative contracts:

1. **Curiosity Reaper** - Harvests tabs after 14 days of "I'll read this later"
2. **Context Switch Carbon Tax** - Charges mental fees for opening yet another "how to focus" article

## Architecture

### Smart Contracts

#### 1. Curiosity Reaper
Manages the lifecycle of deferred content by tracking tabs and enforcing time-based culling policies. This contract implements:
- Tab registration with timestamps
- 14-day grace period tracking
- Automated reaping mechanisms
- User rewards for voluntary cleanup

#### 2. Context Switch Carbon Tax
Implements an economic disincentive for excessive context switching by:
- Tracking article opens by category
- Calculating cumulative "carbon tax" for productivity-related content
- Redistributing fees to focused users
- Maintaining leaderboards for minimal context switching

## Technical Stack

- **Language**: Clarity
- **Platform**: Stacks Blockchain
- **Development Tool**: Clarinet
- **Testing Framework**: Vitest

## Project Structure

```
Focus-Tab-Overpopulation-Control/
├── contracts/
│   ├── curiosity-reaper.clar
│   └── context-switch-carbon-tax.clar
├── tests/
│   ├── curiosity-reaper.test.ts
│   └── context-switch-carbon-tax.test.ts
├── settings/
│   ├── Devnet.toml
│   ├── Testnet.toml
│   └── Mainnet.toml
├── Clarinet.toml
├── package.json
└── README.md
```

## Features

### Curiosity Reaper Features
- **Tab Registration**: Users can register tabs with metadata
- **Time-Locked Storage**: Tabs are held for a 14-day period
- **Voluntary Cleanup**: Users can close tabs early for bonus rewards
- **Automated Reaping**: System harvests tabs after expiration
- **Reward Distribution**: STX rewards for maintaining clean habits

### Context Switch Carbon Tax Features
- **Category Tracking**: Monitors opens by article category
- **Progressive Taxation**: Higher rates for repeat context switches
- **Fee Collection**: Accumulates STX fees in contract treasury
- **Reward Pool**: Distributes fees to focused users
- **Statistics Dashboard**: Tracks personal and global metrics

## Getting Started

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) installed
- Node.js and npm
- Git

### Installation

```bash
# Clone the repository
git clone https://github.com/muhammadkolo827-spec/Focus-Tab-Overpopulation-Control.git

# Navigate to project directory
cd Focus-Tab-Overpopulation-Control

# Install dependencies
npm install

# Run contract checks
clarinet check

# Run tests
npm test
```

### Development

```bash
# Create a new contract
clarinet contract new <contract-name>

# Check contract syntax
clarinet check

# Run tests
clarinet test

# Open Clarinet console
clarinet console
```

## Usage Examples

### Registering a Tab (Curiosity Reaper)

```clarity
(contract-call? .curiosity-reaper register-tab "https://example.com/article" "Learn Rust")
```

### Opening an Article (Context Switch Carbon Tax)

```clarity
(contract-call? .context-switch-carbon-tax open-article "productivity" u1000000)
```

### Checking Your Stats

```clarity
(contract-call? .curiosity-reaper get-user-stats tx-sender)
(contract-call? .context-switch-carbon-tax get-user-stats tx-sender)
```

## Smart Contract Functions

### Curiosity Reaper Public Functions
- `register-tab` - Register a new tab for tracking
- `reap-tab` - Manually close a tracked tab
- `claim-rewards` - Collect accumulated cleanup rewards
- `get-user-stats` - View personal tab management statistics

### Context Switch Carbon Tax Public Functions
- `open-article` - Log an article open (with fee payment)
- `claim-focus-rewards` - Collect rewards for focused behavior
- `get-tax-rate` - Check current tax rate for a category
- `get-user-stats` - View personal context switching statistics

## Testing

The project includes comprehensive test suites for both contracts:

```bash
# Run all tests
npm test

# Run specific contract tests
clarinet test --filter curiosity-reaper
clarinet test --filter context-switch-carbon-tax
```

## Deployment

### Local Development

```bash
clarinet integrate
```

### Testnet Deployment

Update `settings/Testnet.toml` with your configuration, then:

```bash
clarinet deploy --testnet
```

### Mainnet Deployment

Update `settings/Mainnet.toml` with your configuration, then:

```bash
clarinet deploy --mainnet
```

## Security Considerations

- All monetary transactions are audited
- Time-based functions use block height for consistency
- User data is isolated per principal
- No cross-contract dependencies to minimize attack surface
- Input validation on all public functions

## Roadmap

- [ ] Integration with browser extensions
- [ ] Mobile app for tab tracking
- [ ] Advanced analytics dashboard
- [ ] Community governance for tax rates
- [ ] Cross-chain compatibility
- [ ] NFT badges for focus achievements

## Contributing

Contributions are welcome! Please read our contributing guidelines and submit pull requests to the `development` branch.

## License

MIT License - See LICENSE file for details

## Contact

- GitHub: [@muhammadkolo827-spec](https://github.com/muhammadkolo827-spec)
- Project Link: [https://github.com/muhammadkolo827-spec/Focus-Tab-Overpopulation-Control](https://github.com/muhammadkolo827-spec/Focus-Tab-Overpopulation-Control)

## Acknowledgments

- Stacks Foundation for the Clarity language
- Hiro Systems for Clarinet
- The blockchain community for inspiration

---

**Remember**: A closed tab is a happy tab. Stay focused! 🎯
