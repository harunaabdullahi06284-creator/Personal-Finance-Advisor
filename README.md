# Personal Finance Advisor

A comprehensive personal finance management system built on the Stacks blockchain using Clarity smart contracts. This system provides personalized financial advice, budget optimization, and goal tracking capabilities.

## Project Overview

The Personal Finance Advisor is designed to help users manage their financial health through two core smart contracts that analyze spending patterns and track financial goals. The system leverages blockchain technology to ensure data integrity and provide transparent financial tracking.

## Features

### Expense Analyzer
- Analyze spending patterns across different categories
- Identify savings opportunities through data-driven insights
- Track recurring expenses and unusual spending patterns
- Generate comprehensive spending reports

### Goal Tracker
- Set and track multiple financial goals
- Get actionable steps to achieve financial objectives
- Monitor progress with detailed analytics
- Receive milestone notifications and recommendations

## Smart Contracts

### 1. Expense Analyzer Contract (`expense-analyzer.clar`)
Analyzes spending patterns and identifies savings opportunities by:
- Categorizing expenses automatically
- Computing monthly spending averages
- Detecting anomalous spending behavior
- Suggesting budget optimizations

### 2. Goal Tracker Contract (`goal-tracker.clar`)
Tracks financial goals and suggests actionable steps by:
- Managing multiple concurrent financial goals
- Calculating progress towards targets
- Providing milestone tracking
- Offering personalized recommendations

## Technology Stack

- **Blockchain**: Stacks (Bitcoin Layer 2)
- **Smart Contract Language**: Clarity
- **Development Framework**: Clarinet
- **Testing**: Vitest
- **Package Manager**: NPM

## Getting Started

### Prerequisites
- Node.js (v16 or higher)
- Clarinet CLI
- Git

### Installation

1. Clone the repository:
```bash
git clone https://github.com/harunaabdullahi06284-creator/Personal-Finance-Advisor.git
cd Personal-Finance-Advisor
```

2. Install dependencies:
```bash
npm install
```

3. Check contract syntax:
```bash
clarinet check
```

4. Run tests:
```bash
npm test
```

## Usage

### Expense Analysis
The expense analyzer allows users to input their spending data and receive insights about their financial habits. Users can categorize expenses and get recommendations for optimization.

### Goal Management
Users can set various financial goals (savings, debt reduction, investment targets) and track their progress over time. The system provides actionable steps to achieve these goals.

## Development

### Project Structure
```
├── contracts/
│   ├── expense-analyzer.clar
│   └── goal-tracker.clar
├── tests/
│   ├── expense-analyzer_test.ts
│   └── goal-tracker_test.ts
├── settings/
│   ├── Devnet.toml
│   ├── Testnet.toml
│   └── Mainnet.toml
├── Clarinet.toml
├── package.json
└── README.md
```

### Testing
Run all tests:
```bash
clarinet test
```

Run specific contract tests:
```bash
clarinet test tests/expense-analyzer_test.ts
```

### Deployment
The contracts can be deployed to different networks using Clarinet's built-in deployment tools.

## Contributing

1. Fork the repository
2. Create your feature branch (`git checkout -b feature/AmazingFeature`)
3. Commit your changes (`git commit -m 'Add some AmazingFeature'`)
4. Push to the branch (`git push origin feature/AmazingFeature`)
5. Open a Pull Request

## Security Considerations

- All financial data is handled with strict privacy measures
- Smart contracts are designed with fail-safe mechanisms
- Input validation prevents malicious data injection
- Access controls ensure user data privacy

## License

This project is licensed under the MIT License - see the LICENSE file for details.

## Support

For questions and support, please open an issue in the GitHub repository or contact the development team.

## Roadmap

- [ ] Advanced analytics dashboard
- [ ] Integration with external financial data providers
- [ ] Mobile application development
- [ ] Multi-currency support
- [ ] AI-powered financial recommendations

---

Built with ❤️ for the Stacks ecosystem