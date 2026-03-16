
ModNet is a decentralized blockchain-based system designed to record and audit AI moderation decisions, creating a transparent and immutable record of content moderation biases. The system enables researchers, auditors, and the public to track patterns in AI censorship decisions across different platforms and AI models.

## Features

- **Moderation Record Tracking**: Store AI moderation decisions with detailed metadata
- **Bias Detection**: Track patterns of censorship across different content categories
- **Transparent Auditing**: Public, immutable records of AI moderation decisions
- **Model Performance Metrics**: Track accuracy and bias metrics for different AI models
- **Content Category Analysis**: Monitor censorship patterns across various content types
- **Auditor Management**: Register and manage certified auditors for validation

## Smart Contract Architecture

The ModNet smart contract (`modnet.clar`) provides the following core functionality:

### Data Structures
- **Moderation Records**: Store individual AI moderation decisions
- **AI Models**: Register and track different AI moderation models  
- **Content Categories**: Classify content into different types for analysis
- **Auditor Registry**: Manage authorized auditors who can validate records
- **Bias Reports**: Generate and store bias analysis reports

### Core Functions
- Submit moderation records
- Register AI models and auditors
- Query moderation history and patterns
- Generate bias analysis reports
- Track model performance metrics

## Installation

1. Clone the repository
2. Install Clarinet CLI
3. Run `clarinet check` to validate contracts
4. Deploy to desired network using Clarinet

## Usage

### Submitting a Moderation Record
```clarity
(contract-call? .modnet submit-moderation-record
  u123 ; content-id
  "hate-speech" ; category  
  true ; was-censored
  u95 ; confidence-score
  "gpt-4-moderator") ; model-name
```

### Querying Moderation History
```clarity
(contract-call? .modnet get-moderation-records-by-category "hate-speech")
```

### Generating Bias Report
```clarity
(contract-call? .modnet generate-bias-report "gpt-4-moderator" "hate-speech")
```

## Project Structure

```
modnet/
├── contracts/
│   └── modnet.clar          # Main smart contract
├── tests/                   # Test files
├── settings/               # Network configurations  
├── docs/                   # Documentation
├── Clarinet.toml          # Project configuration
├── package.json           # Package dependencies
└── README.md             # This file
```

## Development

### Prerequisites
- Clarinet CLI installed
- Basic understanding of Clarity smart contracts
- Node.js for running tests

### Testing
Run tests with:
```bash
clarinet test
```

### Validation
Check contract syntax:
```bash
clarinet check
```

## Contributing

1. Fork the repository
2. Create a feature branch
3. Make your changes
4. Run tests and validation
5. Submit a pull request

## License

This project is open source and available under the MIT License.

## Support

For questions, issues, or contributions, please visit our GitHub repository or contact the development team.