# Production Hotfix On Friday Simulator

A Clarity smart contract system that calculates the probability of Friday afternoon production hotfixes ruining your entire weekend. This humorous yet practical blockchain application tracks the relationship between deployment timing, confidence levels, and the inevitable rollback cycles.

## Overview

The Production Hotfix On Friday Simulator consists of two interconnected smart contracts that model the real-world phenomena of late-week production deployments:

1. **Merge to Main Temporal Proximity Risk** - Analyzes deployment risk based on temporal proximity to 5 PM Friday
2. **Rollback Shame Accumulator** - Tracks the notorious "fixed it!" → "rolling back" → "fixed for real" → "rolling back again" cycle

## Problem Statement

Software engineers worldwide face a universal dilemma: that seemingly "quick fix" at 4:30 PM on Friday that promises to be simple but often cascades into weekend-ruining incidents. This smart contract system quantifies and tracks this phenomenon on the blockchain, creating an immutable record of deployment decisions and their consequences.

## Features

### Risk Calculation
- **Time-based Risk Scoring**: Calculates risk scores based on how close to 5 PM Friday a deployment occurs
- **Confidence vs Reality Tracking**: Monitors the gap between developer confidence and actual outcomes
- **Historical Pattern Analysis**: Maintains deployment history for pattern recognition

### Rollback Tracking
- **Cycle Counting**: Tracks the number of rollback cycles for each deployment
- **Shame Accumulation**: Calculates accumulated "shame points" based on rollback frequency
- **Recovery Time Monitoring**: Measures time between deployment and final stability

### Data Persistence
- **Deployment Registry**: Maintains comprehensive records of all deployments
- **Developer Profiles**: Tracks individual developer risk patterns
- **Team Statistics**: Aggregates team-wide deployment metrics

## Smart Contracts

### merge-to-main-temporal-proximity-risk

This contract implements the core risk calculation engine:

- **Risk Assessment Functions**: Calculate deployment risk based on time and confidence
- **Deployment Recording**: Store deployment attempts with timestamps
- **Risk History**: Maintain historical risk scores for analysis
- **Alert System**: Flag high-risk deployments for team awareness

### rollback-shame-accumulator

This contract tracks the aftermath of risky deployments:

- **Rollback Event Recording**: Log each rollback with reason and timestamp
- **Cycle Detection**: Identify repeated rollback patterns
- **Shame Score Calculation**: Compute shame metrics based on rollback frequency
- **Recovery Tracking**: Monitor time to stable state

## Technical Details

### Built With
- **Clarity Language**: Smart contracts written in Clarity for Stacks blockchain
- **Clarinet**: Development and testing framework
- **Stacks Blockchain**: Deployment platform

### Data Structures
- Maps for storing deployment records keyed by deployment ID
- Vars for maintaining global statistics and counters
- Lists for tracking deployment sequences and patterns

### Security Features
- Input validation for all public functions
- Authorization checks for administrative operations
- Safe arithmetic to prevent overflow/underflow
- Immutable historical records

## Use Cases

### Individual Developers
- Self-awareness tool for deployment timing decisions
- Personal risk pattern analysis
- Confidence calibration feedback

### Development Teams
- Team-wide deployment behavior insights
- Cultural improvement through transparency
- Friendly competition for better deployment practices

### Engineering Management
- Data-driven policy decisions around deployment windows
- Team performance metrics
- Risk mitigation strategy development

## Getting Started

### Prerequisites
- Clarinet installed
- Node.js and npm
- Git

### Installation

```bash
git clone <repository-url>
cd Production-Hotfix-On-Friday-Simulator
npm install
```

### Testing

```bash
clarinet check
clarinet test
```

### Deployment

```bash
clarinet deploy
```

## Project Structure

```
Production-Hotfix-On-Friday-Simulator/
├── contracts/
│   ├── merge-to-main-temporal-proximity-risk.clar
│   └── rollback-shame-accumulator.clar
├── tests/
│   ├── merge-to-main-temporal-proximity-risk_test.ts
│   └── rollback-shame-accumulator_test.ts
├── settings/
│   ├── Devnet.toml
│   ├── Testnet.toml
│   └── Mainnet.toml
├── Clarinet.toml
├── package.json
└── README.md
```

## Contributing

Contributions are welcome! Whether it's adding new risk factors, improving shame calculation algorithms, or enhancing the tracking mechanisms, feel free to submit pull requests.

## License

This project is open source and available for educational and entertainment purposes.

## Disclaimer

This smart contract system is intended as both a humorous commentary on software development culture and a practical tool for deployment behavior analysis. While the data is stored on the blockchain, please use responsibly and remember: sometimes the best fix on Friday at 4:30 PM is the one you don't deploy until Monday morning.

## Acknowledgments

Inspired by countless Friday afternoon production incidents and the brave (or foolish) engineers who thought "this will just take 5 minutes."

---

**Remember**: The best time to deploy to production on Friday is never. The second-best time is Monday morning.
