# Municipal Pothole Repair Request Tracking

A blockchain-based public works platform for managing resident complaints, prioritizing repairs, dispatching crews, and tracking completion of pothole repairs.

## Overview

This smart contract system enables municipalities to efficiently manage pothole repair requests from initial complaint through completion. Built on the Stacks blockchain using Clarity, it provides transparent, immutable tracking of all repair activities.

## Features

- **Request Logging**: Residents and officials can submit pothole repair requests with location details
- **Severity Assessment**: Automated and manual severity classification (minor, moderate, severe, critical)
- **Work Order Management**: Generate and assign work orders to repair crews
- **Crew Dispatch**: Track which crews are assigned to specific repair jobs
- **Status Tracking**: Monitor requests through their lifecycle (submitted → assessed → assigned → in-progress → completed)
- **Completion Verification**: Document repair completion with timestamps and crew confirmation
- **Priority Queue**: Automatically prioritize repairs based on severity and submission date
- **Reporting**: Generate statistics on repair times, crew performance, and request volumes

## System Architecture

### Core Components

1. **Repair Request Registry**: Stores all pothole reports with location, severity, and status
2. **Work Order System**: Manages assignment of repairs to crews
3. **Crew Management**: Tracks available crews and their current assignments
4. **Priority Engine**: Determines repair order based on configurable criteria
5. **Status Tracking**: Maintains current state of all requests

### Data Structures

- **Repair Requests**: Location coordinates, address, severity level, reporter info, submission timestamp
- **Work Orders**: Request ID, assigned crew, priority score, creation date, estimated completion
- **Crew Records**: Crew ID, current status, active assignments, completion history
- **Completion Reports**: Work order ID, completion timestamp, crew notes, verification data

## Smart Contract Functions

### Public Functions

- `submit-repair-request`: Create new pothole repair request
- `assess-severity`: Evaluate and classify repair urgency
- `create-work-order`: Generate work order for approved request
- `assign-crew`: Dispatch crew to work order
- `update-status`: Modify request/work order status
- `complete-repair`: Mark repair as finished with verification
- `get-request-details`: Retrieve information about specific request
- `get-crew-assignments`: View current crew workload

### Administrative Functions

- `set-priority-weights`: Configure priority calculation parameters
- `register-crew`: Add new repair crew to system
- `deactivate-crew`: Remove crew from active duty
- `override-priority`: Manually adjust request priority

## Usage

### For Residents

1. Submit repair request with location and description
2. Receive unique request ID for tracking
3. Monitor status updates through completion

### For Public Works Officials

1. Review incoming requests
2. Assess severity and assign priority
3. Create work orders and dispatch crews
4. Monitor progress and completion rates
5. Generate reports for analysis

### For Repair Crews

1. View assigned work orders
2. Navigate to repair locations
3. Update status during work
4. Submit completion reports

## Installation

```bash
# Clone the repository
git clone https://github.com/eniolaphillip0/Municipal-pothole-repair-request-tracking.git

# Navigate to project directory
cd Municipal-pothole-repair-request-tracking

# Install dependencies
npm install

# Run Clarinet checks
clarinet check
```

## Testing

```bash
# Run all tests
clarinet test

# Run specific test file
clarinet test tests/pothole-repair-coordinator_test.ts
```

## Deployment

```bash
# Deploy to testnet
clarinet deploy --testnet

# Deploy to mainnet
clarinet deploy --mainnet
```

## Configuration

Key parameters can be configured in `Clarinet.toml`:

- Priority weight factors
- Severity thresholds
- Crew capacity limits
- Status transition rules

## Benefits

- **Transparency**: All requests and actions recorded on blockchain
- **Accountability**: Immutable audit trail of all repair activities
- **Efficiency**: Automated prioritization reduces response times
- **Citizen Engagement**: Residents can track their requests in real-time
- **Data-Driven**: Analytics enable better resource allocation
- **Cost Savings**: Optimized crew dispatch reduces operational costs

## Security

- Request submission requires valid principal
- Administrative functions restricted to authorized officials
- Status transitions follow strict validation rules
- Crew assignments verified against capacity
- All modifications timestamped and logged

## Roadmap

- [ ] Mobile app integration for resident submissions
- [ ] Photo upload capability for damage documentation
- [ ] Integration with GIS mapping systems
- [ ] Automated severity assessment using ML
- [ ] Crew routing optimization
- [ ] Predictive maintenance analytics
- [ ] Inter-municipal data sharing

## Contributing

Contributions welcome! Please submit pull requests with:

- Clear description of changes
- Test coverage for new features
- Documentation updates
- Adherence to Clarity best practices

## License

MIT License - see LICENSE file for details

## Support

For issues, questions, or suggestions:

- Open an issue on GitHub
- Contact: municipal-tech-support@example.com

## Acknowledgments

Built with Clarinet and Stacks blockchain technology to improve municipal infrastructure management and citizen services.

---

**Version**: 1.0.0  
**Last Updated**: 2025  
**Status**: Active Development
