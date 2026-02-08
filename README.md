## Overview

SeaTrack is a blockchain-based smart contract system for recording and tracking vessel carbon footprints in the maritime industry. This decentralized solution enables transparent monitoring of maritime emissions, helping to ensure accountability and compliance with environmental regulations.

## Features

- **Vessel Registration**: Register vessels with unique identifiers and ownership details
- **Emission Recording**: Log carbon emissions for each voyage with detailed metadata
- **Voyage Tracking**: Track individual voyages with departure, arrival, and emission data
- **Emission Calculation**: Calculate total emissions per vessel and per voyage
- **Vessel Statistics**: View comprehensive emission statistics for any registered vessel
- **Voyage History**: Access complete voyage history for vessels
- **Threshold Alerts**: Mark vessels exceeding emission thresholds
- **Vessel Updates**: Update vessel information including capacity and type
- **Owner Management**: Transfer vessel ownership between principals
- **Emission Verification**: Verification status tracking for emission records

## Smart Contract Functions

### Administrative Functions
- `register-vessel`: Register a new vessel in the system
- `update-vessel-info`: Update vessel capacity and type
- `transfer-vessel-ownership`: Transfer vessel to a new owner

### Emission Recording
- `record-emission`: Record emissions for a specific voyage
- `verify-emission-record`: Verify an emission record (admin only)

### Query Functions
- `get-vessel-info`: Retrieve vessel details
- `get-emission-record`: Get specific emission record
- `get-voyage-emissions`: Get all emissions for a voyage
- `get-vessel-total-emissions`: Calculate total emissions for a vessel
- `get-vessel-voyage-count`: Get number of voyages for a vessel
- `check-emission-threshold`: Check if vessel exceeds threshold

## Data Structures

### Vessel
- IMO Number (unique identifier)
- Vessel Name
- Owner Principal
- Vessel Type
- Capacity (in tons)
- Registration Date
- Active Status
- Total Emissions

### Emission Record
- Voyage ID
- IMO Number
- Emission Amount (in tons CO2)
- Distance Traveled (in nautical miles)
- Fuel Consumed (in tons)
- Recording Date
- Departure Port
- Arrival Port
- Verification Status

## Getting Started

### Prerequisites
- Clarinet CLI installed
- Basic understanding of Clarity smart contracts

### Installation

```bash
cd seatracker
clarinet check
```

### Testing

```bash
clarinet test
```

## Usage Example

1. Register a vessel
2. Record emissions for a voyage
3. Query vessel statistics
4. Verify emission records
5. Monitor emission thresholds

## Configuration

The project includes configuration for:
- Mainnet deployment
- Testnet deployment
- Local devnet testing

## Project Structure

```
seatracker/
├── contracts/
│   └── maritime-emission-tracker.clar
├── tests/
├── settings/
│   ├── Devnet.toml
│   ├── Mainnet.toml
│   └── Testnet.toml
├── docs/
├── Clarinet.toml
├── package.json
└── README.md
```

## Environmental Impact

SeaTrack contributes to environmental sustainability by:
- Providing transparent emission tracking
- Enabling data-driven decision making
- Supporting regulatory compliance
- Facilitating carbon accounting
- Promoting accountability in maritime operations

## License

MIT

## Contributing

Contributions are welcome! Please ensure all code passes `clarinet check` before submitting.
