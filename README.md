# Side Project Graveyard Archaeologist

A blockchain-based analytics system for tracking the lifecycle of abandoned software projects, measuring developer commitment patterns, and correlating project abandonment with emerging technology trends.

## Overview

The Side Project Graveyard Archaeologist is a smart contract platform built on the Stacks blockchain using Clarity. This system excavates and analyzes abandoned repositories to determine patterns in hobby project commitment and provides quantitative metrics on developer enthusiasm decay.

## Core Features

### 1. Initial Commit Enthusiasm Metric
Tracks and analyzes the relationship between first-day commits and subsequent periods of inactivity. This contract calculates:
- Commit velocity during the initial enthusiasm phase
- Duration of silence periods following initial activity
- Half-life calculations for project commitment
- Enthusiasm decay rates over time

### 2. New Framework Distraction Counter
Monitors project abandonment patterns and correlates them with trending technologies on platforms like HackerNews. This contract provides:
- Abandonment event tracking
- Trend correlation analysis
- Framework popularity impact metrics
- Distraction pattern identification

## Architecture

The system consists of two independent smart contracts:

- **initial-commit-enthusiasm-metric.clar** - Handles commitment pattern analysis
- **new-framework-distraction-counter.clar** - Manages trend correlation tracking

Both contracts operate autonomously without cross-contract dependencies, ensuring modularity and maintainability.

## Technical Stack

- **Blockchain:** Stacks
- **Smart Contract Language:** Clarity
- **Development Tool:** Clarinet
- **Testing Framework:** Vitest

## Use Cases

1. **Developer Self-Awareness:** Help developers understand their project commitment patterns
2. **Research Analytics:** Provide data for studying software development behaviors
3. **Trend Analysis:** Identify correlations between tech trends and project abandonment
4. **Portfolio Management:** Track and categorize side project lifecycles

## Data Integrity

All metrics and tracking data are stored immutably on the blockchain, ensuring transparent and tamper-proof analytics.

## Getting Started

### Prerequisites

- Clarinet CLI installed
- Node.js and npm
- Stacks wallet for blockchain interaction

### Installation

```bash
# Clone the repository
git clone https://github.com/bawanuhu750-create/Side-Project-Graveyard-Archaeologist.git

# Navigate to project directory
cd Side-Project-Graveyard-Archaeologist

# Install dependencies
npm install

# Check contract syntax
clarinet check
```

### Running Tests

```bash
npm test
```

### Deployment

Contracts can be deployed to Stacks testnet or mainnet using Clarinet deployment tools.

## Project Structure

```
Side-Project-Graveyard-Archaeologist/
├── contracts/
│   ├── initial-commit-enthusiasm-metric.clar
│   └── new-framework-distraction-counter.clar
├── tests/
├── settings/
│   ├── Devnet.toml
│   ├── Testnet.toml
│   └── Mainnet.toml
├── Clarinet.toml
├── package.json
└── README.md
```

## Contributing

Contributions are welcome! Please follow standard git workflow:

1. Fork the repository
2. Create a feature branch
3. Commit your changes with descriptive messages
4. Submit a pull request

## License

MIT License - feel free to use this project for learning and analysis purposes.

## Future Enhancements

- Integration with GitHub API for automated repository scanning
- Machine learning models for prediction accuracy improvement
- Dashboard UI for visualizing commitment patterns
- Cross-chain analytics support

## Contact

For questions or collaboration opportunities, please open an issue on GitHub.

---

*Excavating the digital remains of yesterday's ambitious ideas, one commit at a time.*
