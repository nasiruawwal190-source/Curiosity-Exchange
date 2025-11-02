# Curiosity-Exchange

A marketplace where questions trade for micro-explanations.

## Overview

Curiosity-Exchange is a decentralized platform built on the Stacks blockchain that creates a unique marketplace for knowledge exchange. The system enables users to ask questions and receive concise, valuable explanations from domain experts, with pricing mechanisms that reflect the rarity and demand of specific expertise.

## Core Concepts

### Question-Answer Marketplace

The platform operates as a liquid marketplace where:
- Users post questions that need expert answers
- Domain experts provide micro-explanations
- Questions are matched with appropriate experts based on expertise domains
- All transactions are transparent and recorded on-chain

### Economic Model

The system implements two key economic mechanisms:

1. **Liquidity Pool Matching**: Matches niche questions with domain mini-experts based on expertise areas and availability
2. **Bonding Curve Pricing**: Dynamically prices explanations based on rarity of expertise and market demand

## Smart Contracts

### 1. Question Liquidity Pool

**Purpose**: Matches niche questions with domain mini-experts

**Key Features**:
- Question submission with bounty rewards
- Expert registration with domain specialization
- Automated matching based on expertise domains
- Answer submission and validation
- Reward distribution to experts

**Functions**:
- Submit questions with STX bounty
- Register as an expert in specific domains
- Claim questions based on expertise
- Submit answers to claimed questions
- Validate and complete question-answer cycles

### 2. Explanation Bonding Curve

**Purpose**: Prices clarity by rarity and demand

**Key Features**:
- Dynamic pricing based on expert reputation
- Demand-based price adjustments
- Rarity scoring for specialized knowledge
- Expert ranking system
- Price discovery mechanism

**Functions**:
- Calculate explanation prices based on demand
- Track expert performance and reputation
- Adjust pricing curves based on market activity
- Reward high-quality explanations
- Penalize low-quality responses

## Technical Stack

- **Blockchain**: Stacks
- **Smart Contract Language**: Clarity
- **Development Framework**: Clarinet
- **Testing**: Clarinet Test Suite

## Getting Started

### Prerequisites

- Clarinet installed ([Installation Guide](https://docs.hiro.so/clarinet))
- Node.js and npm (for testing)
- Git

### Installation

```bash
# Clone the repository
git clone https://github.com/nasiruawwal190-source/Curiosity-Exchange.git

# Navigate to project directory
cd Curiosity-Exchange

# Check contract syntax
clarinet check

# Run tests
clarinet test
```

### Project Structure

```
Curiosity-Exchange/
├── contracts/
│   ├── question-liquidity-pool.clar
│   └── explanation-bonding-curve.clar
├── tests/
│   ├── question-liquidity-pool.test.ts
│   └── explanation-bonding-curve.test.ts
├── settings/
│   ├── Devnet.toml
│   ├── Testnet.toml
│   └── Mainnet.toml
├── Clarinet.toml
├── package.json
└── README.md
```

## How It Works

### For Question Askers

1. Submit a question with a bounty (in STX)
2. Specify the domain of expertise needed
3. Wait for expert matching
4. Receive micro-explanation
5. Validate and release bounty

### For Experts

1. Register as an expert with domain specializations
2. Build reputation through quality answers
3. Get matched with relevant questions
4. Provide concise, valuable explanations
5. Earn rewards based on demand and quality

## Economic Incentives

- **Dynamic Pricing**: Prices adjust based on expert rarity and demand
- **Reputation System**: High-quality experts earn higher rates
- **Bounty Mechanism**: Question askers set minimum bounties
- **Quality Rewards**: Validated answers receive full bounty plus bonuses
- **Market Discovery**: Prices reflect true value of specialized knowledge

## Use Cases

- Technical problem-solving
- Domain-specific expertise on demand
- Quick consultation marketplace
- Knowledge monetization platform
- Expert discovery and validation

## Security Considerations

- All funds are held in escrow until answer validation
- Time-locked question claims prevent expert monopolization
- Reputation system prevents spam and low-quality answers
- On-chain transparency ensures fair dispute resolution

## Development Roadmap

- [x] Core contract architecture
- [x] Question submission and matching
- [x] Bonding curve pricing mechanism
- [ ] Advanced reputation algorithms
- [ ] Multi-sig validation for disputes
- [ ] Cross-contract integrations
- [ ] Frontend DApp interface

## Contributing

Contributions are welcome! Please feel free to submit pull requests or open issues for bugs and feature requests.

## License

MIT License

## Contact

For questions and support, please open an issue on GitHub.

---

Built with Clarity on Stacks 🔗
